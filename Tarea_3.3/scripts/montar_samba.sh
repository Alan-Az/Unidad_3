#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

fail() { printf '[ERROR] %s\n' "$1" >&2; exit 2; }
server_ip=''
share=''
mount_dir=''
username=''
confirm=''

printf '%s\n' '[PASO 1/3] Datos del recurso remoto'
read -r -p 'Dirección IPv4 del servidor Samba: ' server_ip || server_ip=''
read -r -p 'Nombre de la carpeta compartida: ' share || share=''
read -r -p 'Nueva carpeta local de montaje [/mnt/documentos]: ' mount_dir || mount_dir=''
read -r -p 'Usuario autorizado de Samba: ' username || username=''
[ -n "$mount_dir" ] || mount_dir='/mnt/documentos'

[[ "$server_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || fail 'Escribe una dirección IPv4 válida.'
IFS='.' read -r oct1 oct2 oct3 oct4 <<< "$server_ip"
for octet in "$oct1" "$oct2" "$oct3" "$oct4"; do (( 10#$octet <= 255 )) || fail 'Dirección IPv4 fuera de rango.'; done
[[ "$share" =~ ^[A-Za-z0-9_-]{1,32}$ ]] || fail 'Nombre de recurso compartido no válido.'
[[ "$username" =~ ^[A-Za-z0-9._-]{1,64}$ ]] || fail 'Nombre de usuario no válido.'
[[ "$mount_dir" == /mnt/* && "$mount_dir" != */../* && "$mount_dir" != */.. && "$mount_dir" != *//* ]] || fail 'La ruta debe ser nueva y estar dentro de /mnt.'

printf '[PLAN] Montar //%s/%s en %s usando el usuario %s.\n' "$server_ip" "$share" "$mount_dir" "$username"
printf '%s\n' 'No se guardará la contraseña en el proyecto ni en los registros.'
read -r -p 'Para montar ahora escribe MONTAR_SAMBA_SHARE; Enter solo muestra el plan: ' confirm || confirm=''
if [ "$confirm" != 'MONTAR_SAMBA_SHARE' ]; then
    printf '%s\n' '[SIMULACIÓN] No se solicitó contraseña ni se montó el recurso.'
    exit 0
fi

[ "$(id -u)" -eq 0 ] || fail 'Ejecuta con sudo para montar el recurso.'
command -v mount.cifs >/dev/null 2>&1 || fail 'Falta cifs-utils (mount.cifs).'
[ ! -e "$mount_dir" ] || fail 'La carpeta de montaje ya existe; elige una ruta nueva y vacía.'
read -r -s -p 'Contraseña de Samba (no se mostrará): ' password || password=''
printf '\n'
[ -n "$password" ] || fail 'La contraseña no puede estar vacía.'

printf '%s\n' '[PASO 2/3] Preparando credencial temporal protegida'
umask 077
credential_file=$(mktemp)
trap 'rm -f -- "$credential_file"; unset password' EXIT
printf 'username=%s\npassword=%s\n' "$username" "$password" > "$credential_file"
unset password
mkdir -p -- "$(dirname -- "$mount_dir")"
mkdir -- "$mount_dir"

printf '%s\n' '[PASO 3/3] Conectando el recurso CIFS'
if ! mount -t cifs "//$server_ip/$share" "$mount_dir" -o "credentials=$credential_file,vers=3.0,iocharset=utf8"; then
    rmdir -- "$mount_dir" 2>/dev/null || true
    fail 'No se pudo montar. Revisa IP, recurso, cuenta, contraseña y conectividad.'
fi
rm -f -- "$credential_file"
trap - EXIT
printf '[OK] Recurso montado en %s.\n' "$mount_dir"
printf '%s\n' 'Para desmontarlo manualmente, usa sudo umount con la ruta de montaje mostrada.'
