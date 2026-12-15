# Arquitectura propuesta (Fase 1 — borrador para aprobación)

> Basada en `docs/investigacion.md`. Las decisiones y sus alternativas se justifican en `docs/decisiones-tecnicas.md`.

## 1. Visión general

Una única VM Ubuntu 24.04 (Proxmox) aloja tres bloques:

1. **EPC 4G Open5GS v2.8.x**, instalado de forma **nativa** desde el PPA oficial y gestionado por systemd.
2. **NMS (open5gs-nms)** en Docker Compose. Administra la instalación nativa de Open5GS. **[P]** Su uso está pendiente de confirmación del usuario.
3. **IMS** (Kamailio P/I/S-CSCF, PyHSS, RTPengine, BIND9, MariaDB) instalado **en el host por el módulo IMS del NMS**. Se desplegará en la Fase 2.

El eNodeB Baicells se conecta por una red S1 dedicada (VLAN o puerto físico). Los UE salen a Internet con NAT en la VM.

```mermaid
flowchart LR
  subgraph RAN["RAN (laboratorio apantallado)"]
    UE1["UE 1<br/>SIM OpenCells"]
    UE2["UE 2<br/>SIM OpenCells"]
    ENB["eNodeB Baicells<br/>(modelo pendiente)"]
    UE1 -. LTE-Uu .- ENB
    UE2 -. LTE-Uu .- ENB
  end

  subgraph VM["VM Ubuntu 24.04 (Proxmox)"]
    subgraph EPC["Open5GS EPC (nativo, systemd)"]
      MME["MME"]
      HSS["HSS"]
      PCRF["PCRF"]
      SGWC["SGW-C"]
      SGWU["SGW-U"]
      SMF["SMF (PGW-C)"]
      UPF["UPF (PGW-U)<br/>ogstun / ogstun2"]
      DB[("MongoDB")]
    end
    subgraph IMS["IMS (host, instalado por el NMS; Fase 2)"]
      PCSCF["P-CSCF"]
      ICSCF["I-CSCF"]
      SCSCF["S-CSCF"]
      IHSS["HSS IMS<br/>(PyHSS)"]
      RTP["RTPengine"]
      DNS["DNS (BIND)"]
    end
    subgraph OAM["Gestión y monitorización (Docker)"]
      NMS["open5gs-nms<br/>(pendiente confirmar)"]
      PROM["Prometheus"]
      GRAF["Grafana"]
    end
  end

  INET(("Internet"))

  ENB -- "S1-MME<br/>SCTP 36412" --> MME
  ENB -- "S1-U<br/>GTP-U 2152" --> SGWU
  MME -- S6a --> HSS
  MME -- S11 --> SGWC
  SGWC -- "S5-C" --> SMF
  SGWC -- Sxa --> SGWU
  SMF -- Sxb --> UPF
  SGWU -- "S5-U" --> UPF
  SMF -- Gx --> PCRF
  HSS --- DB
  PCRF --- DB
  UPF -- "APN internet<br/>NAT" --> INET
  UPF -- "APN ims" --> PCSCF
  PCSCF -- Rx --> PCRF
  PCSCF --> ICSCF --> SCSCF
  ICSCF -- Cx --> IHSS
  SCSCF -- Cx --> IHSS
  PCSCF --- RTP
  NMS -. "YAML / systemd / MongoDB" .-> EPC
  PROM -. "scrape :9090/metrics" .-> MME
  PROM -. scrape .-> SMF
  GRAF --- PROM
```

## 2. Componentes EPC (LTE)

| Componente | Proceso Open5GS | Función | Interfaces |
|---|---|---|---|
| MME | `open5gs-mmed` | Señalización NAS/S1AP, movilidad, autenticación del UE | S1-MME (SCTP 36412), S6a, S11 |
| HSS | `open5gs-hssd` | Perfil del abonado y vectores de autenticación (K/OPc en MongoDB) | S6a (Diameter 3868) |
| PCRF | `open5gs-pcrfd` | Políticas y QoS, bearers dedicados VoLTE | Gx, Rx (Diameter) |
| SGW-C | `open5gs-sgwcd` | Plano de control del Serving GW | S11, S5-C, Sxa (PFCP 8805) |
| SGW-U | `open5gs-sgwud` | Plano de usuario del Serving GW | S1-U (GTP-U 2152), S5-U |
| PGW-C | `open5gs-smfd` | Plano de control del PDN GW: asignación de IP por APN, P-CSCF | S5-C (GTP-C 2123), Gx, Sxb |
| PGW-U | `open5gs-upfd` | Plano de usuario del PDN GW, interfaces TUN y salida a Internet | S5-U, Sxb, SGi |
| BD | MongoDB | Abonados y políticas | — |

**Fuera del diseño LTE:** AMF, AUSF, UDM, UDR, PCF, NRF, SCP, NSSF y BSF (5GC). Si se instalan por defecto desde el PPA, se **deshabilitan** (ver la sección 5).

> Nota: SMF y UPF son procesos "de nombre 5G", pero en Open5GS son precisamente los que implementan el PGW del EPC. Por eso forman parte del diseño LTE.

## 3. APN

| APN | Subred UE | Interfaz | QCI por defecto | Uso |
|---|---|---|---|---|
| `internet` | 10.45.0.0/16 | `ogstun` | 9 | Datos, con NAT hacia Internet |
| `ims` | 10.46.0.0/16 | `ogstun2` | 5 (bearer de voz dedicado: QCI 1) | Señalización SIP hacia la P-CSCF. Solo IPv4 |

Las subredes son los valores de ejemplo de Open5GS. El detalle está en `docs/diseno-red.md`.

## 4. Separación de funciones de gestión

| Función | Qué cubre | Herramienta prevista | Qué **no** cubre |
|---|---|---|---|
| Configuración | YAML de los NF, APN, PLMN | Ansible (fuente de verdad) y el NMS como apoyo visual | La radio, salvo vía TR-069 (beta) |
| Gestión | Altas y bajas de abonados, arranque y parada de servicios | NMS o WebUI oficial; `open5gs-dbctl` y Ansible para lotes | El IMS: los abonados IMS van aparte (PyHSS) salvo que el NMS lo sincronice |
| Monitorización | Métricas de MME/SMF, estado de servicios, logs | Prometheus + Grafana | La radio: se usa la GUI local del Baicells |

**Principio:** Ansible es la fuente de verdad de la configuración. Si el NMS edita YAML directamente, se producirá deriva respecto a Ansible. Se decide en la Fase 3 si el NMS se usa en modo lectura/operación o también para configurar (decisión DT-07).

## 5. Evolución 5G (fuera de alcance)

Open5GS incluye los NF de 5GC (AMF, SMF, UPF, AUSF, UDM, UDR, PCF, NRF, SCP…) y el NMS también los gestiona. Una evolución futura a 5G NSA/SA reutilizaría SMF, UPF y MongoDB. **No se habilita en este laboratorio.**
