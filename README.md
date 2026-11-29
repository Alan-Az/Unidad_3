# Unidad 3: Gestión del Servidor

**Competencia específica:** Conoce, configura y gestiona usuarios, sistemas de archivos y dispositivos mediante el uso de la interfaz gráfica y línea de comandos para el sistema operativo.

---

## Estructura General del Repositorio

El repositorio está estructurado en tres módulos principales correspondientes a las entregas de la unidad:

```text
Unidad_3/
├── README.md                           # Índice general y documentación global del repositorio
├── Tarea_3.1/                          # Automatización de usuarios, grupos y políticas de acceso
│   ├── README.md                       # Documentación técnica y guía de ejecución
│   ├── usuarios.csv                    # Archivo de lote de usuarios para pruebas
│   ├── docs/                           # Manual técnico en PDF/MD, diagramas y capturas
│   ├── linux/                          # Scripts de altas/bajas y directivas PAM/sudoers (Bash)
│   └── windows/                        # Scripts de altas/bajas y directivas de seguridad (PowerShell)
├── Tarea_3.2/                          # Permisos avanzados, cuotas de disco y política de respaldos
│   ├── README.md                       # Documentación técnica y guía de ejecución interactiva
│   ├── backup.sh                       # Script principal de respaldo y restauración en Bash
│   ├── backup.ps1                      # Script de respaldo en PowerShell
│   ├── configs/                        # Plantillas fstab, configuraciones y verificación de cuotas y ACL
│   ├── cron/                           # Crontabs de ejemplo y script de programación automática
│   ├── docs/                           # Reporte técnico en PDF/MD y evidencias de restauración
│   ├── logs/                           # Registros de respaldo y pruebas
│   ├── scripts/                        # Scripts de demostración interactiva
│   ├── tests/                          # Pruebas automatizadas e interactivas aisladas
│   └── windows/                        # Guía de configuración de tareas programadas en Windows
└── Tarea_3.3/                          # Almacenamiento redundante (RAID/NAS) y colas de impresión
    ├── README.md                       # Documentación técnica y guía de ejecución interactiva
    ├── config/                         # Archivos de configuración: smb.conf, exports (NFS), cupsd.conf
    ├── docs/                           # Reporte técnico en PDF/MD y diagramas
    ├── logs/                           # Logs de simulación de degradación y reconstrucción RAID
    ├── scripts/                        # Scripts independientes de RAID, Samba y CUPS
    └── tests/                          # Pruebas automatizadas e interactivas
```

---

## Resumen de Módulos y Entregables

### [Tarea 3.1: Automatización de administración de usuarios, grupos y políticas de acceso](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.1/README.md)
* **Scripts:** Altas y bajas automatizadas por lotes (`altas.sh`, `bajas.sh`, `Altas.ps1`, `Bajas.ps1`).
* **Directivas de Seguridad:** Restricción horaria (`time.conf`), elevación controlada (`sudoers_tarea31`), y bloqueo por intentos fallidos (`faillock.conf`, `net accounts`).
* **Entregables:** [Manual Técnico en PDF](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.1/docs/manual_tecnico_U3_1.pdf), esquema organizativo en SVG y capturas de validación.

### [Tarea 3.2: Permisos avanzados, cuotas de disco y política de respaldos automatizados](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.2/README.md)
* **Permisos y Cuotas:** Scripts y plantillas para permisos POSIX (SGID, sticky bit), ACLs y cuotas de usuario/grupo por sistema de archivos.
* **Respaldos:** Scripts de respaldo completos e incrementales con verificación SHA-256 (`backup.sh`, `backup.ps1`), crontab programable (`cron/backup-tarea32.cron`) y simulación segura de restauración.
* **Entregables:** [Reporte Técnico en PDF](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.2/docs/reporte-tecnico.pdf) con diseño RTO/RPO y evidencias de restauración.

### [Tarea 3.3: Configuración de almacenamiento redundante (RAID/NAS) y colas de impresión](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.3/README.md)
* **RAID y Recursos Compartidos:** Creación, monitoreo y montaje de RAID 1 por software (`mdadm`), recursos compartidos Samba y NFS con validación de sintaxis (`testparm`).
* **Servidor de Impresión:** Configuración de CUPS con colas de impresión diferenciadas por prioridad (`print_queues.sh`, `print_job.sh`) y acceso restringido por LAN.
* **Entregables:** [Reporte Técnico en PDF](file:///C:/Dev/Rriojas/Unidad_3/Tarea_3.3/docs/reporte-tecnico.pdf), logs de degradación y reconstrucción simulada.
