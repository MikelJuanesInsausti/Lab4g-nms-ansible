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

---

## Resultados — Fase 3 (2026-12-15)

| Prueba | Resultado |
|---|---|
| PA-3.1 Servicios EPC activos; 5GC desactivado | ✅ mmed, hssd, pcrfd, sgwcd, sgwud, smfd y upfd activos; 0 NF de 5GC activos |
| PA-3.2 S1-MME y S1-U en la IP de la VM | ✅ SCTP 36412 y UDP 2152 escuchando |
| PA-3.3 `ogstun`/`ogstun2`, `ip_forward`, NAT | ✅ 10.45.0.1/16 y 10.46.0.1/16; `ip_forward=1`; MASQUERADE de 10.45.0.0/16 |
| PA-3.4 Abonados | ✅ 2 abonados en MongoDB (internet QCI 9 + ims QCI 5). Falta probar el alta, modificación y baja desde la interfaz del NMS (la hace el usuario) |
| PA-3.5 Métricas | ✅ `:9090/metrics` en MME, SMF, UPF, HSS y PCRF; Prometheus los ve `up`. Los objetivos AMF y PCF aparecen `down` porque son de 5G y están desactivados (esperado) |
| PA-3.6 Backup / restauración | ✅ `mongodump` + tar de `/etc/open5gs`; restauración probada en una BD temporal |
| Firewall | ✅ NMS (8888) y Grafana (3000) accesibles desde la LAN; Prometheus (9099) no accesible desde fuera |

**Pendiente:** comprobar que todo vuelve a arrancar tras un **reinicio** de la VM (no se ha reiniciado sin autorización).

**Avisos conocidos del log del NMS:** consulta Kamailio y el AMF, que no están instalados o están desactivados. Desaparecen al instalar el IMS en la Fase 4; se pueden ignorar.

## Resultados — Fase 5, radio (2026-12-15)

El usuario apuntó el eNodeB Baicells (IP en la LAN de laboratorio) a la IP de la VM.

| Prueba | Resultado |
|---|---|
| PA-5.1 S1 Setup | ✅ `eNB-S1 accepted` y `Number of eNBs is now 1`; asociación SCTP 36412 establecida (heartbeats OK); sin fallos de S1 Setup (PLMN 001/01, TAC 1) |
| PA-5.2 Attach de 2 UE | ✅ `Attach complete` de los 2 IMSI de prueba. El primer attach muestra `EMM_CAUSE[21]` (resincronización de SQN con la SIM), que es normal la primera vez |
| PA-5.3 IP y navegación | ✅ APN internet: los UE reciben 10.45.0.x y navegan (~18 MB por `ogstun` en las primeras pruebas) |
| PA-5.4 Condiciones RF | Responsabilidad del usuario (ver DT-08) |

**Observación para la Fase 4:** los móviles abren también la PDN `ims` (reciben 10.46.0.x), pero la cierran enseguida porque aún no hay P-CSCF. Es lo esperado hasta instalar el IMS.
