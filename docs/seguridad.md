# Seguridad y límites de autorización

## 1. Reglas de trabajo (de PROJECT_SPEC §10)
- No acceder a Proxmox ni modificar el hipervisor.
- No hacer SSH hasta tener la IP, el usuario, el método de autenticación y **autorización expresa**.
- No escanear ni descubrir equipos de la red.
- No exponer servicios a Internet.
- No reiniciar servicios ni cambiar la red, el firewall o la radio sin autorización.
- Antes de modificar un sistema: presentar un plan y hacer copia de seguridad.

## 2. Secretos y datos sensibles
| Dato | Dónde vive | Nunca en |
|---|---|---|
| Contraseñas (NMS, Grafana, MongoDB, MySQL IMS, GenieACS JWT) | `ansible/group_vars/all/vault.yml` cifrado con Ansible Vault | Git en claro, `.env` versionado |
| IMSI, K, OPc, MSISDN reales | Fichero local fuera de Git (`sims/`, ignorado) o vault | Git, logs, issues |
| Clave SSH | `~/.ssh` del portátil | Repositorio |
| Inventario real (IP) | `ansible/inventory/hosts.yml` (ignorado) | Repositorio (solo `*.example.yml`) |
| Capturas pcap | Local | Git (pueden contener IMSI) |

`.gitignore` ya excluye estos patrones. Antes de cada commit se revisa `git status` y se buscan secretos (p. ej. con `git diff --cached | grep -iE 'password|opc|ki:|imsi'`).

## 3. Riesgos identificados

| ID | Riesgo | Nivel | Mitigación |
|---|---|---|---|
| R-01 | El backend del NMS es privilegiado (`privileged`, `pid: host`, docker.sock, D-Bus) y equivale a root | **Alto** | Acceso solo desde gestión, contraseñas fuertes, commit fijado y revisión del código antes de desplegar |
| R-02 | El NMS trae contraseñas por defecto débiles (Grafana `open5gs`, SAS `admin`, JWT `changeme`) | Alto | Sobrescribirlas todas con Vault en el `.env` generado por Ansible |
| R-03 | La WebUI oficial trae `admin/1423` | Medio | Cambiarla en el primer acceso; puerto solo en gestión |
| R-04 | Muchos puertos expuestos por la red del host (8888, 3001, 3000, 9099, 7547, 7557…) | Medio | Firewall por origen |
| R-05 | El NMS es beta, de un solo mantenedor y *AI-assisted* | Medio | Plan B: WebUI oficial. Backups de `/etc/open5gs` y MongoDB |
| R-06 | Imágenes `:latest` | Medio | Fijar versiones o digest |
| R-07 | Transmisión radio no autorizada | **Alto (legal)** | Cable y atenuadores o caja apantallada; RF desactivada por defecto; autorización SETID si se radia |
| R-08 | Baicells con credenciales por defecto (`admin/admin`) y gestión por HTTP | Medio | Cambiar la contraseña; red de gestión aislada |
| R-09 | Programar SIM con claves ADM/KIC/KID erróneas inutiliza la tarjeta | Medio | Procedimiento documentado; no ejecutar sin confirmación |
| R-10 | `cookie_secure=false` en el NMS (HTTP sin TLS) | Bajo-medio | TLS con el `cert-init` o un proxy; tráfico solo en LAN |

## 4. Copias de seguridad previstas (antes de cada cambio en la Fase 3 y siguientes)
- `/etc/open5gs/` (tar con fecha).
- `mongodump` de la base `open5gs`.
- Base de datos del IMS (MySQL/MariaDB).
- Exportación de la configuración del eNB (desde su GUI) antes de tocarlo.
