# Requisitos y matriz de compatibilidad

## 1. Requisitos de la VM de laboratorio

| Recurso | Mínimo (EPC + WebUI) | Recomendado (EPC + NMS completo + IMS + monitorización) | Fuente |
|---|---|---|---|
| SO | Ubuntu 24.04 LTS | Ubuntu 24.04 LTS | PPA de Open5GS, README del NMS |
| vCPU | 2 | 4 (tipo `host` o `x86-64-v3`, **con AVX**) | README del NMS; requisito de MongoDB ≥ 5 |
| RAM | 4 GB | 12 GB (u 8 GB + 4 GB de swap) | README del NMS |
| Disco | 20 GB | 60 GB | README del NMS |
| Red | 1 NIC | 2 NIC o VLAN: gestión/Internet + S1 hacia el eNB | Diseño (`diseno-red.md`) |
| Kernel | Módulo `sctp` cargado, TUN disponible | Además `xfrm`/IPsec para la P-CSCF | Docs de Open5GS / docker_open5gs |
| Internet | Sí (paquetes y builds) | Sí | — |

**[P]** Pendiente de comprobar en la Fase 2: CPU real (flag AVX), RAM, disco, interfaces y versión de kernel.

## 2. Matriz de compatibilidad y dependencias

| Componente | Versión objetivo | Despliegue | Depende de | Compatibilidad verificada | Notas |
|---|---|---|---|---|---|
| Ubuntu | 24.04 LTS | VM Proxmox | — | **[V]** PPA de Open5GS (noble) | — |
| Open5GS | 2.8.0 (PPA `latest`) | Nativo (systemd) | MongoDB | **[V]** paquete `2.8.0~noble5` | Fijar la versión en Ansible |
| MongoDB | 8.0 (`mongodb-org`) | Nativo | CPU con AVX | **[H]** repo noble de 8.0 | Sin AVX: 4.4 (EOL) |
| Open5GS WebUI | Del repositorio oficial | Nativo (Node 20), :9999 | MongoDB | **[V]** quickstart | Plan B del NMS |
| open5gs-nms | Commit fijado (≥ v2.0-beta_0.83) | Docker Compose, red del host | Open5GS 2.7+, MongoDB 6+, Docker 24+, Compose 2.20+ | **[V]** declarado por el autor; contrastado con 2.8.0 | Beta, privilegiado |
| Docker Engine / Compose | ≥ 24 / ≥ 2.20 | Repo oficial de Docker | — | **[V]** requisito del NMS | — |
| Prometheus / Grafana | Versión fijada (no `:latest`) | Docker (incluidos en el NMS) | Bloque `metrics:` de Open5GS | **[V]** MME/SMF exponen `:9090/metrics` | Evitar conflicto en el puerto 9090 |
| Kamailio IMS | 5.8.x / 6.0.x según la fuente | Docker (docker_open5gs o NMS) | MySQL/MariaDB, PyHSS, DNS | **[V]** tutorial 03 de Open5GS | El NMS menciona las dos versiones |
| PyHSS | Upstream (sin releases) | Docker | MySQL | **[V]** usado en docker_open5gs | Fijar commit |
| RTPengine | La del IMS elegido | Docker | Kernel | **[V]** | — |
| BIND9 | La del IMS elegido | Docker | — | **[V]** | Zona `ims.mnc001.mcc001.3gppnetwork.org` |
| eNodeB Baicells | **[P]** modelo y firmware | Equipo físico | S1 hacia la VM | **[V]** Nova 227/233 (comunidad); Nova 430i (NMS) | Firmware actualizado; IPsec/Cloud EPC desactivados |
| SIM OpenCells | **[P]** versión de tarjeta | `program_uicc` | Ki/OPc en el HSS | **[V]** USIM Milenage | Sin ISIM/ARA-M documentados |
| Terminales | **[P]** modelos | — | VoLTE: carrier config o CoIMS | **[V]** iPhone X+, Pixel 6, OnePlus 5, Mi 9 Pro | Samsung desaconsejado |

## 3. Requisitos funcionales del laboratorio

- **RF-01** Registrar (attach) al menos 2 UE en el EPC a través del eNB Baicells.
- **RF-02** Navegar por Internet desde el APN `internet`.
- **RF-03** Dar de alta, modificar y dar de baja abonados desde una interfaz web.
- **RF-04** Visualizar métricas y estado de los servicios.
- **RF-05** *(condicionado a compatibilidad)* Registro IMS y llamada VoLTE entre 2 UE.
- **RF-06** Redesplegar todo desde cero con Ansible de forma idempotente.

## 4. Requisitos no funcionales

- **RNF-01** No guardar secretos ni datos SIM reales en Git (ver `seguridad.md`).
- **RNF-02** Fijar las versiones de todos los componentes.
- **RNF-03** Que cada componente se pueda desplegar por separado (tags o playbooks por fase).
- **RNF-04** Que la documentación sea válida para uso docente.
