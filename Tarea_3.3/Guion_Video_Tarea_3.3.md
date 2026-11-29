# Guion Técnico Definitivo — Grabación Tarea 3.3
## Configuración de almacenamiento redundante (RAID/NAS) y colas de impresión

### Requisitos obligatorios de grabación
- **Cámara:** Webcam visible en la **esquina inferior derecha** durante toda la grabación.
- **Pantalla:** Terminal a la izquierda y editor de código a la derecha con números de línea visibles.
- **Duración estimada:** 8 a 10 minutos (fluido y con pruebas en vivo).

---

## 1. Introducción frente a la cámara (1:30 min)
*Mirando a la cámara antes de compartir pantalla:*

> "Hola, mi nombre es **Alan** y en este video voy a presentar la **Tarea 3.3** de Administración de Sistemas Operativos: Configuración de almacenamiento redundante (RAID y NAS) y colas de impresión en red. Mi cámara web se encuentra visible en la esquina inferior derecha.
> 
> En cualquier infraestructura empresarial debemos resolver dos problemas fundamentales:
> 
> **Primero: el riesgo de pérdida por fallo de disco y el almacenamiento centralizado.**
> Si un servidor depende de un solo disco y este se daña mecánicamente, la empresa pierde su información y se detiene. Para solucionarlo implementamos un arreglo en espejo **RAID 1 usando `mdadm`**, donde todo se clona en dos discos virtuales en tiempo real; si uno falla o se desconecta, el sistema sigue funcionando sin interrupción. Encima de este arreglo montamos un servicio **NAS con Samba** para compartir carpetas en red con permisos seguros y sin invitados.
> 
> **Segundo: el descontrol y saturación de la impresión en red.**
> En una oficina las impresoras deben ser compartidas por TCP/IP y organizarse por orden de importancia para que trabajos urgentes no se queden trabados detrás de documentos comunes. Para esto configuramos **CUPS en el puerto 631** y creamos colas con asignación de prioridades mediante el comando `lp`.
> 
> A continuación, paso a compartir pantalla para revisar el código de los scripts y demostrar en vivo el estado del RAID, la prueba de desconexión con persistencia de datos y la prueba de impresión en red."

---

## 2. Explicación de Código en el Editor (3 a 4 min)
*Muestras el editor de código y vas pasando por los scripts:*

1. **`scripts/raid1_setup.sh` (Creación del RAID 1):**
   > *"Este script solicita de forma interactiva dos discos vacíos bajo `/dev` y el nombre del arreglo `/dev/md/unidad3`. Valida que sean dispositivos de bloque reales, que no estén montados y ejecuta `mdadm --create --level=1` para inicializar el espejo con dos miembros."*
2. **`scripts/raid1_mount.sh` (Montaje del RAID):**
   > *"Pide el arreglo y el punto de montaje `/srv/raid1`. Comprueba que el punto de montaje no esté ocupado y ejecuta `mount` para integrar el sistema de archivos ext4 del RAID al árbol del sistema."*
3. **`scripts/raid1_status.sh` (Consulta de Salud del RAID):**
   > *"Es un script de consulta de solo lectura. Pide la ruta del arreglo y corre `mdadm --detail` para auditar si el estado es `clean` con dos discos o `degraded` si un miembro falló."*
4. **`scripts/configurar_samba.sh` (Carpeta Compartida NAS):**
   > *"Configura el recurso compartido `documentos` dentro de `/srv/raid1/compartido`. Aplica permisos `2770` al grupo `sistemas`, prohíbe el acceso a invitados (`guest ok = no`), valida la sintaxis con `testparm` y recarga `smbd`."*
5. **`scripts/configurar_cups_red.sh` (Apertura de CUPS a la LAN):**
   > *"Abre el servidor de impresión CUPS a la red de la oficina escuchando en el puerto TCP 631 y autorizando únicamente peticiones de nuestra subred local CIDR."*
6. **`scripts/print_job.sh` (Impresión con Prioridad):**
   > *"Permite enviar archivos a la cola de impresión seleccionando un nivel de prioridad del 1 al 100 mediante `lp -q`, garantizando que los trabajos urgentes se procesen antes en el servidor."*

---

## 3. Demostración Real en Vivo en la Terminal (4 a 5 min)
*Pasas a la terminal y ejecutas la secuencia probada:*

### Bloque A: Estado inicial del RAID (2 discos activos)
1. Ejecutas:
   ```bash
   sudo ./raid1_status.sh
   ```
   *(Presionas **ENTER** en `/dev/md/unidad3`)*.
2. **Qué dices:**  
   > *"Aquí ejecutamos nuestro script de estado y vemos que `mdadm --detail` reporta el arreglo en estado 'clean' con sus 2 miembros activos y sincronizados (`sdb` y `sdc`)."*

---

### Bloque B: Prueba de duplicación y persistencia de datos
1. Escribes y consultas en vivo:
   ```bash
   echo "PRUEBA_ESPEJO_ALAN" | sudo tee /srv/raid1/clave.txt
   sudo sync
   sudo grep -a "PRUEBA_ESPEJO_ALAN" /dev/sdb
   sudo grep -a "PRUEBA_ESPEJO_ALAN" /dev/sdc
   ```
2. **Qué dices:**  
   > *"Para comprobar que el RAID 1 realmente duplica la información a nivel de hardware, buscamos la cadena en crudo dentro de `/dev/sdb` y `/dev/sdc`. Vemos que ambos discos contienen exactamente el mismo dato grabado en sus bloques."*

---

### Bloque C: Simulación de fallo (Desconexión de disco en caliente)
1. Expulsas el disco `/dev/sdb`:
   ```bash
   sudo mdadm --manage /dev/md127 --set-faulty /dev/sdb
   sudo mdadm --manage /dev/md127 --remove /dev/sdb
   ```
2. Consultas el estado degradado con tu script:
   ```bash
   sudo ./raid1_status.sh
   ```
   *(Presionas **ENTER**)*.
3. **Qué dices:**  
   > *"Simulamos la falla y desconexión en caliente del primer disco. Al consultar nuevamente, vemos que el RAID pasa a estado 'clean, degraded' con solo 1 disco activo de 2."*
4. Compruebas que el sistema sigue operando:
   ```bash
   cat /srv/raid1/clave.txt
   echo "LINEA_NUEVA_CON_DISCO_CAIDO" | sudo tee -a /srv/raid1/clave.txt
   cat /srv/raid1/clave.txt
   ```
5. **Qué dices:**  
   > *"Comprobamos la tolerancia a fallos: podemos seguir leyendo el archivo original y escribiendo nuevas líneas con el disco desconectado sin ninguna interrupción de servicio."*
6. *(Opcional)* Reincorporas el disco:
   ```bash
   sudo mdadm --manage /dev/md127 --add /dev/sdb
   ```

---

### Bloque D: Demostración de Samba (NAS en red)
1. Ejecutas:
   ```bash
   smbclient -L localhost -U alan%686868
   ```
2. **Qué dices:**  
   > *"Aquí comprobamos el servicio NAS con Samba: el recurso compartido `documentos` está montado sobre el almacenamiento RAID y disponible en la red local con permisos restringidos."*

---

### Bloque E: Prueba de Impresión en Red con Prioridad
1. Ejecutas tu script de impresión:
   ```bash
   ./print_job.sh
   ```
   - Cola: `aula_prioridad`
   - Prioridad: `80`
   - Archivo: `/srv/raid1/clave.txt` *(o `../README.md`)*
   - Confirmación: `SEND_FILE_TO_PRINTER`
2. Verificas con:
   ```bash
   lpstat -t
   ```
3. **Qué dices:**  
   > *"Por último, enviamos un trabajo a la cola compartida `aula_prioridad` con prioridad 80 usando nuestro script. El servidor CUPS lo procesó con éxito arrojando el ID de trabajo, y con `lpstat -t` comprobamos que el planificador y las colas compartidas están operando por TCP/IP en el puerto 631."*

---

## 4. Cierre frente a la cámara (30 seg)
*Mirando a la cámara:*

> "En conclusión, logramos cubrir todos los requerimientos de la Tarea 3.3: la configuración, persistencia y tolerancia a fallos de un arreglo RAID 1, el almacenamiento compartido en red con Samba y la administración de colas de impresión TCP/IP con prioridades en CUPS. Todos los scripts, configuraciones y bitácoras se encuentran en el repositorio de GitHub y en el reporte técnico entregado en Teams. Muchas gracias."
