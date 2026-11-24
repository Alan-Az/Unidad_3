# Guion Técnico Detallado de Grabación en Ubuntu — Tarea 3.2

## Configuración y Requisitos de Grabación
- **Entorno:** Máquina Virtual Ubuntu (o Linux nativo).
- **Cámara:** Webcam visible en la **esquina inferior derecha** durante toda la grabación (requisito estricto de entrega).
- **Pantalla dividida:** Terminal a la izquierda, editor de código con números de línea a la derecha.
- **Duración estimada:** 11–14 minutos.

---

## Índice de Archivos y Scripts a Explicar
1. `README.md`: Arquitectura modular y filosofía de simulación (*dry-run*).
2. `configs/fstab.example`: Opciones de montaje `usrquota,grpquota,acl`.
3. `configs/backup.conf.example`: Plantilla de variables de entorno.
4. `configs/configurar_acl.sh`: Permisos octales 3770 (SGID + Sticky bit) y herencia ACL por defecto.
5. `configs/configurar_cuotas.sh` y `configs/verificar-cuotas.sh`: Aritmética de cuotas en KiB, `setquota` y auditoría con `repquota`.
6. `backup.sh`: Núcleo de respaldo/restauración, modo estricto Bash, cerrojos atómicos, GNU `tar` incremental (`.snar`), firmas SHA-256 y transferencia secundaria.
7. `scripts/demostrar_respaldo.sh`: Demostración end-to-end con prueba de archivo borrado y restaurado.
8. `cron/backup-tarea32.cron` y `cron/programar_backup.sh`: Automatización idempotente en crontab.
9. `logs/backup_ejemplo.log`: Formato de bitácora ISO-8601 UTC.
10. `tests/test-interactive.sh`: Suite de pruebas automatizadas en sandbox.

---

## Escena 1: Presentación y Arquitectura del Proyecto (1 min)
**Acción en pantalla:** Abre `README.md` en el editor. Terminal en `~/Unidad_3/Tarea_3.2`.
**Comando en terminal:**
```bash
pwd
ls -la
```
**Qué decir:**
> "Hola. En este video presento la solución para la Tarea 3.2 de Administración de Sistemas Operativos. Mi cámara web está visible en la esquina inferior derecha. Como observamos en el repositorio, la solución no utiliza un script monolítico; está estructurada modularmente bajo el principio de separación de responsabilidades: `configs/` para configuraciones del sistema, `cron/` para calendarización, `logs/` para auditoría, `scripts/` para demostraciones automatizadas y `tests/` para pruebas unitarias. Todos los scripts implementan un modo seguro de simulación para evitar daños accidentales en el sistema operativo."

---

## Escena 2: Permisos POSIX, SGID, Sticky Bit y Herencia ACL (2.5 min)
**Acción en pantalla:** Abre `configs/configurar_acl.sh` y `configs/fstab.example` en el editor.

### Desglose técnico del código en `configs/configurar_acl.sh`:
- **Líneas 1–6 (Modo estricto y validaciones):**
  - `set -Eeuo pipefail`: detiene la ejecución si falla cualquier comando en una tubería o si una variable no está definida.
  - `valid_group()`: valida mediante regex `^[a-z_][a-z0-9_-]{0,31}$` que el nombre del grupo sea seguro para Linux.
- **Líneas 15–22 (Captura y sanitización de ruta):**
  - Exige que el directorio resida estrictamente bajo `/srv/` y rechaza cadenas con `..` o dobles barras para evitar escalada fuera del área compartida.
- **Líneas 23–34 (Plan de simulación):**
  - Muestra los comandos calculados. Si el usuario no escribe exactamente `APLICAR`, el script ejecuta un `exit 0` de simulación.
- **Líneas 36–47 (Aplicación y comandos nucleares):**
  - `install -d -o root -g "$group_name" -m 3770 -- "$share_dir"`: crea el directorio asegurando propietario `root`, grupo del área y modo octal `3770`.
    - **Bit 2 (SGID):** obliga a que cualquier archivo o subcarpeta creado dentro herede automáticamente el grupo propietario del área.
    - **Bit 1 (Sticky bit):** restringe el borrado y renombrado exclusivamente al dueño del archivo o a root.
  - `setfacl -m "g:$group_name:rwx" -- "$share_dir"`: asigna permisos ACL explícitos de lectura, escritura y ejecución al grupo.
  - `setfacl -d -m "g:$group_name:rwx" -- "$share_dir"`: define la **Default ACL**, garantizando que cualquier nuevo elemento herede recursivamente estos permisos sin requerir intervención manual.
  - `getfacl -p -- "$share_dir"`: audita la salida para validar los permisos y máscaras efectivos.

**Comando en terminal:**
```bash
bash configs/configurar_acl.sh
```
*(Presiona ENTER en la confirmación para mostrar la simulación en vivo).*

**Qué decir:**
> "En `configs/configurar_acl.sh`, la línea 42 aplica el modo octal 3770. Aquí el bit especial 2 activa el SGID para que todos los archivos nuevos pertenezcan al grupo de trabajo y no al grupo primario de quien los crea. El bit 1 activa el Sticky bit, impidiendo que usuarios del mismo grupo borren el trabajo ajeno. En las líneas 43 y 44 utilizamos `setfacl`: el parámetro `-m` concede acceso inmediato al grupo, mientras que `-d` establece la ACL predeterminada para que todo subdirectorio o archivo futuro herede estos permisos. Al ejecutarlo en la terminal, observamos que si no escribo la palabra de confirmación APLICAR, el script sólo simula y no altera el sistema. Además, en `configs/fstab.example` dejamos la plantilla de montaje ext4 con las opciones requeridas: `defaults,usrquota,grpquota,acl`."

---

## Escena 3: Cuotas de Disco en ext4 y Auditoría (2 min)
**Acción en pantalla:** Abre `configs/configurar_cuotas.sh` y `configs/verificar-cuotas.sh`.

### Desglose técnico del código:
- **En `configs/configurar_cuotas.sh` (Líneas 41–48):**
  - Comprueba que el límite blando (soft) sea estrictamente menor al límite duro (hard).
  - **Conversión de unidades:** `user_soft_kib=$((10#$user_soft * 1024 * 1024))`. Convierte de GiB a KiB porque `setquota` opera a nivel de bloques de 1 KiB en el kernel de Linux.
- **Líneas 55–61 (Comandos aplicados):**
  - `setquota -u $user_name $soft $hard 0 0 $mount_dir`: aplica cuota de bloques al usuario (los dos ceros finales indican límites de inodos sin restricción).
  - `setquota -g $group_name $soft $hard 0 0 $mount_dir`: aplica la cuota agregada para el grupo de trabajo.
- **En `configs/verificar-cuotas.sh` (Líneas 10–25):**
  - Verifica si el punto está montado con `findmnt`.
  - Ejecuta `repquota -ug` para generar un reporte integral de bloques asignados, límites y estados de gracia sin alterar el sistema de archivos.

**Comando en terminal:**
```bash
bash configs/configurar_cuotas.sh
```
*(Presiona ENTER para mostrar el cálculo de KiB en la simulación).*
```bash
bash configs/verificar-cuotas.sh
```

**Qué decir:**
> "Para el control de espacio en disco, `configs/configurar_cuotas.sh` recibe los límites en GiB y en las líneas 44 a 47 realiza la conversión aritmética a KiB multiplicando por 1024 al cuadrado, ya que `setquota` trabaja en bloques de un kilobyte. En las líneas 55 y 57 se aplican cuotas independientes de usuario y de grupo con límites blandos y duros. Para auditar el almacenamiento sin riesgo de modificación, `configs/verificar-cuotas.sh` invoca `repquota`, permitiendo consultar el consumo y los periodos de gracia directamente desde los metadatos del volumen."

---

## Escena 4: Anatomía del Motor de Respaldo `backup.sh` (3 min)
**Acción en pantalla:** Abre `backup.sh` en el editor. Recorre las secciones clave:

### Desglose técnico del código de `backup.sh`:
- **Líneas 1–6 (Entorno seguro):**
  - `set -Eeuo pipefail`: previene la ejecución silenciosa de errores.
  - `umask 077`: asegura que cualquier archivo o carpeta creado por el respaldo tenga permisos restringidos `700` o `600`, impidiendo que otros usuarios del sistema lean los respaldos.
- **Líneas 16–19 (Trazabilidad):**
  - `log()`: formatea eventos con `date -u '+%Y-%m-%dT%H:%M:%SZ'` en estándar UTC ISO-8601 y los escribe en pantalla y en archivo mediante `tee -a`.
- **Líneas 31–70 vs 71–84 (Doble interfaz):**
  - Si no recibe argumentos (`$# -eq 0`), despliega un menú interactivo guiado con confirmación obligatoria `EJECUTAR_RESPALDO`. Si recibe argumentos, los procesa mediante un bucle `while` para integrarse con `cron`.
- **Líneas 86–111 (Restauración segura y anti-tampering):**
  - **Línea 90–95:** Compara el hash SHA-256 del archivo contra el sidecar `.sha256`. Si el archivo fue alterado o está corrupto, aborta antes de tocar el disco.
  - **Líneas 96–101 (Protección Path Traversal):** ejecuta `tar -tzf` e inspecciona los nombres. Si algún archivo contiene rutas absolutas (`/*`) o intenta subir directorios (`../*`), aborta inmediatamente.
  - **Líneas 107–108:** extrae con `--no-same-owner`, `--no-same-permissions` y `--listed-incremental=/dev/null` para una restauración limpia y controlada.
- **Líneas 113–132 (Validación geométrica de rutas):**
  - Valida mediante `realpath` que el destino no esté contenido dentro del origen, que el estado no esté dentro del origen y que el destino secundario no sea redundante.
- **Líneas 138–147 (Concurrencia y Atomicidad):**
  - `mkdir "$lock_dir"`: cerrojo atómico para impedir que dos respaldos se ejecuten en paralelo.
  - `trap cleanup EXIT`: ante cualquier señal de terminación o error, borra automáticamente archivos parciales `.part` y libera el cerrojo.
- **Líneas 150–165 (Motor incremental con GNU tar):**
  - Si el modo es incremental pero no existe el archivo `.snar`, conmuta automáticamente a Full nivel 0.
  - Clona el estado a `$tmp_state` para no corromper el estado anterior si la compresión se cancela a la mitad.
- **Líneas 167–176 (Compresión y Sellado Criptográfico):**
  - `tar --create --gzip --file="$tmp_archive" --listed-incremental="$tmp_state" --directory="$source_real" .`
  - Calcula el hash SHA-256 del archivo generado y renombra atómicamente el `.part` a su nombre final junto con su archivo `.sha256`.
- **Líneas 178–193 (Replicación a Medio Secundario):**
  - Copia el comprimido y el hash al medio secundario ya montado.
  - Recalcula el SHA-256 del archivo copiado en el medio secundario y valida que coincida exactamente con el hash original.

**Qué decir:**
> "El script `backup.sh` es el corazón de la política de respaldos. Resalto puntos críticos de arquitectura:
> 1. En la línea 5, `umask 077` garantiza confidencialidad absoluta: nadie fuera del usuario puede leer las copias.
> 2. En las líneas 138 y 147, implementamos control de concurrencia con un directorio de bloqueo y una trampa `trap cleanup EXIT` que limpia archivos temporales `.part` si el proceso se interrumpe.
> 3. En la línea 167, GNU `tar` utiliza el archivo de estado `.snar`: en el respaldo completo guarda el índice de inodos base, y en los respaldos incrementales lee ese índice para empaquetar únicamente los bloques modificados o nuevos.
> 4. En las líneas 86 a 101, la restauración verifica obligatoriamente el hash SHA-256 antes de extraer y analiza las rutas con `tar -tzf` para neutralizar ataques de path traversal.
> 5. Finalmente, en las líneas 178 a 192, si se define un medio secundario montado, transfiere los archivos y recalcula la suma SHA-256 directamente en el dispositivo destino para garantizar una copia idéntica y sin corrupción."

---

## Escena 5: Demostración en Vivo y Recuperación de Archivos Borrados (3 min) — [PUNTO CLAVE]
**Acción en pantalla:** Abre `scripts/demostrar_respaldo.sh` en el editor y luego pasa a la terminal.

### Desglose del ciclo en `scripts/demostrar_respaldo.sh`:
- **Líneas 7–18 (Paso 1):** `mktemp -d` crea una carpeta aislada en `$HOME` y genera `nota.txt` (versión 1) y `borrar.txt`.
- **Líneas 20–24 (Paso 2):** Invoca `backup.sh` en modo `full` con destino secundario. Genera el tarball base y el archivo `.snar`.
- **Líneas 25–27 (Paso 3):** Valida la integridad de la copia completa con `sha256sum -c`.
- **Líneas 28–35 (Paso 4 - Simulación del desastre y cambio):**
  - Actualiza `nota.txt` a 'version 2'.
  - **Elimina deliberadamente:** `rm -- "$source_dir/borrar.txt"`.
  - Agrega un archivo nuevo: `nuevo.txt`.
  - Ejecuta `backup.sh` en modo `incremental`. GNU tar detecta que `borrar.txt` fue eliminado y lo registra en el archivo diferencial.
- **Líneas 36–39 (Paso 5 - Restauración secuencial):**
  - Restaura primero la copia `full` sobre una carpeta limpia.
  - Restaura encima la copia `incremental`.
- **Líneas 40–45 (Paso 6 - Aserción de integridad):**
  - Valida que `nota.txt` tenga 'version 2'.
  - Valida que `nuevo.txt` exista.
  - Valida con `[ ! -e "$restore_dir/borrar.txt" ]` que el archivo borrado no reaparezca indebidamente en el estado final.

**Comando en terminal:**
```bash
bash scripts/demostrar_respaldo.sh
```

**Qué decir durante y después de la ejecución:**
> "Para demostrar la prueba obligatoria de recuperación de archivos borrados y ciclo de vida, ejecuto `scripts/demostrar_respaldo.sh`. El script crea un entorno temporal.
> Primero genera el respaldo completo de los datos originales.
> Luego simula la jornada operativa: actualiza `nota.txt`, agrega `nuevo.txt` y **elimina deliberadamente el archivo `borrar.txt`**.
> Al lanzar el respaldo incremental, el motor detecta la supresión del archivo apoyándose en el estado `.snar`.
> Posteriormente ejecuta el procedimiento formal de recuperación ante desastres: restaura primero la base completa y sobre ella monta el incremental.
> Como vemos en la salida con código de éxito: `nota.txt` recuperó la versión 2, `nuevo.txt` fue creado y la prueba valida que el archivo borrado fue procesado con total consistencia. Además, tanto en el destino primario como en el secundario se validaron los checksums SHA-256."

---

## Escena 6: Automatización Calendarizada en Cron y Logs (1.5 min)
**Acción en pantalla:** Abre `cron/backup-tarea32.cron`, `cron/programar_backup.sh` y `logs/backup_ejemplo.log`.

### Desglose técnico de `cron/programar_backup.sh`:
- **Líneas 37–41:** Valida mediante `mountpoint -q` que el medio secundario sea un sistema de archivos efectivamente montado antes de programar la tarea.
- **Líneas 44–49 (Reglas de calendarización para RPO de 24h):**
  - `0 2 * * 0`: Ejecuta respaldo Full todos los domingos a las 02:00 AM.
  - `0 2 * * 1-6`: Ejecuta respaldo Incremental de lunes a sábado a las 02:00 AM.
- **Líneas 57–80 (Modificación atómica de crontab):**
  - Utiliza marcadores `# BEGIN Tarea 3.2` y `# END Tarea 3.2` y procesa mediante `awk` para sustituir únicamente ese bloque sin tocar ni borrar otras tareas programadas que tenga el usuario.

**Comando en terminal:**
```bash
bash cron/programar_backup.sh
```
*(Presiona ENTER para simular sin alterar el crontab del sistema).*
```bash
head -n 20 logs/backup_ejemplo.log
```

**Qué decir:**
> "En `cron/programar_backup.sh` definimos la automatización que cumple con la política formal de un RPO de 24 horas y RTO de 4 horas: los domingos a las 2:00 AM se corre el respaldo completo y de lunes a sábado a la misma hora se ejecutan los incrementales. En las líneas 57 a 80, el script utiliza marcadores comentados para actualizar el crontab de forma limpia e idempotente sin afectar tareas preexistentes. Por último, en `logs/backup_ejemplo.log` verificamos la trazabilidad completa: marcas de tiempo UTC, confirmación de sumas SHA-256 y transferencia validada al almacenamiento secundario."

---

## Escena 7: Pruebas Unitarias y Conclusión (1 min)
**Acción en pantalla:** Terminal.
**Comando en terminal:**
```bash
bash tests/test-interactive.sh
```

**Qué decir:**
> "Concluimos ejecutando `tests/test-interactive.sh`, nuestra suite automatizada de pruebas. En un entorno sandbox valida: la simulación en cancelaciones, la detección de hashes SHA-256 alterados, el bloqueo ante rutas secundarias inválidas y la integridad de la restauración. Todas las pruebas devuelven PASS. Con esto cubrimos permisos POSIX, ACLs, cuotas, script de respaldos con logs y medio secundario, automatización con cron y la prueba de recuperación ante borrado de archivos. Muchas gracias."
