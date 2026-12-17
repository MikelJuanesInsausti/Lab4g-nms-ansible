# Changelog

## [Unreleased]

### Añadido — Documentación
- `docs/guia-profesor.md`: despliegue de una VM por alumno, en paralelo desde el equipo del profesor (plantilla en Proxmox, inventario, contraseñas y CSV por alumno en `host_vars/`, tandas, radio compartida). Patrones `--limit` y `host_vars` probados.
- `.gitignore`: `ansible/host_vars/`.

### Añadido — Fase 3 (Ansible), completada 2026-12-17
- `ansible/site.yml` con los roles base, mongodb, open5gs, docker, nms, subscribers, ims y verify. El IMS se instala y configura con la API del NMS; la IP sale del inventario.
- Plantillas con PLMN y dominios derivados de variables (`lab_epc_domain`, `lab_ims_domain`).
- `docs/ansible.md`.
- Validado con `--check --diff` contra la VM de la Fase 2: las plantillas coinciden con la configuración en marcha.
- Instalación desde cero en una VM Ubuntu 24.04 limpia: `failed=0` en unos 8 min; la segunda ejecución da `changed=0`. Servicios, puertos y enlaces Diameter (MME-HSS, SMF-PCRF, PCRF-P-CSCF) verificados.
- `ansible/tools/crear-vault.sh`: crea `vault.yml` cifrado pidiendo solo la contraseña del NMS.
- Llamada VoLTE entre 2 móviles con el eNodeB apuntando al core instalado por Ansible.
- `docs/guia-alumno.md`: guía paso a paso para el alumno (de VM vacía a llamada), ejecutando Ansible en la propia VM.
- `ansible/inventory/hosts.local.example.yml`: inventario para el modo "todo en la misma VM" (`ansible_connection: local`), probado con `changed=0`.

### Corregido — Fase 3
- Rol `nms`: `docker compose up` ya no marca cambios por los contenedores `*-init` (one-shot).
- Rol `subscribers`: ignora comentarios (`#`) y líneas vacías del CSV y descarta filas sin IMSI válido (antes un comentario inicial creaba un abonado vacío).

### Añadido — Fase 2 (IMS/VoLTE), en curso
- IMS instalado con el módulo del NMS (Kamailio 5.8, PyHSS, RTPengine, BIND9). Registro IMS y llamada VoLTE con bearer QCI 1 funcionando.
- `docs/ims.md`: procedimiento y 6 problemas resueltos (UPF duplicado, dependencias de PyHSS, resolución DNS, RTPengine sin reiniciar, realm Rx, reglas PCC).
- Reglas PCC QCI 1/2 en el APN ims de los abonados de prueba.

### Cambiado
- DT-09: identidades Diameter del EPC en formato 3GPP (`*.epc.mnc001.mcc001.3gppnetwork.org`), con TLS de freeDiameter desactivado. Sustituye el parche provisional del realm Rx. Plantillas en `config/freeDiameter/` y `config/hosts/`.

### Corregido
- `config/open5gs/upf.yaml.j2`: comentarios sangrados para que el NMS detecte la sesión ims y no la duplique.

## [fase1] — 2026-12-15 — Core LTE operativo

> Agrupa las fases originales 1, 2, 3 y 5 de PROJECT_SPEC. Ver la renumeración en `docs/plan-fases.md`.

### Añadido — Radio
- eNodeB Baicells conectado (S1 Setup correcto); attach y navegación de 2 UE validados.
- MSISDN asignados a los abonados de prueba.

### Cambiado
- Plan reorganizado en 3 fases: core LTE, IMS y Ansible. Las pruebas pasan a identificarse por área (`PA-SRV`, `PA-EPC`, `PA-RAN`, `PA-IMS`, `PA-ANS`).
- `docs/informe-fase2.md` pasa a llamarse `docs/informe-preparacion-servidor.md`.
- DT-03 aceptada: el IMS se instalará con el módulo del NMS.

### Añadido — Core EPC + NMS
- MongoDB 8.0.40, Open5GS 2.8.0 (solo EPC; NF de 5GC y SBI del SMF desactivados) y NMS paulmataruso (commit 2d4dbeb) desplegados en la VM.
- Servicio `lab4g-ogstun` para las interfaces TUN de los APN internet e ims.
- ufw activado con reglas limitadas a la LAN, NAT del APN internet y regla SCTP para S1-MME.
- 2 abonados de prueba (internet + ims).
- `docs/instalacion.md` y plantillas en `config/`. Resultados de las pruebas en `docs/plan-fases.md`.

### Añadido — Preparación del servidor (solo lectura)
- Informe de preparación de la VM (`docs/informe-preparacion-servidor.md`): 1 vCPU (insuficiente), AVX presente, IP por DHCP, sudo con contraseña.

### Añadido — Investigación y diseño
- Investigación del NMS `paulmataruso/open5gs-nms`, Open5GS 2.8.0, IMS (Kamailio/PyHSS), Baicells y marco regulatorio español (`docs/investigacion.md`).
- Arquitectura propuesta con diagrama Mermaid (`docs/arquitectura.md`).
- Decisiones técnicas DT-01 a DT-08 (`docs/decisiones-tecnicas.md`).
- Requisitos y matriz de compatibilidad (`docs/requisitos.md`).
- Diseño de red, seguridad, plan de fases con pruebas de aceptación y lista de pendientes.
- Esqueleto de Ansible (`ansible.cfg`, inventario y variables de ejemplo), `.gitignore` y `.env.example`.
