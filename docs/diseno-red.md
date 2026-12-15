# Diseño de red (propuesta)

> Todas las IP son **propuestas** o de documentación (RFC 5737). Las reales se fijarán cuando el usuario facilite la red de la VM y del eNB.

## 1. Segmentos

> **Decisión del usuario (2026-12-15):** toda la red del laboratorio es **`192.168.168.0/24`** (red plana). La VM tiene una IP en ese rango, y el eNB se conectará a la misma LAN. S1-MME y S1-U escucharán en la IP de la VM. La tabla siguiente queda como referencia para una posible segmentación futura.


| Segmento | Propósito | Ejemplo | Notas |
|---|---|---|---|
| Gestión / LAN | SSH, NMS, Grafana y salida a Internet | Red local actual (**[P]**) | Sin exposición a Internet |
| S1 (eNB ↔ EPC) | S1-MME y S1-U | `192.168.150.0/24` o VLAN dedicada | **Sin NAT** entre el eNB y el EPC. MTU 1500 |
| Gestión del eNB | GUI web del Baicells | `192.168.150.1` (por defecto) | Se puede fusionar con S1 o separar |
| UE – APN internet | IPs de los UE | `10.45.0.0/16` (gw `10.45.0.1`, `ogstun`) | NAT (MASQUERADE) hacia la LAN |
| UE – APN ims | IPs IMS de los UE | `10.46.0.0/16` (gw `10.46.0.1`, `ogstun2`) | Solo IPv4. Enrutado hacia la P-CSCF, **sin NAT a Internet** |
| Red Docker IMS | Contenedores IMS | p. ej. `172.22.0.0/24` | Igual que la de docker_open5gs; revisar solapamientos |

**Opción recomendada en Proxmox:** dos vNIC en la VM.
- `vmbr0`: gestión e Internet.
- `vmbrS1`: puente a un puerto físico o VLAN donde se conecta el eNB.

**[P]** La configuración de Proxmox la hará el usuario; no se toca el hipervisor.

## 2. Puertos y protocolos

| Interfaz | Protocolo/puerto | Origen → destino | Exposición |
|---|---|---|---|
| S1-MME | SCTP 36412 | eNB → MME | Solo red S1 |
| S1-U | UDP 2152 (GTP-U) | eNB ↔ SGW-U | Solo red S1 |
| S11 / S5 / Sx / S6a / Gx | GTP-C 2123, PFCP 8805, Diameter 3868 | Internos (loopback 127.0.0.x) | Solo local |
| Rx | Diameter (PCRF ↔ P-CSCF) | Contenedor IMS → PCRF | Local o red Docker |
| SIP | UDP/TCP 5060 (+ IPsec) | UE (10.46/16) → P-CSCF | APN ims |
| RTP | Rango UDP de RTPengine | UE ↔ RTPengine | APN ims |
| DNS IMS | UDP/TCP 53 | UE/CSCF → BIND | Interno |
| Open5GS WebUI | TCP 9999 | Admin → VM | Solo gestión |
| NMS | TCP 8888 (frontend) y 3001 (API) | Admin → VM | Solo gestión |
| Grafana / Prometheus | TCP 3000 / 9099 | Admin → VM | Solo gestión |
| Métricas Open5GS | TCP 9090 | Prometheus → MME/SMF | Solo local |
| GenieACS (TR-069) | TCP 7547 (CWMP) y 7557 (NBI) | eNB → VM | Solo red S1/gestión del eNB |
| SSH | TCP 22 | Portátil → VM | Solo LAN, con clave |

## 3. Reglas de firewall propuestas (se aplicarán en la Fase 2/3, con autorización)

- Política por defecto: denegar la entrada.
- Permitir SSH, WebUI, NMS y Grafana **solo desde la subred de gestión**.
- Permitir SCTP 36412, UDP 2152 y TCP 7547 **solo desde la IP del eNB**.
- Reenvío: `10.45.0.0/16` → LAN con MASQUERADE. `10.46.0.0/16` → solo hacia los servicios IMS.
- Hay que activar `net.ipv4.ip_forward=1`.

**Nota:** la documentación de Open5GS sugiere desactivar `ufw`. Aquí se propone en su lugar escribir reglas explícitas con nftables o iptables desde Ansible.

## 4. Parámetros radio y core (valores de prueba)

| Parámetro | Valor | Dónde |
|---|---|---|
| PLMN | 001/01 (confirmado: IMSI de las SIM empiezan por 00101) | mme.yaml, eNB, SIM |
| TAC | 1 | mme.yaml, eNB |
| Cell ID / PCI | **[P]** | eNB |
| Dominio IMS | `ims.mnc001.mcc001.3gppnetwork.org` | IMS, DNS, SMF (P-CSCF) |
| MTU para el UE | ≈1400 (cabecera GTP) | SMF / APN |
