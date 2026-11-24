#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(cd -- "$script_dir/.." && pwd)
demo_dir=$(mktemp -d "$HOME/unidad3-respaldo.XXXXXX")
source_dir="$demo_dir/origen"
backup_dir="$demo_dir/copias"
secondary_dir="$demo_dir/secundario"
restore_dir="$demo_dir/restaurado"
state_file="$demo_dir/estado.snar"

printf '%s\n' '[PASO 1/6] Preparando archivos ficticios en una carpeta temporal'
mkdir -p -- "$source_dir" "$backup_dir" "$secondary_dir"
printf 'version 1\n' > "$source_dir/nota.txt"
printf 'este archivo se elimina para la demostración\n' > "$source_dir/borrar.txt"
printf '[INFO] Carpeta temporal: %s\n' "$demo_dir"

printf '%s\n' '[PASO 2/6] Creando una copia completa y su copia secundaria'
bash "$project_dir/backup.sh" --source "$source_dir" --destination "$backup_dir" --state "$state_file" --mode full --secondary "$secondary_dir"
full_archive=$(printf '%s\n' "$backup_dir"/*_full.tar.gz)
[ -f "$full_archive" ] || { printf '%s\n' '[ERROR] No apareció el archivo completo.' >&2; exit 1; }

printf '%s\n' '[PASO 3/6] Verificando la suma SHA-256'
(cd -- "$backup_dir" && sha256sum -c "$(basename -- "$full_archive").sha256")

printf '%s\n' '[PASO 4/6] Cambiando y eliminando archivos de prueba'
printf 'version 2\n' > "$source_dir/nota.txt"
rm -- "$source_dir/borrar.txt"
printf 'archivo agregado después\n' > "$source_dir/nuevo.txt"
bash "$project_dir/backup.sh" --source "$source_dir" --destination "$backup_dir" --state "$state_file" --mode incremental --secondary "$secondary_dir"
incremental_archive=$(printf '%s\n' "$backup_dir"/*_incremental.tar.gz)
[ -f "$incremental_archive" ] || { printf '%s\n' '[ERROR] No apareció el archivo incremental.' >&2; exit 1; }

printf '%s\n' '[PASO 5/6] Restaurando primero la copia completa y después la incremental'
bash "$project_dir/backup.sh" --restore "$full_archive" --target "$restore_dir" --force
bash "$project_dir/backup.sh" --restore "$incremental_archive" --target "$restore_dir" --force

printf '%s\n' '[PASO 6/6] Comprobando el resultado recuperado'
actual=$(<"$restore_dir/nota.txt")
[[ "$actual" == 'version 2' ]]
[ -f "$restore_dir/nuevo.txt" ]
[ ! -e "$restore_dir/borrar.txt" ]
printf '%s\n' '[OK] Se recuperó version 2, el archivo nuevo y la eliminación de prueba.'
printf '[OK] Logs: %s/backup.log y %s/restore.log\n' "$backup_dir" "$backup_dir"
printf '[INFO] Archivos temporales conservados para que puedas revisarlos y grabarlos: %s\n' "$demo_dir"
printf '%s\n' 'No se usó información personal; borra esta carpeta manualmente cuando ya no la necesites.'
