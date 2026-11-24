#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
fail() { printf '[ERROR] %s\n' "$1" >&2; exit 2; }
valid_group() { [[ "$1" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; }

if [[ $# -gt 0 ]]; then
    if [[ $# -eq 1 && "$1" == '--help' ]]; then
        printf '%s\n' 'Uso: bash configs/configurar_acl.sh' 'Solicita una ruta bajo /srv y un grupo existente.' 'Por defecto presenta una simulación; para aplicar pide escribir APLICAR.'
        exit 0
    fi
    fail 'Este asistente no acepta parámetros; ejecuta --help para ver el uso.'
fi

printf '%s\n' '[PASO 1/3] Datos del directorio compartido'
read -r -p 'Ruta del recurso compartido [/srv/compartido/sistemas]: ' share_dir || share_dir=''
read -r -p 'Grupo Linux existente [sistemas]: ' group_name || group_name=''
[[ -n "$share_dir" ]] || share_dir='/srv/compartido/sistemas'
[[ -n "$group_name" ]] || group_name='sistemas'
[[ "$share_dir" == /srv/* && "$share_dir" != '/srv/' && "$share_dir" != */../* && "$share_dir" != */.. && "$share_dir" != *'//'* ]] || fail 'La ruta debe estar dentro de /srv y no puede subir niveles.'
valid_group "$group_name" || fail 'Nombre de grupo no válido.'

printf '%s\n' '[PASO 2/3] Plan de permisos'
printf 'Directorio solicitado: %s\nGrupo: %s\n' "$share_dir" "$group_name"
printf '  install -d -o root -g %s -m 3770 -- %s\n' "$group_name" "$share_dir"
printf '  setfacl -m g:%s:rwx -- %s\n' "$group_name" "$share_dir"
printf '  setfacl -d -m g:%s:rwx -- %s\n' "$group_name" "$share_dir"
printf '  getfacl -p -- %s\n' "$share_dir"
printf '%s\n' '3770 combina SGID (hereda el grupo) y sticky bit (limita el borrado de archivos ajenos). La ACL predeterminada se aplica a contenido nuevo.'
read -r -p 'Para cambiar el sistema escribe APLICAR; Enter solo muestra la simulación: ' confirmation || confirmation=''
if [[ "$confirmation" != 'APLICAR' ]]; then
    printf '%s\n' '[SIMULACIÓN] No se creó ni modificó ningún directorio.'
    exit 0
fi

printf '%s\n' '[PASO 3/3] Comprobando el objetivo y aplicando permisos'
[[ "$EUID" -eq 0 ]] || fail 'Repite como administrador: sudo bash configs/configurar_acl.sh'
for tool in install setfacl getfacl getent realpath; do command -v "$tool" >/dev/null 2>&1 || fail "Falta $tool; el asistente no instala paquetes."; done
getent group "$group_name" >/dev/null || fail "El grupo $group_name no existe. Créalo en la VM antes de continuar."
share_dir=$(realpath -m -- "$share_dir") || fail 'No se pudo resolver la ruta.'
case "$share_dir" in /srv/*) ;; *) fail 'La ruta resuelta sale de /srv; no se aplicó nada.' ;; esac
install -d -o root -g "$group_name" -m 3770 -- "$share_dir"
setfacl -m "g:$group_name:rwx" -- "$share_dir"
setfacl -d -m "g:$group_name:rwx" -- "$share_dir"
stat -c '%A %a %U:%G %n' -- "$share_dir"
getfacl -p -- "$share_dir"
printf '%s\n' '[OK] Permisos POSIX y ACL aplicados.'