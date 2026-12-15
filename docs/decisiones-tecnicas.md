# Decisiones técnicas (ADR resumidas)

Estado posible de cada decisión: **Propuesta** (pendiente de aprobación), **Aceptada** o **Rechazada**.

---

## DT-01 — Open5GS nativo desde el PPA oficial (no en contenedores)
**Estado:** Propuesta

**Contexto:**
- **[V]** Open5GS no publica imágenes Docker de producción. El PPA oficial tiene la versión 2.8.0 para Ubuntu 24.04 (noble).
- **[V]** El NMS candidato **gestiona una instalación nativa**: edita `/etc/open5gs` y controla los servicios con systemd. No funcionaría con un Open5GS en contenedores.

**Comparativa:**

| Criterio | Nativo (PPA) | Contenedores (docker_open5gs) |
|---|---|---|
| Soporte oficial | Sí (PPA y quickstart) | Comunitario |
| Versión | Release 2.8.0 empaquetada | Compilada desde un commit concreto (base jammy) |
| SCTP / GTP / TUN | Directo | Requiere `NET_ADMIN`, `/dev/net/tun` y red del host o macvlan. El NAT de SCTP es frágil |
| Compatible con el NMS | **Sí** | No |
| Depuración docente | Sencilla (systemd, `/var/log/open5gs`) | Más capas |
| Reproducibilidad | Ansible + versión fijada | Alta (imágenes) |

**Decisión propuesta:** instalación nativa, con la versión de paquete fijada en las variables de Ansible.

---

## DT-02 — NMS
**Estado:** **Aceptada** (2026-12-15): el usuario confirma `paulmataruso/open5gs-nms`

**Hechos:**
- `paulmataruso/open5gs-nms` es un proyecto de terceros, no oficial.
- Está en beta (v2.0-beta_0.83), es *AI-assisted* y tiene un solo mantenedor.
- Es muy funcional y activo, pero su backend es **privilegiado** (`privileged`, `pid: host`, docker.sock, D-Bus): equivale a root en la VM.

**Opciones:**
1. **open5gs-nms**, versión fijada a un commit, puertos accesibles solo desde la red de gestión y contraseñas cambiadas.
2. **WebUI oficial** (solo abonados) + Grafana. Menos funcionalidad, menos riesgo.
3. Las dos: WebUI oficial como respaldo y NMS como herramienta docente.

**Propuesta:** opción 1, **fijada a un commit concreto** y con la WebUI oficial como plan B. El usuario debe confirmar que este repositorio es el NMS que quiere usar.

---

## DT-03 — IMS con Kamailio en contenedores
**Estado:** **Aceptada la opción A** (2026-12-15): módulo IMS del NMS, para gestionar los abonados EPC e IMS desde una sola interfaz

**Opciones:**
- **A.** Módulo IMS del propio NMS (beta; la afirmación de que funciona es del autor).
- **B.** Solo los servicios IMS de `docker_open5gs` (Kamailio P/I/S-CSCF, PyHSS, RTPengine, BIND, MySQL), conectados al EPC nativo. Es la ruta documentada por Open5GS (tutorial 03).
- **C.** Kamailio nativo (tutorial 02). Está basado en Kamailio 5.3 y FHoSS, que son antiguos.

**Decisión:** opción A. El usuario prefiere gestionarlo todo desde el NMS. El módulo instala en el **host** (no en Docker) Kamailio 6.0.x (lo compila), PyHSS (desde GitHub), RTPengine, BIND9, MariaDB y Redis, y sincroniza los abonados de Open5GS con PyHSS.

**Riesgos:** está en beta; necesita ~60 GB de disco y compilar; la instalación se lanza desde la interfaz o la API del NMS, lo que complica reproducirla con Ansible (en la Fase 3 se automatizará llamando a la API del NMS). La opción B (docker_open5gs) queda como plan B.

---

## DT-04 — MongoDB nativa 8.0
**Estado:** Propuesta. La CPU de la VM está en modo `host` (el usuario confirma que MongoDB funciona); AVX/AVX2 verificados en la preparación del servidor

- Open5GS y el NMS esperan MongoDB en `127.0.0.1:27017`.
- **Riesgo:** MongoDB 5 o superior exige **AVX**. En Proxmox, la CPU de la VM debe exponer AVX (tipo `host` o `x86-64-v3`). Se comprobará en la Fase 2. Si no hay AVX, la alternativa es MongoDB 4.4, que está fuera de soporte.

---

## DT-05 — Ansible como fuente de verdad, con roles por componente
**Estado:** Propuesta

**Roles previstos:** `common`, `docker`, `mongodb`, `open5gs`, `open5gs_webui`, `nms`, `ims`, `monitoring` y `validation`.

**Playbooks:**
- `site.yml` importa los playbooks de cada fase (`00-preflight.yml`, `10-base.yml`, `20-epc.yml`, `30-nms.yml`, `40-ims.yml`, `50-monitoring.yml` y `90-validate.yml`).
- Los secretos se gestionan con Ansible Vault.
- Los roles **se escribirán en la Fase 3**, a partir del despliegue manual ya validado (lo pide la especificación). Hasta entonces solo se versiona el esqueleto (`ansible.cfg`, inventario y variables de ejemplo).

---

## DT-06 — Docker Compose solo para el NMS, el IMS y la monitorización
**Estado:** Propuesta

Se usan contenedores donde el upstream ya los usa (NMS, IMS de docker_open5gs, Prometheus y Grafana). Las imágenes se fijan por versión o digest, nunca `:latest`.

---

## DT-07 — Rol del NMS frente a Ansible
**Estado:** Abierta

**Riesgo de deriva de configuración:** si el NMS edita YAML que Ansible también gestiona, cada uno puede sobrescribir los cambios del otro.

**Opciones:**
- a) Ansible gestiona la configuración base y el NMS se usa para operar (abonados, estado, logs).
- b) El NMS configura y Ansible solo instala.

Se recomienda la opción **a**.

---

## DT-08 — Sin transmisión radioeléctrica no autorizada
**Estado:** Propuesta (obligatoria)

Las bandas LTE B42/B43 están asignadas a operadores en España, y la B48 solo es válida en EE. UU. Las pruebas se harán por cable RF con atenuadores o en caja apantallada, salvo que exista autorización experimental de la SETID.

## DT-09 — Identidades Diameter del EPC en formato 3GPP

- **Estado:** aceptada (2026-12-15).
- **Contexto:** el módulo IMS del NMS configura la P-CSCF para enviar Rx (AAR) al realm `epc.mnc<MNC>.mcc<MCC>.3gppnetwork.org`. Open5GS trae por defecto `*.localdomain`, así que el PCRF descartaba las AAR (`Message for another realm/host`) y la llamada se caía.
- **Opciones:**
  - (a) Parchear `PCRF_REALM` en la P-CSCF tras cada Configure: frágil, se pierde al reconfigurar.
  - (b) Asistente de migración DNS del NMS: también reescribe la configuración 5GC, que está desactivada a propósito, y quita los `ConnectTo`, así que pasa a depender del DNS.
  - (c) **Cambiar solo las identidades del EPC (mme, hss, pcrf, smf) a `*.epc.mnc001.mcc001.3gppnetwork.org`**, manteniendo los `ConnectTo` y añadiendo los nombres a `/etc/hosts`.
- **Decisión:** (c).
- **Consecuencias:**
  - Se desactiva el TLS de freeDiameter, porque los certificados son para `*.localdomain`. Es aceptable en un laboratorio con enlaces de loopback.
  - Si cambia el PLMN, hay que regenerar las identidades (las plantillas lo derivarán de las variables).
  - Ansible debe aplicarlo **antes** de configurar el IMS.

