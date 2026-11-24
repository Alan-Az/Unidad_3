#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'
	'

fail() { printf '[ERROR] %s
' "$1" >&2; exit 2; }
read_value() { local prompt="$1"; local value=''; read -r -p "$prompt" value || value=''; printf '%s' "$value"; }
valid_name() { [[ "$1" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; }
valid_gib() { [[ "$1" =~ ^[0-9]+$ ]] && (( 10#$1 >= 1 && 10#$1 <= 10240 )); }

if [[ "$#" -gt 0 ]]; then
    if [[ "$#" -eq 1 && "$1" == '--help' ]]; then
        printf '%s
' 'Uso: bash configs/configurar_cuotas.sh' 'Pide punto ext4, usuario, grupo y límites en GiB.' 'Por defecto solo muestra el plan. La aplicación requiere root y usrquota,grpquota ya activos.'
        exit 0
    fi
    fail 'Este asistente no acepta parámetros; ejecuta --help para ver el uso.'
fi

printf '%s
' '[PASO 1/3] Datos del volumen y de las cuentas'
mount_dir=$(read_value 'Punto de montaje ext4 [/srv/datos]: ')
user_name=$(read_value 'Usuario Linux [alumno]: ')
group_name=$(read_value 'Grupo Linux [sistemas]: ')
user_soft=$(read_value 'Límite blando del usuario en GiB [8]: ')
user_hard=$(read_value 'Límite duro del usuario en GiB [10]: ')
group_soft=$(read_value 'Límite blando del grupo en GiB [40]: ')
group_hard=$(read_value 'Límite duro del grupo en GiB [45]: ')
mount_dir=${mount_dir:-/srv/datos}
user_name=${user_name:-alumno}
group_name=${group_name:-sistemas}
user_soft=${user_soft:-8}
user_hard=${user_hard:-10}
group_soft=${group_soft:-40}
group_hard=${group_hard:-45}

[[ "$mount_dir" == /* && "$mount_dir" != '/' && "$mount_dir" != */../* ]] || fail 'El punto debe ser una ruta absoluta distinta de / y no contener /../.'
valid_name "$user_name" || fail 'Nombre de usuario no válido.'
valid_name "$group_name" || fail 'Nombre de grupo no válido.'
for value in "$user_soft" "$user_hard" "$group_soft" "$group_hard"; do valid_gib "$value" || fail 'Los límites deben ser enteros entre 1 y 10240 GiB.'; done
(( 10#$user_soft < 10#$user_hard )) || fail 'El límite blando del usuario debe ser menor que el duro.'
(( 10#$group_soft < 10#$group_hard )) || fail 'El límite blando del grupo debe ser menor que el duro.'
user_soft_kib=$((10#$user_soft * 1024 * 1024))
user_hard_kib=$((10#$user_hard * 1024 * 1024))
group_soft_kib=$((10#$group_soft * 1024 * 1024))
group_hard_kib=$((10#$group_hard * 1024 * 1024))

printf '%s
' '[PASO 2/3] Plan de cuotas (los valores de setquota se expresan en KiB)'
printf 'Volumen: %s
Usuario: %s — blando %s GiB, duro %s GiB
Grupo: %s — blando %s GiB, duro %s GiB
' "$mount_dir" "$user_name" "$user_soft" "$user_hard" "$group_name" "$group_soft" "$group_hard"
printf '  setquota -u %s %s %s 0 0 %s
' "$user_name" "$user_soft_kib" "$user_hard_kib" "$mount_dir"
printf '  setquota -g %s %s %s 0 0 %s
' "$group_name" "$group_soft_kib" "$group_hard_kib" "$mount_dir"
printf '  quota -v %s
  repquota -ug %s
' "$user_name" "$mount_dir"
printf '%s
' 'El script no modifica /etc/fstab ni activa cuotas. Requiere un volumen ext4 de laboratorio que ya tenga usrquota y grpquota.'

confirmation=$(read_value 'Para aplicar en esta VM escribe APLICAR; Enter solo muestra la simulación: ')
if [[ "$confirmation" != 'APLICAR' ]]; then
    printf '%s
' '[SIMULACIÓN] No se cambió ninguna cuota.'
    exit 0
fi

printf '%s
' '[PASO 3/3] Comprobando volumen antes de aplicar'
[[ "$EUID" -eq 0 ]] || fail 'Repite como administrador: sudo bash configs/configurar_cuotas.sh'
for tool in findmnt setquota quota repquota getent realpath; do command -v "$tool" >/dev/null 2>&1 || fail "Falta $tool; el script no instala paquetes."; done
mount_dir=$(realpath -e -- "$mount_dir") || fail 'No existe el punto de montaje.'
mount_target=$(findmnt -n -o TARGET --target "$mount_dir") || fail 'No se encontró el volumen.'
[[ "$mount_target" == "$mount_dir" ]] || fail 'La ruta no es el punto exacto de montaje; no se aplicó nada.'
fs_type=$(findmnt -n -o FSTYPE --target "$mount_dir")
[[ "$fs_type" == 'ext4' ]] || fail "Se esperaba ext4; se detectó $fs_type."
mount_options=$(findmnt -n -o OPTIONS --target "$mount_dir")
[[ ",$mount_options," == *',usrquota,'* && ",$mount_options," == *',grpquota,'* ]] || fail 'El volumen no anuncia usrquota y grpquota; no se aplicó nada.'
getent passwd "$user_name" >/dev/null || fail "El usuario $user_name no existe."
getent group "$group_name" >/dev/null || fail "El grupo $group_name no existe."
setquota -u "$user_name" "$user_soft_kib" "$user_hard_kib" 0 0 "$mount_dir"
setquota -g "$group_name" "$group_soft_kib" "$group_hard_kib" 0 0 "$mount_dir"
quota -v "$user_name"
repquota -ug "$mount_dir"
printf '%s
' '[OK] Cuotas de usuario y grupo aplicadas y consultadas.'
