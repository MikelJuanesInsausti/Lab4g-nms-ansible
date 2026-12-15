# Instalación manual validada (Fase 1)

Registro de los pasos ejecutados en la VM de laboratorio el **2026-12-15**. Es la base de los roles de Ansible de la Fase 3. Todos los comandos se ejecutan como `agente` con `sudo`.

> Variables usadas: `IP_VM` = IP de la VM en `192.168.168.0/24` (en el inventario local); `LAN=192.168.168.0/24`.

## 0. Copia de seguridad previa
- `~/backup-fase3-<fecha>/`: `dpkg -l`, `/etc/ufw`, `/etc/netplan`, `iptables-save`, `nft list ruleset` y sysctl.
- Antes de modificarlos, también se copiaron `/etc/open5gs` y `/etc/freeDiameter` originales.

## 1. MongoDB 8.0
```bash
curl -fsSL https://www.mongodb.org/static/pgp/server-8.0.asc | sudo gpg --dearmor -o /usr/share/keyrings/mongodb-server-8.0.gpg
echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg ] https://repo.mongodb.org/apt/ubuntu noble/mongodb-org/8.0 multiverse" | sudo tee /etc/apt/sources.list.d/mongodb-org-8.0.list
sudo apt-get update && sudo apt-get install -y mongodb-org
sudo systemctl enable --now mongod
```
Resultado: **MongoDB 8.0.40** escuchando solo en `127.0.0.1:27017`.

## 2. Open5GS 2.8.0
```bash
sudo add-apt-repository -y ppa:open5gs/latest
sudo apt-get update && sudo apt-get install -y open5gs   # 2.8.0~noble5
```

### 2.1 Solo EPC: desactivar los NF de 5GC
```bash
for nf in amfd ausfd bsfd nrfd nssfd pcfd scpd seppd udmd udrd; do sudo systemctl disable --now open5gs-$nf; done
```
Quedan activos: `mmed`, `hssd`, `pcrfd`, `sgwcd`, `sgwud`, `smfd` (PGW-C) y `upfd` (PGW-U).

### 2.2 Cambios de configuración (`/etc/open5gs`)
| Fichero | Cambio |
|---|---|
| `mme.yaml` | `s1ap.server.address: IP_VM`; PLMN `mcc: 001 / mnc: 01` en `gummei` y `tai`; `network_name: Lab4G` |
| `sgwu.yaml` | `gtpu.server.address: IP_VM` (S1-U) |
| `smf.yaml` | `session`: `10.45.0.0/16` + `2001:db8:cafe::/48` con `dnn: internet`, y `10.46.0.0/16` con `dnn: ims`. Bloque `sbi:` **comentado**: sin NRF/SCP, el SMF reintentaba el registro 5G cada pocos segundos |
| `upf.yaml` | `session` con `dnn` y `dev`: internet → `ogstun`, ims → `ogstun2` |

### 2.3 Interfaces TUN persistentes
El UPF corre como el usuario `open5gs` y **no puede crear interfaces TUN**: daba el error `tun_open(dev:ogstun2) failed`. El paquete trae ficheros de `systemd-networkd` para `ogstun`, pero en esta VM la red la gestiona NetworkManager y `networkd` está inactivo. Solución: un servicio oneshot propio, `lab4g-ogstun.service` (`/usr/local/sbin/lab4g-ogstun.sh`), que se ejecuta antes de `open5gs-upfd` y crea:
- `ogstun` con 10.45.0.1/16 y 2001:db8:cafe::1/48, MTU 1400.
- `ogstun2` con 10.46.0.1/16, MTU 1400.

## 3. Red y firewall
- `/etc/sysctl.d/90-lab4g.conf`: `net.ipv4.ip_forward=1`.
- NAT en `/etc/ufw/before.rules` (tabla `*nat`): `-A POSTROUTING -s 10.45.0.0/16 ! -o ogstun -j MASQUERADE`.
- SCTP en `/etc/ufw/before.rules`, porque la línea de comandos de ufw no admite `proto sctp`: `-A ufw-before-input -p sctp -s 192.168.168.0/24 --dport 36412 -j ACCEPT`.
- ufw (estaba **inactivo** antes de la instalación):
  - Por defecto: deny incoming, allow outgoing, deny routed.
  - Entrada desde la LAN: 22/tcp, 2152/udp, 8888/tcp, 3000/tcp, 9999/tcp y 7547/tcp.
  - Entrada por `ogstun` y `ogstun2`.
  - Reenvío `ogstun` ↔ `ens18`.

## 4. Docker y NMS
```bash
# Docker CE desde download.docker.com (noble): Docker 29.10, Compose v5.8
sudo git clone https://github.com/paulmataruso/open5gs-nms.git /opt/open5gs-nms   # commit 2d4dbeb (2026-11-30)
cd /opt/open5gs-nms && cp .env.example .env && chmod 600 .env
```

Cambios en `.env`:
- `NMS_HOST` = IP de la VM.
- **Contraseñas y secretos aleatorios** (`openssl rand`) para `GF_ADMIN_PASSWORD`, `SAS_ADMIN_PASSWORD`, `GENIEACS_UI_JWT_SECRET` y `RADIO_CREDENTIALS_KEY`.
- `ENABLE_SMS_MODULE=false` y `ENABLE_VOWIFI_MODULE=false`.
- `FIRST_RUN_PASSWORD` vacío: la contraseña de `admin` se genera al azar y se lee en los logs (ver más abajo).

```bash
sudo mkdir -p /etc/open5gs/backups/{config,mongodb}
sudo docker compose build backend frontend nginx
sudo docker compose up -d nginx backend frontend prometheus grafana genieacs
```
**No se levanta `sasbench`**: es el SAS de CBRS, que solo tiene validez en EE. UU.

Contraseña inicial del NMS (usuario `admin`):
```bash
sudo docker logs open5gs-nms-backend 2>&1 | grep -A4 "FIRST RUN"
```

## 5. Abonados de prueba
Se insertan en MongoDB (`open5gs.subscribers`) con el mismo esquema que la WebUI, con `updateOne(..., {upsert:true})` para que sea idempotente:
- 2 IMSI de prueba, PLMN 001/01, K/OPc de prueba y AMF `8000`. Los datos están en `sims/subscribers.csv`, que **no se versiona**.
- Sesiones: `internet` (IPv4v6, QCI 9, ARP 8) e `ims` (IPv4, QCI 5, ARP 1).
- MSISDN asignados (en `sims/`, no versionado). Necesarios para el IMS (Fase 2).

## 6. Parámetros para configurar el eNodeB (los aplica el usuario)
| Parámetro | Valor |
|---|---|
| IP de la MME (S1-MME) | IP de la VM, SCTP 36412 |
| S1-U | La misma IP, UDP 2152 |
| PLMN | MCC 001 / MNC 01 |
| TAC | 1 |
| Recomendado en Baicells | Cloud EPC desactivado, IPsec desactivado, LGW/SIPTO desactivado |
