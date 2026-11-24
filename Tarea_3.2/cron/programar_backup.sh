#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
fail() { printf '[ERROR] %s\n' "$1" >&2; exit 2; }
valid_path() { [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ && "$1" != *'/../'* && "$1" != */.. && "$1" != *'//'* ]]; }
script_dir=$(cd -- "$(dirname -- "$0")/.." && pwd)
backup_script=$(realpath -e -- "$script_dir/backup.sh") || fail 'No se encontró backup.sh junto con este asistente.'
valid_path "$backup_script" || fail 'La ruta del proyecto contiene espacios o caracteres no admitidos por esta plantilla de cron.'

printf '%s\n' '[PASO 1/3] Datos del respaldo programado'
read -r -p 'Carpeta de origen existente: ' source_dir || source_dir=''
read -r -p 'Carpeta de respaldos [$HOME/respaldos/unidad3]: ' destination || destination=''
read -r -p 'Archivo de estado [~/.local/state/unidad3/backup.snar]: ' state_file || state_file=''
read -r -p 'Punto secundario montado (opcional; Enter para omitir): ' secondary || secondary=''
read -r -p 'Minuto de ejecución [0]: ' minute || minute=''
read -r -p 'Hora de ejecución [2]: ' hour || hour=''
read -r -p 'Día semanal de la copia completa (0 o 7 = domingo) [0]: ' weekday || weekday=''
[[ -n "$destination" ]] || destination="$HOME/respaldos/unidad3"
[[ -n "$state_file" ]] || state_file="$HOME/.local/state/unidad3/backup.snar"
[[ -n "$minute" ]] || minute='0'
[[ -n "$hour" ]] || hour='2'
[[ -n "$weekday" ]] || weekday='0'
valid_path "$source_dir" || fail 'El origen debe ser una ruta absoluta sin espacios ni componentes .. .'
valid_path "$destination" || fail 'El destino debe ser una ruta absoluta sin espacios ni componentes .. .'
valid_path "$state_file" || fail 'El estado debe ser una ruta absoluta sin espacios ni componentes .. .'
[[ -z "$secondary" ]] || valid_path "$secondary" || fail 'El punto secundario debe ser una ruta absoluta sin espacios ni componentes .. .'
[[ -d "$source_dir" ]] || fail 'La carpeta de origen no existe.'
[[ "$minute" =~ ^[0-9]{1,2}$ ]] && (( 10#$minute <= 59 )) || fail 'El minuto debe ser un entero entre 0 y 59.'
[[ "$hour" =~ ^[0-9]{1,2}$ ]] && (( 10#$hour <= 23 )) || fail 'La hora debe ser un entero entre 0 y 23.'
[[ "$weekday" =~ ^[0-7]$ ]] || fail 'El día semanal debe ser un número entre 0 y 7.'
source_real=$(realpath -e -- "$source_dir") || fail 'No se pudo resolver el origen.'
destination_real=$(realpath -m -- "$destination") || fail 'No se pudo resolver el destino.'
state_real=$(realpath -m -- "$state_file") || fail 'No se pudo resolver el estado.'
[[ "$source_real" != "$destination_real" ]] || fail 'Origen y destino deben ser distintos.'
case "$destination_real/" in "$source_real/"*) fail 'El destino no puede estar dentro del origen.' ;; esac
[[ "$state_real" != "$source_real" && "$state_real" != "$source_real/"* ]] || fail 'El estado debe guardarse fuera del origen.'
if [[ -n "$secondary" ]]; then
    [[ -d "$secondary" ]] || fail 'El destino secundario debe existir antes de programar.'
    command -v mountpoint >/dev/null 2>&1 || fail 'Falta mountpoint para comprobar el medio secundario.'
    mountpoint -q -- "$secondary" || fail 'El destino secundario no es un punto de montaje activo.'
fi

printf '%s\n' '[PASO 2/3] Horario que se instalaría en el crontab del usuario actual'
full_line="$minute $hour * * $weekday /usr/bin/env bash $backup_script --source $source_real --destination $destination_real --state $state_real --mode full"
incremental_line="$minute $hour * * 1-6 /usr/bin/env bash $backup_script --source $source_real --destination $destination_real --state $state_real --mode incremental"
if [[ -n "$secondary" ]]; then
    full_line="$full_line --secondary $secondary"
    incremental_line="$incremental_line --secondary $secondary"
fi
printf '%s\n' "$full_line" "$incremental_line"
read -r -p 'Para instalar estas dos entradas escribe APLICAR; Enter solo muestra el plan: ' confirmation || confirmation=''
if [[ "$confirmation" != 'APLICAR' ]]; then
    printf '%s\n' '[SIMULACIÓN] No se leyó ni modificó el crontab.'
    exit 0
fi

printf '%s\n' '[PASO 3/3] Actualizando únicamente el bloque administrado por Tarea 3.2'
for tool in crontab awk mktemp; do command -v "$tool" >/dev/null 2>&1 || fail "Falta $tool; el asistente no instala paquetes."; done
tmp_dir=$(mktemp -d) || fail 'No se pudo preparar una carpeta temporal.'
trap 'rm -rf -- "$tmp_dir"' EXIT
current="$tmp_dir/current"
clean="$tmp_dir/clean"
updated="$tmp_dir/updated"
if crontab -l > "$current" 2>/dev/null; then
    :
else
    status=$?
    [[ "$status" -eq 1 ]] || fail 'No se pudo leer el crontab actual; no se modificó.'
    : > "$current"
fi
start='# BEGIN unidad3-tarea32-managed'
end='# END unidad3-tarea32-managed'
awk -v start="$start" -v end="$end" '
    $0 == start { if (inside) exit 3; inside=1; next }
    $0 == end { if (!inside) exit 3; inside=0; next }
    !inside { print }
    END { if (inside) exit 3 }
' "$current" > "$clean" || fail 'El bloque administrado existente está incompleto; no se modificó el crontab.'
awk '1' "$clean" > "$updated"
printf '%s\n%s\n%s\n%s\n' "$start" "$full_line" "$incremental_line" "$end" >> "$updated"
crontab "$updated" || fail 'crontab rechazó la instalación; revisa el mensaje del sistema.'
installed=$(crontab -l) || fail 'No se pudo verificar el crontab instalado.'
[[ "$installed" == *"$start"* && "$installed" == *"$end"* ]] || fail 'No se encontraron los marcadores después de instalar.'
printf '%s\n' '[OK] Se conservaron las entradas ajenas y se instaló el bloque completo/incremental.'