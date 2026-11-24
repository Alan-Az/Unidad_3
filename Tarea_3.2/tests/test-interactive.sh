#!/usr/bin/env bash
set -Eeuo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
fail() { printf '[FAIL] %s\n' "$1" >&2; exit 1; }
pass() { printf '[PASS] %s\n' "$1"; }
mkdir -p "$tmp/origen"
printf 'dato de laboratorio\n' > "$tmp/origen/nota.txt"
for script in "$root/backup.sh" "$root"/configs/*.sh "$root"/cron/*.sh; do bash -n "$script" || fail "Error de sintaxis: $script"; done
pass 'Sintaxis válida en los scripts Bash de Tarea 3.2'

acl_output=$(printf '%s\n' '/srv/unidad3-demo' 'sistemas' '' | bash "$root/configs/configurar_acl.sh")
[[ "$acl_output" == *'[SIMULACIÓN]'* && "$acl_output" == *'3770'* ]] || fail 'ACL no mostró su plan y simulación'
pass 'ACL solicita valores y deja permisos sin aplicar por defecto'
quota_output=$(printf '\n\n\n\n\n\n\n\n' | bash "$root/configs/configurar_cuotas.sh")
[[ "$quota_output" == *'[SIMULACIÓN]'* && "$quota_output" == *'setquota -u alumno'* && "$quota_output" == *'setquota -g sistemas'* ]] || fail 'Cuotas no mostró el plan de usuario/grupo en simulación'
pass 'Cuotas muestra límites de usuario y grupo sin aplicarlos'
if printf '%s\n' '/srv/../../tmp/escape' 'sistemas' '' | bash "$root/configs/configurar_acl.sh" >/dev/null 2>&1; then fail 'ACL aceptó una ruta fuera de /srv'; fi
pass 'ACL rechaza rutas que salen de /srv'

backup_preview=$(printf '1\n%s\n%s\n%s\nfull\n\n\n' "$tmp/origen" "$tmp/copias" "$tmp/estado.snar" | bash "$root/backup.sh")
[[ "$backup_preview" == *'[SIMULACIÓN]'* ]] || fail 'El respaldo sin confirmación no mostró simulación'
[[ ! -d "$tmp/copias" ]] || fail 'La simulación creó la carpeta de respaldos'
pass 'El respaldo interactivo no escribe archivos sin confirmación'
backup_run=$(printf '1\n%s\n%s\n%s\nfull\n\nEJECUTAR_RESPALDO\n' "$tmp/origen" "$tmp/copias" "$tmp/estado.snar" | bash "$root/backup.sh")
[[ "$backup_run" == *'Respaldo full creado y verificado'* ]] || fail 'No se creó el respaldo después de confirmar'
archive=$(printf '%s\n' "$tmp/copias"/*_full.tar.gz)
[[ -f "$archive" && -f "$archive.sha256" && -f "$tmp/copias/backup.log" ]] || fail 'Faltan archivo, checksum o log del respaldo'
pass 'Respaldo confirmado crea archivo comprimido, checksum y log'
restore_preview=$(printf '2\n%s\n%s\n\n' "$archive" "$tmp/restaurado" | bash "$root/backup.sh")
[[ "$restore_preview" == *'[SIMULACIÓN]'* ]] || fail 'La restauración sin confirmación no mostró simulación'
[[ ! -e "$tmp/restaurado/nota.txt" ]] || fail 'La simulación de restauración escribió datos'
pass 'La restauración muestra el plan sin escribir'
restore_run=$(printf '2\n%s\n%s\nRESTAURAR_RESPALDO\n' "$archive" "$tmp/restaurado" | bash "$root/backup.sh")
[[ -f "$tmp/restaurado/nota.txt" ]] || fail 'No se recuperó el archivo al confirmar'
[[ "$(<"$tmp/restaurado/nota.txt")" == 'dato de laboratorio' ]] || fail 'El contenido restaurado no coincide'
pass 'La restauración confirmada recupera el archivo de laboratorio'

mkdir -p "$tmp/bin"
export FAKE_CRONTAB_FILE="$tmp/user-crontab"
printf '# entrada previa del usuario\n' > "$FAKE_CRONTAB_FILE"
printf '%s\n' '#!/usr/bin/env bash' 'if [[ "$1" == "-l" ]]; then [[ -f "$FAKE_CRONTAB_FILE" ]] || exit 1; printf "%s\\n" "$(<"$FAKE_CRONTAB_FILE")"; exit 0; fi' 'if [[ "$#" -eq 1 && -f "$1" ]]; then cp -- "$1" "$FAKE_CRONTAB_FILE"; exit 0; fi' 'exit 2' > "$tmp/bin/crontab"
chmod +x "$tmp/bin/crontab"
cron_preview=$(printf '%s\n%s\n%s\n\n30\n2\n0\n\n' "$tmp/origen" "$tmp/cron-backups" "$tmp/cron-state.snar" | PATH="$tmp/bin:$PATH" bash "$root/cron/programar_backup.sh")
[[ "$cron_preview" == *'[SIMULACIÓN]'* && "$cron_preview" == *'30 2 * * 0'* && "$cron_preview" == *'30 2 * * 1-6'* ]] || fail 'El programador no mostró el horario full/incremental'
[[ "$(<"$FAKE_CRONTAB_FILE")" == '# entrada previa del usuario' ]] || fail 'La simulación modificó el crontab falso'
pass 'El programador pide rutas y muestra dos horarios sin instalar'
cron_apply=$(printf '%s\n%s\n%s\n\n30\n2\n0\nAPLICAR\n' "$tmp/origen" "$tmp/cron-backups" "$tmp/cron-state.snar" | PATH="$tmp/bin:$PATH" FAKE_CRONTAB_FILE="$FAKE_CRONTAB_FILE" bash "$root/cron/programar_backup.sh")
[[ "$cron_apply" == *'[OK]'* ]] || fail 'El programador no instaló el bloque en el crontab simulado'
[[ "$(<"$FAKE_CRONTAB_FILE")" == *'# entrada previa del usuario'* && "$(<"$FAKE_CRONTAB_FILE")" == *'--mode full'* && "$(<"$FAKE_CRONTAB_FILE")" == *'--mode incremental'* ]] || fail 'El cron instalado perdió entradas o modos'
start_count=$(awk '$0 == "# BEGIN unidad3-tarea32-managed" { count++ } END { print count+0 }' "$FAKE_CRONTAB_FILE")
[[ "$start_count" -eq 1 ]] || fail 'Se duplicó el bloque administrado del cron'
pass 'El programador conserva otras tareas y reemplaza su bloque una sola vez'
printf '%s\n' 'Todas las pruebas interactivas de Tarea 3.2 terminaron correctamente.'

mkdir -p "$tmp/home"
demo_output=$(HOME="$tmp/home" bash "$root/scripts/demostrar_respaldo.sh")
demo_path=$(printf '%s\n' "$demo_output" | awk -F': ' '/Carpeta temporal:/{print $2; exit}')
[[ -n "$demo_path" && -f "$demo_path/restaurado/nota.txt" && -f "$demo_path/restaurado/nuevo.txt" && ! -e "$demo_path/restaurado/borrar.txt" ]] || fail 'La demostración automática no recuperó los cambios esperados'
pass 'La demostración prepara archivos temporales, crea copias y comprueba la restauración'
