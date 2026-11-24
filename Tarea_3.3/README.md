# Tarea 3.3 — RAID, recursos compartidos e impresión

Cada operación se ejecuta por separado dentro de la VM Ubuntu. No se usa un lanzador general. Los scripts que escriben discos, montan recursos, editan servicios o envían trabajos muestran primero lo que harán y no continúan sin la confirmación exacta que se indica en pantalla.

## 1. Crear el RAID 1

~~~bash
bash scripts/raid1_setup.sh
~~~

Pregunta los dos discos y el nombre del arreglo. Crear el arreglo puede borrar datos de esos discos. Solo aplica si se escribe ERASE_DATA_ON_SELECTED_DEVICES y si los dispositivos pasan las validaciones; para la grabación puedes pulsar Enter y enseñar la simulación.

## 2. Consultar el RAID

~~~bash
bash scripts/raid1_status.sh
~~~

Pregunta la ruta del arreglo y ejecuta mdadm --detail. Es una consulta de solo lectura.

## 3. Montar el RAID existente

~~~bash
bash scripts/raid1_mount.sh
~~~

Pregunta el dispositivo y la carpeta de montaje. Para cambiar el estado del sistema requiere escribir MOUNT_EXISTING_ARRAY; Enter solo presenta el plan.

## 4. Configurar la carpeta Samba en el servidor

~~~bash
bash scripts/configurar_samba.sh
~~~

Pregunta el nombre del recurso, una ruta dentro de /srv/raid1, el grupo Linux autorizado y el rango IPv4 de la LAN. Deshabilita invitados, limita usuarios y clientes de red, prepara permisos de grupo 2770 y valida una copia temporal de smb.conf con testparm. Para aplicar exige APLICAR_SAMBA y sudo; guarda una copia previa y revierte la configuración si no puede recargar smbd.

## 5. Montar Samba en un cliente Ubuntu

~~~bash
bash scripts/montar_samba.sh
~~~

Pregunta IP, recurso, nueva carpeta local y cuenta. Si confirmas con MONTAR_SAMBA_SHARE y sudo, solicita la contraseña sin mostrarla, la guarda temporalmente con permisos privados y la elimina después del intento. La contraseña nunca se guarda en el proyecto.

## 6. Permitir impresión CUPS desde la LAN

~~~bash
bash scripts/configurar_cups_red.sh
~~~

Pregunta la IPv4 del servidor y la subred autorizada. Prepara escucha IPP en la interfaz indicada, activa la publicación de las colas y restringe el acceso al rango escrito; la administración remota queda cerrada. Antes de reemplazar cupsd.conf, comprueba la sintaxis y conserva un respaldo. Para aplicar requiere APLICAR_CUPS_RED y sudo.

## 7. Crear o actualizar las colas de impresión

~~~bash
bash scripts/print_queues.sh
~~~

Pregunta la IP real de la impresora y presenta dos colas: aula_normal y aula_prioridad. La cola prioritaria usa la prioridad configurada para el trabajo; para cambiar CUPS exige CHANGE_CUPS_QUEUES y sudo.

## 8. Enviar un archivo a una cola

~~~bash
bash scripts/print_job.sh
~~~

Pregunta la cola, la prioridad de 1 a 100 y la ruta del archivo. Primero enseña el comando lp. Solo envía el trabajo al escribir SEND_FILE_TO_PRINTER.

## Pruebas aisladas

~~~bash
bash tests/test_interactive.sh
bash tests/test_tarea33.sh
~~~

Las pruebas usan comandos falsos para comprobar los planes interactivos y las validaciones. No crean arreglos, no montan recursos reales, no cambian CUPS ni envían trabajos.

## Secuencia para la práctica en Ubuntu

1. Usa dos discos virtuales vacíos y confirma con cuidado sus nombres antes de crear el RAID.
2. Consulta el estado; monta el arreglo en /srv/raid1.
3. Configura Samba sobre esa carpeta y agrega usuarios de práctica al grupo indicado.
4. Si demostrarás acceso desde otra VM, ejecuta el script de montaje Samba en esa VM.
5. Conecta una impresora real o impresora de laboratorio antes de configurar sus colas.
6. Habilita CUPS en la LAN antes de enviar una página de prueba desde otro equipo.

Las operaciones con discos y servicios no se ejecutan en Windows. Se aplican solo dentro de la VM Ubuntu después de revisar la simulación.
