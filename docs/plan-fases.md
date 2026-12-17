# Plan de fases y pruebas de aceptación

Cada fase **requiere aprobación expresa** del usuario antes de empezar.

> **Renumeración (2026-12-15), acordada con el usuario.** El plan original de PROJECT_SPEC §12 tenía 6 fases. Se agrupan en 3 para que el historial en GitHub sea más claro:
>
> | Fase nueva | Fases originales (PROJECT_SPEC §12) |
> |---|---|
> | **Fase 1:** core LTE operativo | 1 (investigación), 2 (servidor), 3 (EPC + NMS) y 5 (Baicells) |
> | **Fase 2:** IMS / VoLTE | 4 (IMS) |
> | **Fase 3:** automatización con Ansible | 6 (Ansible) |
>
> Las pruebas se identifican por área (`PA-SRV`, `PA-EPC`, `PA-RAN`, `PA-IMS`, `PA-ANS`) y no por número de fase.

| Fase | Contenido | Estado | Rama / PR |
|---|---|---|---|
| **1. Core LTE operativo** | Investigación y diseño, preparación de la VM, MongoDB, Open5GS (solo EPC), NMS, conexión del eNodeB Baicells, attach y datos de 2 UE | ✅ Completada (2026-12-15) | `fase1-investigacion` (PR #1) + `fase1-cierre` |
| **2. IMS / VoLTE** | Módulo IMS del NMS (Kamailio P/I/S-CSCF, PyHSS, RTPengine, BIND9, MariaDB), abonados IMS desde el NMS, registro y llamadas | ✅ Completada (PA-IMS.1-5) | `fase2-ims` |
| **3. Ansible** | Roles y playbooks a partir del despliegue validado, idempotencia, instalación desde cero y recuperación | ✅ Completada (2026-12-17): VM limpia → llamada VoLTE (PA-ANS.1-3); `ansible-lint` pendiente | `fase3-ansible` |

---

## Fase 1 — Core LTE operativo ✅

### Preparación del servidor (PA-SRV)
Detalle en `docs/informe-preparacion-servidor.md`.

| Prueba | Resultado |
|---|---|
| PA-SRV.1 Ubuntu 24.04, ≥ 4 vCPU, ≥ 8 GB de RAM | ✅ 24.04.3; 4 vCPU (ampliadas por el usuario); 7,8 GB + 4 GB de swap |
| PA-SRV.2 AVX | ✅ AVX/AVX2 (CPU en modo `host`) |
| PA-SRV.3 SCTP y `/dev/net/tun` | ✅ |
| PA-SRV.4 Internet y DNS | ✅ |
| Disco ≥ 40 GB libres | ⚠️ 19 GB libres: **ampliar a ~60 GB antes de la Fase 2** |

### Core EPC y NMS (PA-EPC)
Instalación detallada en `docs/instalacion.md`.

| Prueba | Resultado |
|---|---|
| PA-EPC.1 Servicios EPC activos; 5GC desactivado | ✅ mmed, hssd, pcrfd, sgwcd, sgwud, smfd y upfd activos; 0 NF de 5GC activos |
| PA-EPC.2 S1-MME y S1-U en la IP de la VM | ✅ SCTP 36412 y UDP 2152 escuchando |
| PA-EPC.3 `ogstun`/`ogstun2`, `ip_forward`, NAT | ✅ 10.45.0.1/16 y 10.46.0.1/16; `ip_forward=1`; MASQUERADE de 10.45.0.0/16 |
| PA-EPC.4 Abonados | ✅ 2 abonados (internet QCI 9 + ims QCI 5, con MSISDN). Pendiente: probar el alta, modificación y baja desde la interfaz del NMS |
| PA-EPC.5 Métricas | ✅ `:9090/metrics` en MME, SMF, UPF, HSS y PCRF; Prometheus los ve `up`. AMF y PCF aparecen `down` porque son de 5G y están desactivados (esperado) |
| PA-EPC.6 Backup / restauración | ✅ `mongodump` + tar de `/etc/open5gs`; restauración probada en una BD temporal |
| PA-EPC.7 Firewall | ✅ NMS (8888) y Grafana (3000) accesibles desde la LAN; Prometheus (9099) bloqueado desde fuera |
| PA-EPC.8 Arranque tras reinicio | ⏳ No probado: la VM no se ha reiniciado sin autorización |

### Radio (PA-RAN)
| Prueba | Resultado |
|---|---|
| PA-RAN.1 S1 Setup | ✅ `eNB-S1 accepted` y `Number of eNBs is now 1`; SCTP 36412 establecido (heartbeats OK); sin fallos de S1 Setup (PLMN 001/01, TAC 1) |
| PA-RAN.2 Attach de 2 UE | ✅ `Attach complete` de los 2 IMSI. El primer attach muestra `EMM_CAUSE[21]` (resincronización de SQN), que es normal |
| PA-RAN.3 IP y navegación | ✅ APN internet: los UE reciben 10.45.0.x y navegan (~18 MB por `ogstun` en las primeras pruebas) |
| PA-RAN.4 Condiciones RF | Responsabilidad del usuario (DT-08) |

**Observaciones al cerrar la Fase 1:**
- Los móviles también abren la PDN `ims` (10.46.0.x), pero la cierran enseguida porque aún no hay P-CSCF. Es lo esperado.
- El log del NMS consulta Kamailio y el AMF, que aún no están instalados o están desactivados. Los avisos desaparecen con la Fase 2.

---

## Fase 2 — IMS / VoLTE (completada)

**Resultado (2026-12-15):** registro IMS y llamada VoLTE entre los 2 móviles funcionando, con bearer QCI 1. Detalle, problemas encontrados y soluciones en [`ims.md`](ims.md).

**Enfoque acordado:** usar el **módulo IMS del propio NMS** (DT-03, opción A). Los abonados IMS se gestionan desde la interfaz del NMS, que sincroniza IMPI/IMPU con PyHSS a partir de la base de datos de Open5GS.

Requisitos previos:
- Disco ampliado a ~60 GB.
- Copia de seguridad de `/etc/open5gs`, MongoDB y ufw.
- Terminales ya probados por el usuario en VoLTE con Open5GS.

| Prueba | Criterio |
|---|---|
| PA-IMS.1 | Servicios del IMS activos (P/I/S-CSCF, PyHSS, RTPengine, BIND9, MariaDB). Diameter Cx (CSCF ↔ PyHSS) y Rx (P-CSCF ↔ PCRF) conectados |
| PA-IMS.2 | El SMF entrega la P-CSCF en la PDN `ims`, y el UE mantiene esa PDN abierta |
| PA-IMS.3 | REGISTER SIP con 200 OK en la S-CSCF (IMS AKA) para los 2 UE |
| PA-IMS.4 | Llamada UE1 → UE2: INVITE/180/200, bearer dedicado QCI 1 (log del SMF/PCRF), audio en los dos sentidos |
| PA-IMS.5 | Alta de un abonado nuevo desde el NMS que queda disponible tanto en el EPC como en el IMS |
| PA-IMS.6 | Si algún terminal falla, se documenta la causa |

---

## Fase 3 — Ansible

| Prueba | Criterio |
|---|---|
| PA-ANS.1 | `ansible-playbook site.yml` en una VM limpia deja el sistema conforme a PA-EPC.x (y a PA-IMS.x si se incluye el IMS) |
| PA-ANS.2 | Una segunda ejecución da `changed=0` |
| PA-ANS.3 | Cada componente se puede ejecutar por separado (`--tags` o playbooks por componente) |
| PA-ANS.4 | `ansible-lint` sin errores. No hay secretos fuera de Vault. El alumno solo necesita `ansible-playbook ... -K` |

**Resultados (2026-12-17), VM Ubuntu 24.04.3 limpia (4 vCPU, 7 GB, 60 GB):**

| Prueba | Resultado |
|---|---|
| PA-ANS.1 | ✅ `failed=0` en ~8 min. Servicios, puertos y enlaces Diameter verificados. Con el eNodeB apuntando a la VM nueva (tras **reiniciarlo**), los 2 móviles hacen attach, registran en el IMS y se llaman por VoLTE |
| PA-ANS.2 | ✅ Segunda ejecución `changed=0` (tras corregir el falso cambio de `docker compose up`) |
| PA-ANS.3 | ✅ Roles con `--tags`; probados `subscribers,ims,verify` y `nms` por separado |
| PA-ANS.4 | 🟡 Secretos solo en Vault (`tools/crear-vault.sh`); modo "todo en la misma VM" probado (`changed=0`). `ansible-lint` aún sin pasar |
