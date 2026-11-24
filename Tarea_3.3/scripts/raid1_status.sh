#!/usr/bin/env bash
set -Eeuo pipefail
array='/dev/md/unidad3'
if [ "$#" -eq 0 ]; then
    printf '%s\n' '[PASO 1/1] Estado actual del RAID'
    read -r -p 'Ruta del arreglo [ /dev/md/unidad3 ]: ' array_input || array_input=''
    [ -n "$array_input" ] && array="$array_input"
elif [ "$#" -eq 2 ] && [ "$1" = '--array' ]; then
    array="$2"
else
    printf '%s\n' 'Uso: raid1_status.sh [--array /dev/md/unidad3]' >&2
    exit 2
fi
case "$array" in /dev/md/*) ;; *) printf '%s\n' 'El arreglo debe estar bajo /dev/md' >&2; exit 2 ;; esac
command -v mdadm >/dev/null 2>&1 || { printf '%s\n' 'No se encontró mdadm; ejecute esta consulta en el servidor Linux.' >&2; exit 2; }
printf '[INFO] Consultando sin modificar el arreglo: %s\n' "$array"
exec mdadm --detail "$array"
