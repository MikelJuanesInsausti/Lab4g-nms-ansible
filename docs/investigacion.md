# Investigación — Fase 1

**Fecha de consulta de todas las fuentes:** 2026-12-15
**Método:** solo lectura de documentación web y repositorios públicos. No se ha instalado nada ni se ha accedido a ningún sistema.

Leyenda: **[V]** hecho verificado en la fuente citada · **[H]** hipótesis / inferencia · **[P]** pendiente de confirmar.

---

## 1. NMS de referencia: `paulmataruso/open5gs-nms`

Repositorio: https://github.com/paulmataruso/open5gs-nms

### 1.1 Identidad y procedencia
- **[V]** Existe y es público. Descripción: *"A WebUI for Open5gs and more!"*.
- **[V]** **No es oficial de Open5GS**: es un proyecto personal de Paul Mataruso. El README declara que está *heavily AI-assisted*.
- **[V]** Licencia AGPL-3.0. ~79 estrellas, ~21 forks.
- **[P] Conclusión:** el enlace es real, pero corresponde a un NMS de terceros, no a la WebUI oficial. **Hay que confirmar con el usuario que este es el NMS que se quiere usar** (ver `docs/pendientes.md`).

### 1.2 Mantenimiento
- **[V]** ~310 commits en `main`. Último commit: 2026-11-30 (PR #159, *High Availability*). Mucha actividad a finales de noviembre de 2026.
- **[V]** No publica GitHub Releases. Versiona en `CHANGELOG.md` con el esquema `v2.0-beta_0.NN`. Última versión: **v2.0-beta_0.83 (2026-11-27)**. Sigue en **beta**.
- **[V]** 1 issue abierto y ~10 PR abiertos.
- **[H]** Proyecto activo pero con un solo mantenedor. Ya hay cambios incompatibles entre betas (p. ej. 0.72).

### 1.3 Arquitectura
- **[V]** Frontend: React 18 + TypeScript + Vite. Backend: Node.js 20 + Express. Autenticación: Lucia v3 sobre SQLite. Proxy: nginx.
- **[V]** Contenedores Docker Compose: nginx, backend, frontend, prometheus, grafana, genieacs, sasbench y varios `*-init`. **Todos usan `network_mode: host`**.
- **[V]** **No ejecuta Open5GS en contenedores**: gestiona una instalación **nativa** en el host. Monta `/etc/open5gs`, D-Bus, `/run/systemd`, `/var/run/docker.sock` y `/var/log`.
- **[V]** El backend corre con `privileged: true` y `pid: host`, lo que equivale a **root en el host**.
- **[V]** Usa la MongoDB del host (`mongodb://127.0.0.1:27017/open5gs`), la misma que usa Open5GS.

### 1.4 Funcionalidades declaradas (según el README, sin probar)
| Área | Funcionalidad | Madurez |
|---|---|---|
| Configuración | Edición de los YAML de los 17 NF (formulario + Monaco), backup automático, diff y rollback | beta |
| Servicios | start/stop/restart/enable vía systemd | beta |
| Abonados | CRUD en MongoDB (mismo esquema que la WebUI oficial), generador SIM, grupos | beta |
| Monitorización | Prometheus (:9099) + Grafana (:3000) con dashboard; topología en vivo; logs | beta |
| Radio | Baicells vía GenieACS/TR-069 (probado en Nova 430i, firmware BaiBLQ_3.0.12); Sercomm | **beta** |
| IMS | Kamailio P/I/S-CSCF, PyHSS, RTPengine, BIND9, MariaDB; sincroniza IMPI/IMPU | beta / afirmación del autor |
| Otros | SMS over SGs, VoWiFi, CBRS SAS, SNMP, FRR, Kea… | alpha/beta |

### 1.5 Requisitos y dependencias declaradas
- **[V]** Open5GS 2.7+ (contrastado con 2.8.0 en el CHANGELOG 0.77), MongoDB 6.0+, Docker 24+, Compose v2.20+.
- **[V]** Inconsistencia: el propio autor usa `mongo:4.4` porque su CPU no tiene AVX.
- **[V]** Hardware: núcleo 2 vCPU / 4 GB / 20 GB; todos los módulos 4 vCPU / 12 GB / 60 GB.
- **[V]** Imágenes `:latest` sin fijar (Prometheus, Grafana, GenieACS), lo que reduce la reproducibilidad.
- **[V]** Con autoconfiguración, la primera instalación compila desde fuente y tarda **1,5–4 h**.

### 1.6 Seguridad del NMS
- **[V]** La contraseña de admin sale de `FIRST_RUN_PASSWORD` o se genera al azar y se imprime en los logs.
- **[V]** Valores débiles por defecto: `GF_ADMIN_PASSWORD=open5gs`, `SAS_ADMIN_PASSWORD=admin`, JWT de GenieACS `changeme…` y `COOKIE_SECURE=false`.
- **[V]** Puertos expuestos en el host: 8888, 3001, 3000, 9099, 7547, 7557, 7000, 8899/8443.

### 1.7 Alternativa oficial: Open5GS WebUI
- **[V]** Es una app Node.js en el puerto 9999, con credenciales por defecto `admin/1423`. **Solo gestiona abonados.** No edita configuración, no controla servicios y no monitoriza.
  https://open5gs.org/open5gs/docs/guide/01-quickstart/

---

## 2. Open5GS como EPC 4G

- **[V]** Última versión: **v2.8.0** (2026-06-20). https://github.com/open5gs/open5gs/releases/tag/v2.8.0
- **[V]** El PPA `ppa:open5gs/latest` tiene paquete `2.8.0~noble5` para **Ubuntu 24.04**. https://launchpad.net/~open5gs/+archive/ubuntu/latest
- **[V]** Requiere MongoDB. El quickstart instala MongoDB 8.0 (ejemplo en jammy). **[H]** Hay repo `noble` para 8.0 → **[P]** comprobar si la CPU de la VM tiene AVX (MongoDB ≥ 5 lo exige; en Proxmox depende del tipo de CPU de la VM, p. ej. `host` o `x86-64-v3`).
- **[V]** En Open5GS no existe un proceso "PGW": el **PGW-C lo implementa el SMF** y el **PGW-U lo implementa el UPF**.
- **[V]** Configuración en `/etc/open5gs/*.yaml` y logs en `/var/log/open5gs/`.
- **[V]** El UPF crea `ogstun` con `10.45.0.1/16`. `smf.yaml` trae un ejemplo comentado de segunda DNN `ims` con `10.46.0.0/16` y una entrada `p-cscf`.
- **[V]** Métricas Prometheus en `:9090/metrics` para MME, SMF (y AMF). Se activan con el bloque `metrics:` del YAML. https://open5gs.org/open5gs/docs/tutorial/04-metrics-prometheus/
- **[V]** No hay imagen Docker oficial de producción; el directorio `docker/` es para desarrollo. La alternativa comunitaria es `herlesupreeth/docker_open5gs`.

## 3. IMS / VoLTE

- **[V]** La opción documentada oficialmente con Open5GS es **Kamailio IMS** (P/I/S-CSCF) + HSS IMS + RTPengine + DNS (BIND):
  - Nativo: https://open5gs.org/open5gs/docs/tutorial/02-VoLTE-setup/ (Kamailio 5.3 + FHoSS).
  - Dockerizado: https://open5gs.org/open5gs/docs/tutorial/03-VoLTE-dockerized/ (docker_open5gs + PyHSS).
- **[V]** `herlesupreeth/docker_open5gs` está activo (último commit 2026-11-14). Compila Open5GS desde un commit concreto (base `ubuntu:jammy`) e incluye Kamailio IMS, una variante OpenSIPS IMS, PyHSS, RTPengine, BIND y MySQL. https://github.com/herlesupreeth/docker_open5gs
- **[V]** PyHSS implementa S6a, Cx, Sh, Gx y tiene API REST. https://github.com/nickvsnetworking/pyhss
- **[V] Flujo de voz:**
  - El APN ims va sobre el bearer por defecto con **QCI 5**.
  - El P-CSCF envía una AAR por **Rx** al PCRF, el PCRF lanza Gx hacia el SMF, y el SMF crea el **bearer dedicado QCI 1** para la voz.
  - El MME debe anunciar soporte **IMS VoPS**.
- **[V] Identidades:**
  - IMPI = `IMSI@ims.mncXXX.mccYYY.3gppnetwork.org`, con autenticación AKAv1-MD5 y la misma K/OPc que en el HSS EPC.
  - IMPU = `sip:IMSI@dominio` y `tel:MSISDN`.
  - El **MSISDN debe coincidir** en el HSS EPC y en el HSS IMS.
- **[V]** El APN ims debe ser **solo IPv4** (Kamailio no hace VoLTE sobre IPv6). El P-CSCF necesita privilegios para IPsec/xfrm.

### 3.1 Terminales y SIM
- **[V]** Con PLMN de pruebas (001/01, 999/70), Android no tiene *carrier config* y no activa VoLTE por sí solo. Vía documentada: **CoIMS** + applet **ARA-M** en la SIM. https://github.com/herlesupreeth/CoIMS_Wiki
- **[V]** iPhone (X o posterior) activa IMS en cualquier PLMN según la documentación de Open5GS. Samsung está desaconsejado. Teléfonos probados: Mi 9 Pro 5G, OnePlus 5, Nokia 5.3, Pixel 6.
- **[V]** SIM de OpenCells: USIM Milenage, se programan con `program_uicc`, **sin ISIM ni ARA-M documentados**. https://open-cells.com/index.php/uiccsim-programing/
- **[H]** Con SIM de OpenCells, VoLTE en Android puede no ser viable sin ARA-M; iPhone es el candidato más probable. Alternativa: sysmoISIM-SJA5 (trae ARA-M).
- **Por eso no se promete VoLTE** hasta probar el terminal concreto con la SIM concreta.

## 4. Radio Baicells

- **[V]** Hay integraciones comunitarias documentadas de Nova 227 y Nova 233 con Open5GS:
  - https://github.com/open5gs/open5gs/discussions/4502
  - https://docs.seattlecommunitynetwork.org/tutorials/enb-setup/
- **[V]** Puerto de gestión por defecto: `192.168.150.1/24`, por HTTP, con `admin/admin` (puede variar según el firmware).
- **[V] Pasos típicos:**
  1. Actualizar el firmware.
  2. Borrar los *MME&IPSec bindings* y desactivar IPsec.
  3. Poner *Cloud EPC = Disable*.
  4. Configurar PLMN, TAC, Cell ID e IP de la MME.
  5. Comprobar que aparece *MME Status: Connected*.
- **[V]** La sincronización GPS se puede desactivar para pruebas en interior (*Forced Sync* / *GPS Sync Switch*), pero algunas unidades no arrancan sin GPS.
- **[V]** Recomendaciones de la comunidad:
  - MTU 1500 en el enlace S1.
  - **LGW/SIPTO desactivado**.
  - SNMP explícito si se usa.
- **[V]** El NMS de paulmataruso integra Baicells vía TR-069 (GenieACS). Está en beta y solo se ha probado en Nova 430i.
- **[P]** Pendiente: modelo exacto, firmware, banda y si la unidad está ligada a CloudCore/HaaS.

### 4.1 Marco regulatorio (España)
- **[V]** 3,4–3,8 GHz (LTE B42/B43) está asignada **en exclusiva a operadores**. https://digital.gob.es/en/comunicacion/notas-prensa/secretaria-estado-telecomunicaciones-e-infraestructuras-digitales/2022/02/220217_np_banda
- **[V]** La banda 48 (CBRS) es un régimen exclusivo de EE. UU.
- **[V]** Los usos experimentales requieren **autorización individual** de la SETID (máximo 6 meses, solicitud con al menos 10 días hábiles de antelación). https://digital.gob.es/telecomunicaciones-infraestructuras-digitales/areas-interes/espectro-radioelectrico/informacion-general/eventos-corta-duracion-y-usos-experimentales
- **[V]** El CNAF de julio de 2026 destina 3800–3920 MHz a redes locales. **[H]** Ese rango corresponde a NR n77 y no a las bandas LTE de estos eNB.
- **[H] Recomendación:** no radiar sin autorización. Trabajar por cable RF con atenuadores o en caja apantallada, a potencia mínima y con RF desactivada fuera de las pruebas.

---

## 5. Fuentes
- https://github.com/paulmataruso/open5gs-nms (README, CHANGELOG.md, docker-compose.yml, commits)
- https://open5gs.org/open5gs/docs/guide/01-quickstart/
- https://open5gs.org/open5gs/docs/tutorial/02-VoLTE-setup/
- https://open5gs.org/open5gs/docs/tutorial/03-VoLTE-dockerized/
- https://open5gs.org/open5gs/docs/tutorial/04-metrics-prometheus/
- https://github.com/open5gs/open5gs/releases/tag/v2.8.0
- https://launchpad.net/~open5gs/+archive/ubuntu/latest
- https://github.com/herlesupreeth/docker_open5gs
- https://github.com/nickvsnetworking/pyhss
- https://github.com/herlesupreeth/CoIMS_Wiki
- https://open-cells.com/index.php/sim-cards/ · https://open-cells.com/index.php/uiccsim-programing/
- https://github.com/open5gs/open5gs/discussions/4502
- https://docs.seattlecommunitynetwork.org/tutorials/enb-setup/ · https://docs.seattlecommunitynetwork.org/tutorials/epc-setup/
- https://docs.monogoto.io/private-networks/enodeb/baicells-nova-227
- https://blog.apnic.net/2025/04/03/deploying-open-source-ims-and-mobile-core-networks-with-open5gs/
- https://digital.gob.es (notas de prensa sobre la banda de 3,5 GHz y el CNAF de 2026; usos experimentales)

**Pendiente de revisar:** `docs/api-reference.md` e `INSTALL.md` del NMS, y la wiki de Osmocom sobre *carrier privileges* (bloqueada por un sistema anti-bots durante la consulta).
