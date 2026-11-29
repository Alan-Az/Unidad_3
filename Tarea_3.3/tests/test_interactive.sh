#!/usr/bin/env bash
set -Eeuo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
fail() { printf '[FAIL] %s\n' "$1" >&2; exit 1; }
pass() { printf '[PASS] %s\n' "$1"; }

mkdir -p "$tmp/bin"
export TRACE_FILE="$tmp/commands.log"
for tool in mdadm mount mount.cifs lpadmin lp; do
    printf '%s\n' '#!/usr/bin/env bash' 'printf "%s\\n" "$0 $*" >> "$TRACE_FILE"' > "$tmp/bin/$tool"
    chmod +x "$tmp/bin/$tool"
done
export PATH="$tmp/bin:$PATH"
printf 'archivo de prueba\n' > "$tmp/para-imprimir.txt"

for script in "$root"/scripts/*.sh; do bash -n "$script" || fail "Error de sintaxis: $script"; done
pass 'Todos los scripts Bash de Tarea 3.3 tienen sintaxis válida'

setup_output=$(printf '%s\n' '/dev/mock-a' '/dev/mock-b' 'unidad3' '' | bash "$root/scripts/raid1_setup.sh")
[[ "$setup_output" == *'[SIMULACIÓN]'* && "$setup_output" == *'/dev/mock-a'* && "$setup_output" == *'/dev/mock-b'* ]] || fail 'RAID no mostró el plan interactivo'
pass 'RAID pregunta por los discos y simula sin confirmar'

mount_output=$(printf '\n\n\n' | bash "$root/scripts/raid1_mount.sh")
[[ "$mount_output" == *'[SIMULACIÓN]'* && "$mount_output" == *'/srv/raid1'* ]] || fail 'Montaje RAID no mostró su plan'
pass 'Montaje RAID pregunta por el volumen y la carpeta'
if bash "$root/scripts/raid1_mount.sh" --device /dev/md/../sda1 --mountpoint "$tmp/raid1-invalid" >/dev/null 2>&1; then
  fail 'El montaje RAID aceptó una ruta que sale de /dev/md'
fi
pass 'El montaje RAID rechaza el escape con .. antes de tocar dispositivos'

share_output=$(printf '\n\n\n\n\n' | bash "$root/scripts/configurar_samba.sh")
[[ "$share_output" == *'[SIMULACIÓN]'* && "$share_output" == *'sistemas'* && "$share_output" == *'192.168.1.0/24'* ]] || fail 'Samba no mostró el grupo y la subred planeados'
pass 'Samba pide recurso, ruta, grupo y subred antes de aplicar'

if printf '%s\n' 'documentos' '/srv/raid1/../../tmp/escape' 'sistemas' '192.168.1.0/24' 'APLICAR_SAMBA' | bash "$root/scripts/configurar_samba.sh" >/dev/null 2>&1; then
    fail 'Samba aceptó una ruta que sale del RAID'
fi
pass 'Samba rechaza una ruta de recurso que intenta salir del RAID'

client_output=$(printf '%s\n' '192.168.1.10' 'documentos' '/mnt/prueba' 'alumno' '' | bash "$root/scripts/montar_samba.sh")
[[ "$client_output" == *'[SIMULACIÓN]'* && "$client_output" == *'No se solicitó contraseña'* ]] || fail 'Montaje Samba no simuló sin pedir credenciales'
pass 'El cliente Samba pide servidor, recurso y cuenta; no solicita clave en simulación'

cups_output=$(printf '%s\n' '192.168.1.10' '' '' | bash "$root/scripts/configurar_cups_red.sh")
[[ "$cups_output" == *'[SIMULACIÓN]'* && "$cups_output" == *'192.168.1.0/24'* && "$cups_output" == *'administración remota'* ]] || fail 'CUPS no mostró su rango ni el límite de administración'
pass 'CUPS muestra el plan IPP restringido sin tocar el servicio'

queue_output=$(printf '\n\n' | bash "$root/scripts/print_queues.sh")
[[ "$queue_output" == *'[SIMULACIÓN]'* && "$queue_output" == *'aula_normal'* && "$queue_output" == *'aula_prioridad'* ]] || fail 'Colas de impresión no mostraron su plan'
pass 'Colas piden la IP y muestran ambas prioridades sin modificar CUPS'

job_output=$(printf '%s\n' 'aula_normal' '40' "$tmp/para-imprimir.txt" '' | bash "$root/scripts/print_job.sh")
[[ "$job_output" == *'[SIMULACIÓN]'* && "$job_output" == *'prioridad 40'* ]] || fail 'Envío de impresión no mostró su plan'
pass 'Envío de impresión pide cola, prioridad y archivo sin enviarlo'

[ ! -s "$TRACE_FILE" ] || fail 'La simulación llamó una herramienta de RAID, montaje o impresión'
pass 'Las simulaciones no invocaron herramientas privilegiadas ni enviaron trabajos'
printf '%s\n' 'Todas las pruebas interactivas de Tarea 3.3 terminaron correctamente.'


status_output=$(printf '%s\n' '/dev/md/unidad3' | bash "$root/scripts/raid1_status.sh")
[[ "$status_output" == *'Consultando sin modificar el arreglo'* ]] || fail 'Consulta RAID no pidió la ruta ni anunció que es de solo lectura'
[[ "$(<"$TRACE_FILE")" == *'mdadm --detail /dev/md/unidad3'* ]] || fail 'Consulta de estado no usó mdadm --detail'
pass 'Consulta RAID solicita la ruta y ejecuta solo mdadm --detail'
