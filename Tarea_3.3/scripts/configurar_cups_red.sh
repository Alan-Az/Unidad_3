#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

fail() { printf '[ERROR] %s\n' "$1" >&2; exit 2; }
server_ip=''
authorized_cidr=''
confirm=''

printf '%s\n' '[PASO 1/4] Datos para compartir CUPS por IPP'
read -r -p 'IPv4 de esta máquina Ubuntu en la LAN: ' server_ip || server_ip=''
read -r -p 'Subred autorizada en formato CIDR [192.168.1.0/24]: ' authorized_cidr || authorized_cidr=''
[ -n "$authorized_cidr" ] || authorized_cidr='192.168.1.0/24'
[[ "$server_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || fail 'Escribe una dirección IPv4 válida.'
IFS='.' read -r ip1 ip2 ip3 ip4 <<< "$server_ip"
for octet in "$ip1" "$ip2" "$ip3" "$ip4"; do (( 10#$octet <= 255 )) || fail 'Dirección IPv4 fuera de rango.'; done
[[ "$authorized_cidr" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$ ]] || fail 'Subred CIDR no válida.'
IFS='./' read -r net1 net2 net3 net4 prefix <<< "$authorized_cidr"
for octet in "$net1" "$net2" "$net3" "$net4"; do (( 10#$octet <= 255 )) || fail 'Subred IPv4 fuera de rango.'; done

printf '[PLAN] Escuchar CUPS en localhost y en %s:631.\n' "$server_ip"
printf '[PLAN] Compartir impresoras por IPP con la subred %s; el resto queda bloqueado.\n' "$authorized_cidr"
printf '%s\n' '[PLAN] La administración remota seguirá cerrada; solo se cambia el acceso de impresión.'
read -r -p 'Para cambiar /etc/cups/cupsd.conf escribe APLICAR_CUPS_RED; Enter simula: ' confirm || confirm=''
if [ "$confirm" != 'APLICAR_CUPS_RED' ]; then
    printf '%s\n' '[SIMULACIÓN] No se modificó CUPS ni se reinició el servicio.'
    exit 0
fi

[ "$(id -u)" -eq 0 ] || fail 'Ejecuta con sudo para aplicar cambios.'
command -v cupsd >/dev/null 2>&1 || fail 'CUPS no está instalado (falta cupsd).'
command -v systemctl >/dev/null 2>&1 || fail 'Falta systemctl.'
command -v ip >/dev/null 2>&1 || fail 'Falta iproute2.'
[ -f /etc/cups/cupsd.conf ] || fail 'No existe /etc/cups/cupsd.conf.'
ip -o -4 addr show | awk -v wanted="$server_ip" '{ split($4, address, "/"); if (address[1] == wanted) found=1 } END { exit found ? 0 : 1 }' || fail 'La dirección indicada no está asignada a este equipo.'
! awk '$1 == "Port" && $2 == "631" { found=1 } END { exit found ? 0 : 1 }' /etc/cups/cupsd.conf || fail 'El archivo contiene Port 631 (escucha amplia); revísalo manualmente antes de aplicar.'

printf '%s\n' '[PASO 2/4] Creando configuración candidata con acceso restringido'
config_tmp=$(mktemp /etc/cups/cupsd.conf.XXXXXX)
trap 'rm -f -- "$config_tmp"' EXIT
awk -v server_ip="$server_ip" -v cidr="$authorized_cidr" '
    BEGIN { root_block=0; root_written=0; listener_written=0; browsing_written=0; shared_written=0 }
    /^Listen[[:space:]]+localhost:631([[:space:]]|$)/ {
        print
        if (!listener_written) { print "Listen " server_ip ":631"; listener_written=1 }
        next
    }
    $1 == "Listen" && $2 == server_ip ":631" { print; listener_written=1; next }
    /^Browsing[[:space:]]+/ { print "Browsing Yes"; browsing_written=1; next }
    /^DefaultShared[[:space:]]+/ { print "DefaultShared Yes"; shared_written=1; next }
    /^<Location[[:space:]]+\/>[[:space:]]*$/ {
        if (root_written) { print "ERROR: more than one root Location block" > "/dev/stderr"; exit 4 }
        root_block=1; root_written=1
        if (!browsing_written) { print "Browsing Yes"; browsing_written=1 }
        if (!shared_written) { print "DefaultShared Yes"; shared_written=1 }
        print "<Location />"
        print "  Order allow,deny"
        print "  Allow from localhost"
        print "  Allow from " cidr
        next
    }
    root_block && /^<\/Location>[[:space:]]*$/ { print; root_block=0; next }
    root_block { next }
    { print }
    END { if (root_block) exit 5; if (!root_written) exit 6; if (!listener_written) exit 7 }
' /etc/cups/cupsd.conf > "$config_tmp" || fail 'No se encontró un bloque <Location /> o Listen localhost:631 estándar; el archivo activo quedó intacto.'

printf '%s\n' '[PASO 3/4] Comprobando sintaxis de CUPS'
cupsd -t -c "$config_tmp" || fail 'cupsd rechazó la configuración candidata; el archivo activo quedó intacto.'

printf '%s\n' '[PASO 4/4] Guardando respaldo y reiniciando CUPS'
backup="/etc/cups/cupsd.conf.unidad3.$(date +%Y%m%d%H%M%S).bak"
cp -a /etc/cups/cupsd.conf "$backup"
cp -a "$config_tmp" /etc/cups/cupsd.conf
if ! systemctl restart cups; then
    cp -a "$backup" /etc/cups/cupsd.conf
    systemctl restart cups || true
    fail "Falló el reinicio; se restauró la copia $backup."
fi
printf '[OK] CUPS escucha en %s:631 y comparte impresoras a %s.\n' "$server_ip" "$authorized_cidr"
printf 'Config anterior respaldada en %s\n' "$backup"
