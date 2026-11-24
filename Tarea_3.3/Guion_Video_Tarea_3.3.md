# Guion de grabación paso a paso — Tarea 3.3

## Objetivo del video

Este es un video independiente para Tarea 3.3. La Tarea 3.1 ya está hecha. Graba dentro de Ubuntu y coloca la cámara en la esquina inferior derecha. Mantén visibles los números de línea en el editor. Para cada punto, explica el bloque del código, ejecuta solo ese script, responde las preguntas que aparecen y comenta el resultado en pantalla.

Duración sugerida: 12–16 minutos.

## Preparación de Ubuntu

Abre Terminal dentro de la carpeta Tarea_3.3 de la VM:

~~~bash
cd ~/Unidad_3/Tarea_3.3
pwd
~~~

Di: “Esta actividad trabaja con discos virtuales, una carpeta de red y colas CUPS. Los scripts están separados para que cada paso se ejecute de manera independiente. La confirmación vacía muestra el plan sin realizar cambios.”

No escribas comandos para construir carpetas temporales o editar archivos de configuración manualmente. Cada demostración se inicia con el script del punto.

## Escena 1 — explica el RAID 1 antes de seleccionar discos

Abre scripts/raid1_setup.sh.

- Selecciona las líneas 20–31. Di: “El programa solicita dos discos y el nombre del arreglo. RAID 1 refleja los mismos datos en dos discos. Crear un arreglo escribe metadatos y puede borrar datos de las unidades elegidas; por eso se pide una frase de confirmación exacta.”
- Selecciona las líneas 58–70. Di: “La simulación enseña el comando propuesto y se detiene. Si se fuera a practicar de verdad, aquí se requiere el token ERASE_DATA_ON_SELECTED_DEVICES y discos virtuales vacíos asignados expresamente a esta VM.”
- Selecciona las líneas 79–96. Di: “Antes de iniciar el arreglo, se comprueba que sean dispositivos distintos, que existan y que no estén montados. Estas comprobaciones ayudan a detectar un objetivo incorrecto, pero no reemplazan revisar las unidades con la información de Ubuntu.”

En la terminal inicia el punto:

~~~bash
bash scripts/raid1_setup.sh
~~~

Para mostrar el modo seguro, escribe nombres ficticios como /dev/disco-demo-a y /dev/disco-demo-b y pulsa Enter en la confirmación. Di: “La pantalla muestra el plan y confirma que no tocó ningún disco.” No uses nombres de discos reales ni escribas la confirmación de borrado en una demostración.

## Escena 2 — monta un arreglo existente

Abre scripts/raid1_mount.sh.

- Selecciona las líneas 15–24. Di: “El script pregunta el dispositivo RAID y una nueva carpeta para montarlo. Antes de actuar, imprime el comando y solicita MOUNT_EXISTING_ARRAY.”
- Selecciona las líneas 42–66. Di: “El bloque real exige sudo, revisa que el montaje sea una ruta absoluta, comprueba que no se esté usando ya y no permite ocultar archivos que existan dentro de la carpeta.”

Ejecuta:

~~~bash
bash scripts/raid1_mount.sh
~~~

Deja los valores predeterminados o escribe un dispositivo ficticio y pulsa Enter en la confirmación. Di: “Solo estoy revisando el plan. En la práctica real se elegiría el RAID que ya tiene un sistema de archivos y un punto de montaje nuevo.”

## Escena 3 — consulta el estado RAID

Abre scripts/raid1_status.sh y selecciona las líneas 4–17. Di:

“Este script pregunta la ruta del arreglo, valida que esté bajo /dev/md y ejecuta mdadm --detail. Es una consulta de solo lectura; no crea ni reconstruye discos.”

En Terminal escribe:

~~~bash
bash scripts/raid1_status.sh
~~~

Escribe /dev/md/unidad3 si el arreglo de laboratorio ya existe. Muestra los dos dispositivos y el estado activo. Si no creaste el RAID, di que el comando necesita un arreglo real para producir ese estado; no presentes una simulación como si fuera un RAID activo.

## Escena 4 — configura el recurso compartido Samba

Abre scripts/configurar_samba.sh.

- Selecciona las líneas 13–27. Di: “El asistente pregunta nombre del recurso, ruta dentro de /srv/raid1, grupo Linux y subred autorizada. El recurso no admite invitados. Si pulso Enter en la última pregunta, solo se enseña la simulación.”
- Selecciona las líneas 34–47. Di: “El script valida el nombre, la ruta y el rango IPv4. También resuelve enlaces simbólicos para impedir que una ruta bajo /srv/raid1 termine apuntando fuera del arreglo. Comprueba que el RAID esté montado y que el grupo exista.”
- Selecciona las líneas 67–84. Di: “Primero crea una copia temporal del archivo y la valida con testparm. Después guarda el archivo activo, prepara los permisos del grupo y recarga smbd. Si la recarga falla, restaura el archivo previo.”

En Terminal ejecuta:

~~~bash
bash scripts/configurar_samba.sh
~~~

Responde con la carpeta del RAID, un grupo existente y la subred de tu VM. Pulsa Enter en la confirmación. Di: “El recurso muestra nombre, ruta, grupo y rango permitidos. No se modificó Samba porque elegí simular.”

Para aplicar este punto en la VM, el RAID debe estar montado en /srv/raid1, el grupo debe existir y los usuarios de prueba deben tener cuenta Linux y Samba. Escribe APLICAR_SAMBA solo después de revisar el plan y el respaldo que conservará el script.

## Escena 5 — conecta un cliente Ubuntu a Samba

Abre scripts/montar_samba.sh.

- Selecciona las líneas 12–30. Di: “El cliente pregunta la IP del servidor, nombre del recurso, carpeta local nueva y usuario. Si no se confirma, termina sin pedir la contraseña.”
- Selecciona las líneas 34–48. Di: “Después de confirmar y comprobar permisos, lee la contraseña sin mostrarla, crea un archivo de credenciales temporal con permisos privados y prepara una carpeta nueva de montaje.”
- Selecciona las líneas 50–59. Di: “mount.cifs conecta al servidor. Si falla, se limpia el directorio creado; si funciona, se elimina el archivo temporal de contraseña.”

Ejecuta:

~~~bash
bash scripts/montar_samba.sh
~~~

Escribe la IP de la VM servidor, el recurso y un punto de montaje de laboratorio. Pulsa Enter en la confirmación. Di: “La simulación no solicita contraseña ni monta la carpeta. Para una conexión real, primero se aplica Samba en el servidor y luego se confirma este montaje en el cliente.”

## Escena 6 — comparte la impresora por IPP y subred

Abre scripts/configurar_cups_red.sh.

- Selecciona las líneas 10–28. Di: “El script pregunta la dirección IPv4 del servidor y el rango CIDR autorizado. Muestra que abrirá el puerto IPP 631 para esa red, manteniendo cerrada la administración remota. La frase APLICAR_CUPS_RED es obligatoria para cambiar el servicio.”
- Selecciona las líneas 41–66. Di: “Se genera una copia candidata del archivo cupsd.conf. El bloque de acceso permite localhost y el rango especificado; los demás equipos quedan fuera. También se activan la publicación y el uso compartido de impresoras.”
- Selecciona las líneas 68–77. Di: “cupsd -t valida la sintaxis antes de reemplazar la configuración. El archivo anterior se respalda y, si systemctl no puede reiniciar CUPS, se restaura ese respaldo.”

En Terminal inicia:

~~~bash
bash scripts/configurar_cups_red.sh
~~~

Escribe la IP real asignada a Ubuntu y el rango LAN que usará el laboratorio. Pulsa Enter en la confirmación. Di: “El plan quedó visible y CUPS no se cambió. El puerto no se deja abierto a cualquier red.”

## Escena 7 — crea las colas y explica la prioridad

Abre scripts/print_queues.sh y selecciona las líneas 1–30. Di:

“El asistente pregunta la IP de la impresora y presenta dos colas: aula_normal y aula_prioridad. Usa el método IPP Everywhere, que no requiere descargar un controlador propietario para una impresora compatible. Antes de invocar lpadmin muestra el resultado esperado y pide CHANGE_CUPS_QUEUES.”

Ejecuta:

~~~bash
bash scripts/print_queues.sh
~~~

Escribe la IP de la impresora de laboratorio y pulsa Enter en la confirmación. Di: “La simulación enseña los comandos de lpadmin sin modificar CUPS. En una instalación real se revisaría que la IP responda y que la impresora admita IPP Everywhere.”

## Escena 8 — envía un archivo con prioridad elegida

Abre scripts/print_job.sh.

- Selecciona las líneas 1–31. Di: “El script pide la cola, la prioridad del trabajo de 1 a 100 y el archivo que se imprimirá. El número mayor tiene prioridad mayor dentro de la cola.”
- Selecciona las líneas 52–60. Di: “Primero se presenta el comando lp con la cola, la prioridad y el archivo. Solo se envía si se escribe SEND_FILE_TO_PRINTER.”

Ejecuta:

~~~bash
bash scripts/print_job.sh
~~~

Elige un archivo de texto de laboratorio, una cola y una prioridad; pulsa Enter en la confirmación. Di: “El comando se mostró, pero no envié nada. Para demostrar impresión real, tendría que confirmar en la VM conectada a la impresora y mostrar el trabajo en lpstat.”

## Escena 9 — ejecuta las pruebas sin tocar el equipo

En Terminal escribe:

~~~bash
bash tests/test_interactive.sh
bash tests/test_tarea33.sh
~~~

Di: “Las pruebas sustituyen mdadm, mount y lp por comandos falsos y usan entradas de práctica. Verifican que los scripts pregunten datos, simulen sin confirmar y rechacen errores. No crean un RAID, no conectan recursos y no mandan páginas a imprimir.”

## Cierre

Di: “Tarea 3.3 tiene un script independiente para crear y consultar el RAID, montar el volumen, preparar y montar Samba, abrir la impresión CUPS solo a la subred autorizada, crear las colas y mandar un trabajo con prioridad. Durante esta grabación puedo mostrar todas las simulaciones. La reconstrucción de disco y una impresión real se graban después de preparar discos virtuales vacíos y una impresora de laboratorio dentro de Ubuntu.”
