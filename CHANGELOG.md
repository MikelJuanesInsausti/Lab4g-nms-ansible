# Changelog

## [Unreleased]

### Añadido — Fase 3 (EPC + NMS), 2026-12-15
- MongoDB 8.0.40, Open5GS 2.8.0 (solo EPC; NF de 5GC y SBI del SMF desactivados) y NMS paulmataruso (commit 2d4dbeb) desplegados en la VM.
- Servicio `lab4g-ogstun` para las interfaces TUN de los APN internet e ims.
- ufw activado con reglas limitadas a la LAN, NAT del APN internet y regla SCTP para S1-MME.
- 2 abonados de prueba (internet + ims).
- `docs/instalacion.md` y plantillas en `config/`. Resultados de las pruebas en `docs/plan-fases.md`.

### Añadido — Fase 2 (preparación, solo lectura), 2026-12-15
- Informe de preparación de la VM (`docs/informe-fase2.md`): 1 vCPU (insuficiente), AVX presente, IP por DHCP, sudo con contraseña.

### Añadido — Fase 1 (investigación y diseño), 2026-12-15
- Investigación del NMS `paulmataruso/open5gs-nms`, Open5GS 2.8.0, IMS (Kamailio/PyHSS), Baicells y marco regulatorio español (`docs/investigacion.md`).
- Arquitectura propuesta con diagrama Mermaid (`docs/arquitectura.md`).
- Decisiones técnicas DT-01 a DT-08 (`docs/decisiones-tecnicas.md`).
- Requisitos y matriz de compatibilidad (`docs/requisitos.md`).
- Diseño de red, seguridad, plan de fases con pruebas de aceptación y lista de pendientes.
- Esqueleto de Ansible (`ansible.cfg`, inventario y variables de ejemplo), `.gitignore` y `.env.example`.
