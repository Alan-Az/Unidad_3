# Tarea 3.2 — permisos, cuotas y respaldos

Este proyecto está organizado para ejecutarse en una máquina virtual Ubuntu. Cada punto tiene un script independiente; no hay un lanzador general. Al empezar, los scripts muestran el plan. Si se deja vacía la confirmación, simulan y no aplican cambios. Para aplicar, hay que escribir la palabra exacta que muestra cada programa.

## Punto 1 — permisos POSIX y ACL

~~~bash
bash configs/configurar_acl.sh
~~~

Pregunta la ruta compartida y el grupo de Linux. Propone SGID, sticky bit y ACL predeterminada. Al confirmar con APLICAR, requiere sudo y limita la ruta a /srv después de resolver enlaces simbólicos.

## Punto 2 — cuotas de usuario y grupo

~~~bash
bash configs/configurar_cuotas.sh
~~~

Pregunta el punto de montaje, los usuarios, el grupo y los límites. Presenta los comandos que ejecutaría y una comprobación posterior. Enter deja todo en simulación; APLICAR intenta configurar el volumen señalado y requiere sudo.

## Punto 3 — respaldo manual y restauración

~~~bash
bash backup.sh
~~~

Pregunta si se hará un respaldo o una restauración. Para respaldar, solicita origen, destino, archivo de estado, modalidad completa/incremental y un destino secundario ya montado si se desea. Para restaurar, solicita el archivo y el destino. Las confirmaciones son EJECUTAR_RESPALDO y RESTAURAR_RESPALDO.

## Demostración grabable del respaldo

~~~bash
bash scripts/demostrar_respaldo.sh
~~~

Crea archivos ficticios en una carpeta nueva dentro del usuario, hace una copia completa, verifica su SHA-256, cambia y elimina archivos, genera una incremental y restaura ambas. Imprime la ruta de la demostración y conserva los archivos para revisarlos; no usa datos personales ni borra esa carpeta.

## Punto 4 — programación del respaldo

~~~bash
bash cron/programar_backup.sh
~~~

Pregunta el origen, destino, estado, destino secundario opcional y horario. Muestra una copia completa semanal y copias incrementales los demás días. Enter muestra la simulación. APLICAR modifica solo su bloque marcado dentro del crontab del usuario actual y conserva las otras entradas.

## Pruebas aisladas

~~~bash
bash tests/test-interactive.sh
~~~

La prueba usa carpetas temporales y un crontab falso. Comprueba las entradas interactivas, las simulaciones, las confirmaciones, la restauración y que las tareas anteriores del crontab permanezcan intactas.

## Notas para Ubuntu

- Instala las dependencias indicadas por cada script dentro de la VM, no en Windows.
- Antes de aplicar cuotas, confirma con findmnt que seleccionaste el volumen virtual correcto y que ese sistema de archivos admite cuotas.
- El respaldo secundario debe estar montado antes de iniciar la copia.
- La carpeta de demostración contiene solo archivos de práctica; al terminar, puedes borrarla desde el administrador de archivos después de guardar la evidencia.
