# Unidad 3: scripts interactivos por punto

Objective: Add separate, input-driven scripts for the requested operational points in Tarea 3.2 and Tarea 3.3, then align their tests and video guides.
Branch: main. Delivery: local only; do not publish or push. Test runner: Bash on Ubuntu VM (and available local Bash if present).

## Specs

### S1 — Separate point-level scripts
User wording: “no me refieero a tener solamente 1 script si no que tener scripts divididos para cada punto pedido en las actividades para ejecutar uno por uno y si alguno ocupa datos que los pida”
Acceptance: provide one independently executable script per operational point; do not add one master launcher. Each script asks for only the values it needs and prints clear phase/status messages.

### S2 — Explain while demonstrating
User wording: “los scripts muestren el proceso” and “asi no le mostramos al usuario que tiene que escribir de codigo en codigo si no que lo explicamos cuando mostramos los scripts”
Acceptance: recording guides tell the student to explain code selections, launch one point-level script, answer prompts, and narrate observed output instead of entering setup commands one by one.

### S3 — Safety and scope
User wording: “siempre y cuando no afecte negativamente al equipo”
Acceptance: keep destructive or privileged operations out of the default path; any live apply requires an explicit typed confirmation and appropriate target validation. Leave Tarea 3.1 untouched. Do not publish or push.

## Tasks
- T1 — S1/S3 — inline — complete — Tarea 3.2 ACL and quota scripts ask for values and default to simulation; tests/test-interactive.sh passed the ACL/quota prompt, safe-default, and path-boundary checks.
- T2 — S1/S2/S3 — inline — complete — Tarea 3.2 backup/restore and scheduling are interactive; scripts/demostrar_respaldo.sh creates isolated demo data; the interactive suite passed backup, restore, scheduling, and demo checks.
- T3 — S1/S3 — inline — complete — Tarea 3.3 RAID, Samba, CUPS, queue, and print-job operations are separate and prompt for their required values; tests/test_tarea33.sh and tests/test_interactive.sh passed.
- T4 — S2/S3 — inline — complete — both READMEs and video guides describe point-by-point execution and explain the scripts before launch.

## Log

### L1 — Original request
“hagamos esto, automatisemos todo lo posible, para que solo le pidamos al usaurio datos al usaurio que el escriba y yo, y los scripts muestren el proceso, asi no le mostramos al usaurio que tiene que escribir de codigo en codigo si no que lo explicamos cuando mostramos los scripts”

### L2 — Clarification
“no me refieero a tener solamente 1 script si no que tener scripts divididos para cada punto pedido en las actividades para ejecutar uno por uno y si alguno ocupa datos que los pida”

### L3 — Repeated clarification and verification
User reiterated: “no me refieero a tener solamente 1 script si no que tener scripts divididos para cada punto pedido en las actividades para ejecutar uno por uno y si alguno ocupa datos que los pida”. The existing Tarea 3.3 integration test was updated to provide the simulated printer IP and a blank confirmation to the new interactive queue script. Verified on 2026-11-16: Tarea_3.2/tests/test-interactive.sh, Tarea_3.3/tests/test_tarea33.sh, and Tarea_3.3/tests/test_interactive.sh all completed successfully under local Git Bash with temporary data and mocked system tools. No live Ubuntu VM disks, RAID devices, Samba service, or CUPS service were exercised.
### L4 — RAID path validation and verification status

The task clarification is satisfied by separate, prompt-driven scripts for each operational point in Tarea 3.2 and Tarea 3.3; no master launcher was introduced. An independent review found that `raid1_mount.sh` could accept a traversal path such as `/dev/md/../sda1`. The script now restricts the source to a direct array name under `/dev/md`, and `test_interactive.sh` includes a regression case. The previous interactive suites passed before this fix. A post-fix rerun was unavailable in this Windows session because `bash` resolves to the WSL shim and `/bin/bash` is missing; run the suites in Ubuntu to close that check.