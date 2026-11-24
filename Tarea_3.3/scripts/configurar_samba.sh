#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

fail() { printf '[ERROR] %s\n' "$1" >&2; exit 2; }
share=''
share_path=''
share_group=''
allowed_cidr=''
confirm=''

if [ "$#" -eq 0 ]; then
    printf '%s\n' '[PASO 1/4] Datos para la carpeta compartida Samba'
    read -r -p 'Nombre de la carpeta compartida [documentos]: ' share || share=''
    read -r -p 'Ruta dentro del RAID montado [/srv/raid1/compartido]: ' share_path || share_path=''
    read -r -p 'Grupo de Linux autorizado [sistemas]: ' share_group || share_group=''
    read -r -p 'Subred autorizada en formato CIDR [192.168.1.0/24]: ' allowed_cidr || allowed_cidr=''
    [ -n "$share" ] || share='documentos'
    [ -n "$share_path" ] || share_path='/srv/raid1/compartido'
    [ -n "$share_group" ] || share_group='sistemas'
    [ -n "$allowed_cidr" ] || allowed_cidr='192.168.1.0/24'
    printf '\n[PLAN] Crear el recurso "%s" dentro de %s.\n' "$share" "$share_path"
    printf '[PLAN] Autorizar únicamente al grupo %s y a la subred %s.\n' "$share_group" "$allowed_cidr"
    printf '%s\n' '[PLAN] Sin invitado: las personas necesitarán cuenta Samba y pertenecer al grupo.'
    printf '%s\n' 'Para aplicar los cambios escribe APLICAR_SAMBA; Enter solo muestra la simulación.'
    read -r -p '> ' confirm || confirm=''
    if [ "$confirm" != 'APLICAR_SAMBA' ]; then
        printf '%s\n' '[SIMULACIÓN] No se modificó Samba ni el sistema de archivos.'
        exit 0
    fi
fi

[[ "$share" =~ ^[A-Za-z0-9_-]{1,32}$ ]] || fail 'Nombre de recurso no válido.'
[[ "$share_group" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]] || fail 'Nombre de grupo no válido.'
[[ "$share_path" == /srv/raid1/* && "$share_path" != */../* && "$share_path" != */.. && "$share_path" != *//* ]] || fail 'La ruta debe estar dentro de /srv/raid1 y no contener segmentos inseguros.'
[[ "$allowed_cidr" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$ ]] || fail 'Subred IPv4 CIDR no válida.'
IFS='./' read -r oct1 oct2 oct3 oct4 prefix <<< "$allowed_cidr"
for octet in "$oct1" "$oct2" "$oct3" "$oct4"; do (( 10#$octet <= 255 )) || fail 'Subred IPv4 fuera de rango.'; done

[ "$confirm" = 'APLICAR_SAMBA' ] || fail 'La aplicación requiere escribir APLICAR_SAMBA.'
[ "$(id -u)" -eq 0 ] || fail 'Ejecuta con sudo para aplicar cambios.'
command -v testparm >/dev/null 2>&1 || fail 'Falta samba-common-bin (testparm).'
command -v findmnt >/dev/null 2>&1 || fail 'Falta findmnt.'
command -v realpath >/dev/null 2>&1 || fail 'Falta realpath.'
command -v systemctl >/dev/null 2>&1 || fail 'Falta systemctl.'
getent group "$share_group" >/dev/null || fail "El grupo $share_group no existe. Créalo antes de aplicar."
mountpoint -q /srv/raid1 || fail 'El arreglo no está montado exactamente en /srv/raid1.'
share_base=$(realpath -e -- /srv/raid1) || fail 'No se pudo resolver la ruta del RAID.'
share_path=$(realpath -m -- "$share_path") || fail 'No se pudo resolver la carpeta solicitada.'
[[ "$share_path" == "$share_base/"* ]] || fail 'Un enlace simbólico llevaría la carpeta fuera del RAID.'
[ -f /etc/samba/smb.conf ] || fail 'No existe /etc/samba/smb.conf; instala Samba primero.'
! awk -v section="[$share]" '$0 == section { found=1 } END { exit found ? 0 : 1 }' /etc/samba/smb.conf || fail 'Ya existe una sección con ese nombre en smb.conf.'

# Samba espera subred/máscara en hosts allow, así que convertimos el prefijo CIDR.
mask_octet() {
    local bits=$1
    if (( bits >= 8 )); then printf '255'; elif (( bits <= 0 )); then printf '0'; else printf '%d' "$((256 - (1 << (8 - bits))))"; fi
}
remaining=$prefix
mask1=$(mask_octet "$remaining"); (( remaining > 8 )) && remaining=$((remaining - 8)) || remaining=0
mask2=$(mask_octet "$remaining"); (( remaining > 8 )) && remaining=$((remaining - 8)) || remaining=0
mask3=$(mask_octet "$remaining"); (( remaining > 8 )) && remaining=$((remaining - 8)) || remaining=0
mask4=$(mask_octet "$remaining")
network="$((10#$oct1 & mask1)).$((10#$oct2 & mask2)).$((10#$oct3 & mask3)).$((10#$oct4 & mask4))"
netmask="$mask1.$mask2.$mask3.$mask4"

printf '%s\n' '[PASO 2/4] Comprobando el recurso y preparando configuración temporal'
config_tmp=$(mktemp /etc/samba/smb.conf.XXXXXX)
trap 'rm -f -- "$config_tmp"' EXIT
cp -a /etc/samba/smb.conf "$config_tmp"
printf '\n[%s]\n   path = %s\n   browseable = yes\n   read only = no\n   guest ok = no\n   valid users = @%s\n   write list = @%s\n   force group = %s\n   create mask = 0660\n   directory mask = 2770\n   hosts allow = %s/%s 127.0.0.1\n   hosts deny = 0.0.0.0/0\n' "$share" "$share_path" "$share_group" "$share_group" "$share_group" "$network" "$netmask" >> "$config_tmp"
testparm -s "$config_tmp" >/dev/null || fail 'testparm rechazó la configuración; el archivo activo quedó intacto.'

printf '%s\n' '[PASO 3/4] Preparando carpeta con acceso del grupo'
mkdir -p -- "$share_path"
chown root:"$share_group" -- "$share_path"
chmod 2770 -- "$share_path"
printf '%s\n' '[PASO 4/4] Respaldando configuración y recargando Samba'
backup="/etc/samba/smb.conf.unidad3.$(date +%Y%m%d%H%M%S).bak"
cp -a /etc/samba/smb.conf "$backup"
cp -a "$config_tmp" /etc/samba/smb.conf
if ! systemctl reload smbd; then
    cp -a "$backup" /etc/samba/smb.conf
    systemctl reload smbd || true
    fail "Falló la recarga; se restauró la copia $backup."
fi
printf '[OK] Recurso \\%s\%s configurado. Respaldo: %s\n' "$(hostname)" "$share" "$backup"
