# IMS / VoLTE con el módulo del NMS (Fase 2)

Registro del despliegue del **2026-12-15**. Resultado: **registro IMS y llamada VoLTE entre los 2 móviles de prueba funcionando**, con bearer de voz dedicado (QCI 1).

## 1. Componentes instalados por el NMS (en el host, no en Docker)

| Componente | Detalle |
|---|---|
| Kamailio 5.8 | `kamailio-pcscf` (IP de la VM:5060), `kamailio-icscf` (127.0.1.1:4060), `kamailio-scscf` (127.0.1.2:6060), `kamailio-smsc` |
| PyHSS | HSS IMS (Cx/Sh) en 127.0.1.3:3868, API REST en 127.0.0.1:8080, servicios `pyhss-*` |
| RTPengine 11.5 | Medios; control ng en IP de la VM:2223; puertos RTP 20000-40000 |
| BIND9 | Zona `ims.mnc001.mcc001.3gppnetwork.org` (NAPTR/SRV → I-CSCF) |
| MariaDB, Redis | Bases de datos de Kamailio y PyHSS |

Cambios que el NMS hace en el core:
- `smf.yaml`: añade `p-cscf: [IP de la VM]` y el DNS de la sesión `ims`.
- `freeDiameter/pcrf.conf`: añade un `ConnectPeer` hacia la P-CSCF (Rx, puerto 3871).
- Crea `ogstun2` si no existe.

## 2. Procedimiento en la interfaz del NMS (lo hace el usuario)

1. **IMS / VoLTE → Overview → Install IMS Software.**
2. **Configure IMS:**
   - P-CSCF Bind IP, RTPengine Bind IP y DNS Zone Server IP = **IP de la VM**.
   - I-CSCF y S-CSCF: valores por defecto.
   - PLMN: se lee de `mme.yaml`.
3. **DNS (BIND9):**
   - "Upstream DNS (internet forwarding)" = `8.8.8.8, 8.8.4.4` → guardar.
   - Después, botón del aviso "System resolver bypasses BIND".
4. **IMS / VoLTE → Subscriber Sync** (copia los abonados con MSISDN de Open5GS a PyHSS).
5. **Alta de abonados (lo que harán los alumnos):** **Subscribers → + Add Subscriber**.
   - Rellenar IMSI, K, OPc y **MSISDN**. El MSISDN es obligatorio para el IMS, porque es el número de teléfono.
   - El formulario ya trae el APN `internet`. Pulsar **solo "+ IMS APN"**: crea el APN `ims` (QCI 5) con las reglas PCC **QCI 1** (voz) y **QCI 2** (vídeo). Si se pulsa también "+ Internet APN", el APN `internet` queda duplicado.
   - Guardar. El abonado aparece en PyHSS (IMS) sin más pasos; si no aparece, usar **IMS / VoLTE → Subscriber Sync**.

Las mismas acciones existen en la API del NMS (`/api/ims/install`, `/api/ims/configure`, `/api/ims/sync-subscribers` y las rutas de `/api/bind`). Son las que usará Ansible en la Fase 3.

## 3. Problemas encontrados y solución

| # | Síntoma | Causa | Solución aplicada | Para Ansible |
|---|---|---|---|---|
| 1 | **UPF caído** tras el Configure (`Overlapping subnets ... 10.46.0.1/16 and 10.46.0.1/24`); los UE se quedan sin datos | Fallo del NMS: su analizador corta el bloque `upf:` en el primer comentario en la columna 0 (el `upf.yaml` del paquete tiene `#      smf:`), no ve la sesión `ims` existente y añade otra `/24` | Quitar la entrada duplicada y sangrar los comentarios de columna 0 dentro de `upf:` | La plantilla `config/open5gs/upf.yaml.j2` ya lleva los comentarios sangrados |
| 2 | Servicios `pyhss-*` en bucle (`No module named 'redis'`, `flask`…) | El `pip install` del instalador falla al compilar `mysqlclient` (faltan cabeceras de MariaDB) y `pysctp` (falta `netinet/sctp.h`), y entonces no instala nada | `apt install libmariadb-dev libmariadb-dev-compat pkg-config build-essential python3-dev libsctp-dev` y repetir `pip3 install --break-system-packages --ignore-installed -r /opt/pyhss/requirements.txt` | Instalar esos paquetes **antes** de `/api/ims/install` |
| 3 | REGISTER: `478 Unresolvable destination` (`could not resolve "ims.mnc001..."`) | La VM resolvía con systemd-resolved → 8.8.8.8, que no conoce la zona IMS | Reenviadores en BIND + "fix resolver" del NMS (`/etc/resolv.conf` → `nameserver 127.0.0.1`) | Llamar a las rutas de BIND del NMS (reenviadores + fix-resolver) |
| 4 | INVITE: `can't send command "ping" to RTPEngine <udp:IP:2223>` | Configure escribe `listen-ng = IP:2223`, pero no reinicia RTPengine, que sigue escuchando en 127.0.0.1 | `systemctl restart rtpengine-daemon` | Reiniciar RTPengine después del Configure |
| 5 | `IMS: AAR failed`; el PCRF registra `ROUTING ERROR 'Message for another realm/host'` | El NMS da por hecho que el core usa identidades Diameter 3GPP (`epc.mnc001.mcc001.3gppnetwork.org`); nuestro core usa las de fábrica (`localdomain`) | **Definitivo:** core alineado con 3GPP (ver §4). Después, "Apply Changes & Restart IMS" genera por sí solo la P-CSCF apuntando a `pcrf.epc...` | Plantillas `config/freeDiameter/*.conf.j2` + `config/hosts/hosts.lab4g-diameter` **antes** del Configure del IMS (DT-09) |
| 6 | El PCRF registra `No PCC Rule in DB [QoS Index:1]` | Los abonados creados a mano no tenían reglas PCC en el APN ims | Añadir las reglas QCI 1 (ARP 2, 128 kbps) y QCI 2 (ARP 4) a la sesión `ims` | Dar de alta los abonados con la plantilla IMS del NMS, o incluir las reglas en el alta desde Ansible |

## 4. Alineación Diameter del core con 3GPP (DT-09)

Cambios en `/etc/freeDiameter/{mme,hss,pcrf,smf}.conf`, equivalentes a la fase B del asistente de migración DNS del NMS, pero solo para el EPC:

- `Identity = "<nf>.epc.mnc001.mcc001.3gppnetwork.org"` y `Realm = "epc.mnc001.mcc001.3gppnetwork.org"`.
- `ConnectPeer` renombrados con los nuevos nombres. **Se mantienen los `ConnectTo` a las IPs de loopback**, así que no se depende del DNS.
- **TLS de freeDiameter desactivado:**
  - `TLS_Cred` y `TLS_CA` comentados, y `SecPort = 0;`.
  - Motivo: los certificados del paquete están emitidos para `*.localdomain` y freeDiameter no arranca si no coinciden con `Identity`.
  - Todos los peers ya usaban `No_TLS` y los enlaces son de loopback, salvo Rx hacia la IP de la propia VM.
- `/etc/hosts`: nombres `*.epc...` apuntando a las IPs de loopback, para que la P-CSCF resuelva `pcrf.epc...`.
- Reinicio en orden: hssd → pcrfd → smfd → mmed. El eNB se vuelve a conectar solo (unos 30 s).

Comprobado:
- Todos los peers aparecen como `CONNECTED TO '*.epc...'`.
- Un nuevo "Apply Changes & Restart IMS" genera `pcscf.xml` y `PCRF_REALM` correctos sin tocar nada a mano.
- Llamada con 200 OK y canal de voz QCI 1.

> **Nota:** tras el Configure, la P-CSCF se cayó una vez (signal 11 al procesar un REGISTER con IPsec, 42 s después del reinicio). systemd la volvió a levantar (`Restart=on-failure`), y los móviles necesitaron modo avión para recuperar VoLTE. No se ha repetido. En Ansible: comprobar `NRestarts` y avisar.

## 5. Verificación

| Prueba | Resultado |
|---|---|
| PA-IMS.1 Servicios y Diameter | ✅ CSCF, PyHSS, RTPengine, BIND, MariaDB y Redis activos; Cx (CSCF ↔ PyHSS) y Rx (P-CSCF ↔ PCRF) conectados |
| PA-IMS.2 P-CSCF en la PDN ims | ✅ El SMF entrega la P-CSCF; DNS IMS resuelve NAPTR/SRV |
| PA-IMS.3 Registro IMS | ✅ `state: registered` en la S-CSCF para los 2 IMPU, con IPsec (sec-agree) |
| PA-IMS.4 Llamada (repetida tras DT-09) | ✅ INVITE → 183 → **200 OK** → BYE. **Bearer dedicado creado en los dos UE** (`Bearer added EBI=7`) y liberado al colgar. El usuario confirma que la llamada funciona |
| PA-IMS.5 Alta desde el NMS | ✅ Abonado `…8483` creado desde el NMS: en MongoDB con APN ims y QCI 1/2, y en PyHSS como abonado e IMS. Sin SIM física, la llamada a este número no se ha probado |

**Observaciones:**
- RTPengine registra `Too many packets in UDP receive queue`. Trabaja en espacio de usuario; el módulo de kernel para reenvío de RTP no está cargado. Con 2 llamadas no afecta, pero hay que revisarlo si se escala a un aula completa.
- Después de reiniciar la P-CSCF, los móviles tienen que volver a registrarse (modo avión).
