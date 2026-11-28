# Guion Técnico de Grabación — Tarea 3.2
## Permisos avanzados, cuotas de disco y política de respaldos automatizados

### Requisitos previos de grabación
- **Cámara:** Webcam visible en la **esquina inferior derecha** durante todo el video.
- **Pantalla:** Editor de código a la derecha y terminal de Linux a la izquierda.
- **Duración estimada:** 8 a 10 minutos (fluido y directo al grano).

---

## 1. Introducción frente a la cámara (1:30 min)
*Mirando a la cámara antes de compartir pantalla:*

> "Hola, mi nombre es **Alan** y en este video presento la **Tarea 3.2** de Administración de Sistemas Operativos: Permisos avanzados, cuotas de disco y política de respaldos automatizados. Mi cámara web está visible en la esquina inferior derecha.
>
> En cualquier servidor empresarial existen tres problemas típicos que debemos resolver como administradores:
>
> **Primero: el descontrol en carpetas compartidas.**
> Cuando varios usuarios colaboran en un mismo directorio, los archivos suelen quedar con permisos individuales y un usuario descuidado o con malas intenciones puede borrar el trabajo de los demás. Para solucionar esto implementamos **permisos especiales POSIX**: usamos el bit **SGID** para que todo archivo nuevo herede el grupo del departamento, el **Sticky bit** para que nadie pueda borrar archivos ajenos, y **Listas de Control de Acceso (ACLs) por defecto** para garantizar la herencia automática a futuro.
>
> **Segundo: el agotamiento del disco.**
> Si no establecemos límites, un solo usuario puede saturar el almacenamiento y tirar los servicios del servidor. Para controlarlo configuramos **cuotas de disco por usuario y grupo**, estableciendo un límite blando de aviso y un límite duro que bloquea escrituras antes de que el volumen colapse.
>
> **Y tercero: la pérdida de datos ante desastres o errores humanos.**
> Diseñamos una política formal de respaldos con un **RPO de 24 horas** y un **RTO de 4 horas**, basada en respaldos completos semanales e incrementales diarios. Esto lo automatizamos mediante un script en Bash que empaqueta los datos, valida su integridad con sumas **SHA-256**, transfiere una copia a un medio secundario y deja registro en bitácoras.
>
> A continuación, paso a compartir pantalla para revisar el código de cada script y demostrar en vivo la ejecución del respaldo y la recuperación de archivos borrados."

---

## 2. Explicación de Código por Bloques (4 a 5 min)
*Mostrando el editor de código:*

### Script 1: `configs/configurar_acl.sh` (Permisos POSIX y herencia ACL)
- **Seguridad inicial (Líneas 1–13):**
  > *"Este primer bloque activa el modo estricto de Bash (`set -Eeuo pipefail`) para evitar que el script se rompa a mitad de camino, y valida que los nombres de grupo sean correctos."*
- **Captura de datos (Líneas 15–22):**
  > *"Aquí le pregunta al usuario la ruta y el grupo. Por defecto toma `/srv/compartido/sistemas` y el grupo `sistemas`, asegurándose de que la ruta resida dentro de `/srv` y no suba niveles."*
- **Modo simulación (Líneas 23–35):**
  > *"Te muestra el plan con los comandos exactos. Si solo damos Enter no toca el disco; para aplicar los cambios exige escribir la palabra APLICAR."*
- **Comandos nucleares (Líneas 36–47):**
  > *"Este bloque ejecuta los comandos clave: `install -d -m 3770` para crear la carpeta con **SGID** (bit 2, para que los archivos hereden el grupo) y **Sticky bit** (bit 1, para que nadie borre archivos ajenos). Luego aplica `setfacl -m` para dar permisos al grupo y `setfacl -d` por defecto para que cualquier carpeta futura herede automáticamente estas reglas."*

---

### Script 2: `configs/configurar_cuotas.sh` (Cuotas de usuario y grupo)
- **Seguridad y validaciones (Líneas 1–20):**
  > *"Este bloque valida las entradas del usuario y comprueba que los límites sean números enteros válidos entre 1 y 10,240 Gigabytes."*
- **Captura y valores por defecto (Líneas 21–37):**
  > *"Pregunta el punto de montaje y los límites. Por defecto toma 8 GiB blando y 10 GiB duro para el usuario `alumno`, y 40 GiB blando y 45 GiB duro para el grupo `sistemas`."*
- **Conversión matemática a bloques (Líneas 38–48):**
  > *"Aquí valida que el límite blando sea menor que el duro y hace la conversión: el comando `setquota` de Linux mide el disco en bloques de 1 KiB, así que multiplica los Gigabytes por 1024 al cuadrado para traducirlos a bloques del sistema."*
- **Modo simulación (Líneas 49–70):**
  > *"Muestra los comandos calculados y, de nuevo, solo aplica si el usuario escribe APLICAR."*
- **Comprobación de ext4 y aplicación (Líneas 71–90):**
  > *"Antes de actuar, usa `findmnt` para comprobar que el disco sea un sistema de archivos ext4 con `usrquota` y `grpquota` activos. Luego ejecuta `setquota` para usuario y grupo, y corre `repquota` para imprimir en la terminal la tabla de auditoría del disco."*

---

### Script 3: `backup.sh` (Motor de respaldo y restauración)
- **Seguridad y umask (Líneas 1–20):**
  > *"Activa el modo estricto y define `umask 077` para que los respaldos generados solo puedan ser leídos por el dueño del proceso."*
- **Modo interactivo (Líneas 31–70):**
  > *"Si se corre sin argumentos, abre un asistente interactivo que pregunta si se desea respaldar o restaurar, ofreciendo también simulación segura."*
- **Lógica de restauración (Líneas 86–111):**
  > *"Si se usa `--restore`, primero valida que la firma **SHA-256** del archivo sea idéntica a la original; si coincide, descomprime los datos en la carpeta destino y deja constancia en `restore.log`."*
- **Validaciones y cerrojo (Líneas 112–148):**
  > *"Comprueba que el destino no esté dentro del origen y usa una carpeta de bloqueo (`.backup.lock`) para evitar que dos respaldos se ejecuten al mismo tiempo."*
- **Empaquetado y archivo `.snar` (Líneas 149–177):**
  > *"Si el respaldo es Full, empaqueta todo en `.tar.gz`. Si es Incremental, lee el inventario `.snar` para empaquetar **únicamente lo que se modificó o creó hoy**. Al terminar, genera la firma `.sha256` y registra en `backup.log`."*
- **Transferencia secundaria (Líneas 178–193):**
  > *"Copia el respaldo y su hash a un medio secundario montado, recalculando el hash allá para certificar que la copia remota llegó íntegra."*

---

### Script 4: `cron/programar_backup.sh` (Automatización en Crontab)
- **Localización y captura (Líneas 1–22):**
  > *"Localiza la ruta de `backup.sh` y pregunta el horario deseado, tomando por defecto las 02:00 AM y los domingos para el respaldo completo."*
- **Validaciones de ruta (Líneas 23–42):**
  > *"Valida formatos de hora y asegura que las rutas existan y no se solapen."*
- **Reglas de la política (Líneas 43–55):**
  > *"Arma las dos reglas del cron: `0 2 * * 0` para la copia completa los domingos, y `0 2 * * 1-6` para las copias incrementales de lunes a sábado."*
- **Instalación idempotente (Líneas 56–84):**
  > *"Usa marcadores `# BEGIN` y `# END` para instalar las tareas en el crontab del usuario **sin borrar ni duplicar** ninguna otra tarea previa del sistema."*

---

## 3. Demostración en vivo en la Terminal (2 a 3 min)
*Pasando a la ventana de la terminal de Linux:*

1. Muestras la ubicación:
   ```bash
   pwd
   ls -la
   ```
2. Ejecutas el script de demostración automatizada:
   ```bash
   bash scripts/demostrar_respaldo.sh
   ```
3. Explicas lo que sucede en pantalla paso a paso mientras corre:
   - **Paso 1:** Crea los archivos de prueba `nota.txt` y `borrar.txt`.
   - **Paso 2 y 3:** Genera el respaldo **Full** y verifica su hash SHA-256 (`[OK]`).
   - **Paso 4:** Modifica `nota.txt`, crea `nuevo.txt` y **borra `borrar.txt`**. Luego genera el respaldo **Incremental**.
   - **Paso 5:** Restaura primero el Full y encima el Incremental en una carpeta limpia.
   - **Paso 6:** Comprueba que `nota.txt` tiene la versión 2, que `nuevo.txt` apareció y que `borrar.txt` fue eliminado con éxito.
4. Señalas el mensaje final:
   > *"Como observamos en pantalla, la prueba concluye con éxito total: se verificaron las sumas criptográficas SHA-256, se recuperaron los datos modificados y los registros quedaron guardados en `backup.log` y `restore.log`. Con esto queda demostrada la operatividad completa de la solución."*

---

## 4. Despedida frente a la cámara (30 seg)
*Mirando a la cámara:*

> "En conclusión, logramos cubrir todos los requerimientos de la práctica: aislamiento de carpetas compartidas con SGID y Sticky bit, administración de cuotas ext4 y una política formal de respaldos automatizada con verificación de integridad. Toda la documentación, scripts y evidencias se encuentran disponibles en el repositorio de GitHub y en el reporte técnico entregado en Teams. Muchas gracias."
