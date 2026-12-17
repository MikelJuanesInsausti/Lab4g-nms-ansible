# Despliegue con Ansible (Fase 3)

Un solo playbook instala y configura todo en una VM Ubuntu 24.04 limpia:
- el core LTE (Open5GS EPC);
- el NMS;
- el IMS/VoLTE.

Lo que en las Fases 1 y 2 se hizo a mano, incluidos los 6 arreglos de [`ims.md`](ims.md), queda automatizado. Para replicar el laboratorio en otro core **solo cambia la IP del inventario**.

> **¿Eres alumno?** Sigue [guia-alumno.md](guia-alumno.md): todo desde la propia VM, paso a paso. **¿Profesor con una VM por alumno?** Sigue [guia-profesor.md](guia-profesor.md). Este documento es la referencia completa (varios cores desde un equipo de control, roles, limitaciones).

Dos formas de ejecutarlo:
- **En la propia VM** (`ansible_connection: local`, inventario `hosts.local.example.yml`): no hace falta SSH ni un segundo equipo. Es la que usan los alumnos.
- **Desde un equipo de control** por SSH (`hosts.example.yml`): útil para el profesor, para instalar o actualizar varios cores a la vez.

## 1. Requisitos

| Dónde | Qué |
|---|---|
| Equipo de control (desde donde se lanza) | `ansible` ≥ 9 (`ansible-core` 2.16) con las colecciones `community.general` y `ansible.posix` (vienen con el paquete `ansible` de Ubuntu) |
| VM destino | Ubuntu 24.04, 4 vCPU (CPU en modo *host*, MongoDB lo exige), 8 GB de RAM, **≥ 60 GB de disco**, acceso a Internet y una IP fija en la red del eNodeB |
| Acceso | Usuario con `sudo`; si se lanza desde otro equipo, además clave SSH (`ssh-copy-id usuario@IP`) |

## 2. Preparación (una vez)

```bash
cd ansible
cp inventory/hosts.example.yml inventory/hosts.yml       # poner la IP de cada core

# Contraseña del vault en un fichero fuera del repo (no se ve al teclear)
read -rsp 'Vault password: ' p && printf '%s\n' "$p" > ~/.vault_pass_lab4g && chmod 600 ~/.vault_pass_lab4g && unset p

# Crear vault.yml cifrado: pide solo la contraseña del admin del NMS y genera el resto
tools/crear-vault.sh
```

- `tools/crear-vault.sh` evita tener que editar el vault a mano. Si se prefiere el editor: `ansible-vault edit --vault-password-file ~/.vault_pass_lab4g group_vars/all/vault.yml` (claves en `vault.yml.example`). Al salir hay que **guardar**, o el vault queda vacío.
- Para que el playbook no pida la contraseña de `sudo`, el usuario remoto necesita `NOPASSWD` (por ejemplo `/etc/sudoers.d/90-agente`). Si no, añadir `-K`.

- `hosts.yml` y `vault.yml` **no se suben a Git** (están en `.gitignore`).
- `vault_nms_admin_password` es la contraseña del usuario `admin` del NMS:
  - en una instalación nueva es la contraseña inicial;
  - en un NMS que ya existe debe ser **la contraseña actual**, porque Ansible la usa para llamar a la API del NMS.

**Opcional:** abonados de prueba en `sims/subscribers.csv`. Este fichero no se versiona.

```csv
imsi,msisdn,k,opc,apns
001010000000001,00000001,<K 32 hex>,<OPc 32 hex>,internet;ims
```

Solo se crean los abonados que no existen; los que ya están, o se han editado en el NMS, no se tocan. Normalmente los alumnos los dan de alta desde la web del NMS.

## 3. Ejecución

```bash
cd ansible
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g            # todos los cores del inventario
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit core2   # solo uno
```

- `-K` pide la contraseña de `sudo`. No hace falta si el usuario tiene `NOPASSWD`.
- **Primera instalación:** unos 8 min en la prueba de referencia (i9 de 14.ª gen., 4 vCPU); en hardware más modesto, 30-45 min. Lo que más tarda es construir el NMS y compilar los módulos del IMS.
- Volver a ejecutarlo es seguro (idempotente): solo cambia lo que no coincide.
- Por partes: `--tags base,mongodb,open5gs,docker,nms,subscribers,ims,verify`.
- Ver qué cambiaría sin tocar nada: `--check --diff`.

## 4. Qué hace cada rol

| Rol | Qué hace |
|---|---|
| `base` | Paquetes, `ip_forward`, ufw (solo LAN; NAT y SCTP 36412 en `before.rules`) |
| `mongodb` | MongoDB 8.0 (solo `127.0.0.1`) |
| `open5gs` | Open5GS 2.8 (PPA): desactiva 5GC, crea `ogstun`/`ogstun2` (servicio `lab4g-ogstun`), aplica las plantillas `config/open5gs/*.yaml.j2` y las identidades Diameter 3GPP (`config/freeDiameter/*.conf.j2` + `/etc/hosts`, DT-09) y reinicia el EPC en orden |
| `docker` | Docker CE + Compose |
| `nms` | Clona el NMS en la versión validada, crea `.env` (secretos desde vault, solo en instalación nueva), construye y levanta los contenedores (sin `sasbench`) |
| `subscribers` | (Opcional) da de alta los abonados del CSV que no existan |
| `ims` | Con la **API del NMS**, igual que desde la web: instala el IMS; ajusta BIND (reenviadores, escucha en la IP de la VM, resolvedor del sistema); ejecuta *Configure* solo si cambian las IPs o el PLMN; reinicia RTPengine; sincroniza los abonados con PyHSS |
| `verify` | Comprueba servicios, puertos y enlaces Diameter, avisa si la P-CSCF se ha reiniciado y muestra un resumen con las URLs |

## 5. Después del despliegue

1. **NMS** en `http://IP:8888`, usuario `admin` (contraseña en vault). Si se cambia en la web, hay que actualizar también `vault.yml`.
2. **eNodeB:** MME = IP de la VM (SCTP 36412), PLMN 001/01, TAC 1 (ver [`instalacion.md`](instalacion.md) §6). **Después de cambiar la IP del MME hay que reiniciar el eNodeB**; si no, no conecta con el core nuevo.
3. **Alta de abonados:** **Subscribers → + Add Subscriber**, con MSISDN, y pulsar **solo "+ IMS APN"**.
4. Si los móviles no muestran VoLTE tras un despliegue o un *Configure*, poner y quitar el modo avión.

## 6. Limitaciones conocidas

- **Versión del NMS fijada** (`nms_version` en `group_vars/all/main.yml`). Una versión nueva puede cambiar su API o su instalador del IMS, así que hay que validarla antes de subirla.
- **Una sola instalación del NMS por VM.** Si ya existe en `/opt/open5gs-nms`, Ansible no lo vuelve a clonar ni cambia sus secretos.
- **La P-CSCF puede caerse una vez tras el *Configure*** (ver [`ims.md`](ims.md) §4). systemd la vuelve a levantar sola y `verify` avisa.
