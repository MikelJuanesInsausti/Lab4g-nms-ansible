# Plan de fases y pruebas de aceptación

Cada fase **requiere aprobación expresa** del usuario antes de empezar (salvo la Fase 1).

| Fase | Contenido | Entrada (requisitos previos) | Salida |
|---|---|---|---|
| 1. Investigación y diseño | Este repositorio de documentación | — | Documentos en `docs/`, decisiones propuestas |
| 2. Preparación del servidor | Comprobaciones de solo lectura por SSH | IP, usuario, clave y autorización | Informe de preparación (CPU/AVX, RAM, disco, NIC, kernel) |
| 3. EPC + NMS | MongoDB, Open5GS, WebUI y NMS | Fase 2 aprobada, DT-01/02/04 aceptadas | EPC operativo, NMS accesible |
| 4. IMS | Kamailio, PyHSS, RTPengine y DNS | Fase 3 OK, terminales y SIM identificados | Registro IMS y, si es compatible, llamada |
| 5. Baicells | Conexión S1 y registro de UE | Modelo y firmware, condiciones RF legales | Attach de UE y datos |
| 6. Ansible | Roles, playbooks, idempotencia y recuperación | Despliegue manual validado | `site.yml` reproducible |

> El orden real de las fases 4 y 5 puede invertirse: el IMS solo se puede probar de extremo a extremo con radio. Se propone 3 → 5 → 4.

## Pruebas de aceptación

### Fase 2
- **PA-2.1** Ubuntu 24.04, con ≥ 4 vCPU, ≥ 8 GB de RAM y ≥ 40 GB libres.
- **PA-2.2** `grep -c avx /proc/cpuinfo` > 0.
- **PA-2.3** `modinfo sctp` y `/dev/net/tun` disponibles.
- **PA-2.4** Conectividad a Internet y resolución DNS.

### Fase 3 — EPC y NMS
- **PA-3.1** `systemctl is-active` de mmed, hssd, pcrfd, sgwcd, sgwud, smfd y upfd = `active`. Los NF 5GC, deshabilitados.
- **PA-3.2** `ss -lnp` muestra SCTP 36412 en la IP de S1 y UDP 2152 en la IP S1-U.
- **PA-3.3** `ip a` muestra `ogstun` (10.45.0.1) y `ogstun2` (10.46.0.1). `ip_forward=1`. Regla NAT presente.
- **PA-3.4** Alta, modificación y baja de un abonado de prueba desde el NMS (o la WebUI) y comprobación en MongoDB.
- **PA-3.5** `curl :9090/metrics` responde en MME y SMF. Grafana muestra datos.
- **PA-3.6** Backup y restauración de `/etc/open5gs` y MongoDB probados.

### Fase 5 — Radio
- **PA-5.1** La GUI del eNB muestra *MME Status: Connected* y *Cell: Active*. El log del MME registra el S1 Setup.
- **PA-5.2** Attach de dos UE con SIM de OpenCells (el log del MME muestra el attach del IMSI).
- **PA-5.3** El UE obtiene IP de 10.45.0.0/16 y navega (ping a 8.8.8.8 y una web).
- **PA-5.4** Las pruebas RF se hacen en condiciones autorizadas (cable, atenuadores o apantallamiento), y queda documentado.

### Fase 4 — IMS
- **PA-4.1** El UE abre una segunda PDN en el APN `ims` (10.46.0.0/16) y recibe la P-CSCF.
- **PA-4.2** REGISTER SIP con 200 OK en la S-CSCF (IMS AKA).
- **PA-4.3** Llamada UE1 → UE2: INVITE/180/200, bearer dedicado QCI 1 creado (log del SMF/PCRF), audio bidireccional.
- **PA-4.4** Si algún terminal no es compatible, se documenta la causa (carrier config, ARA-M, modelo).

### Fase 6 — Ansible
- **PA-6.1** `ansible-playbook site.yml` en una VM limpia deja el sistema conforme a PA-3.x.
- **PA-6.2** Una segunda ejecución da `changed=0`.
- **PA-6.3** Cada fase se puede ejecutar por separado (`--tags` o playbooks por fase).
- **PA-6.4** `ansible-lint` sin errores. No hay secretos fuera de Vault.
