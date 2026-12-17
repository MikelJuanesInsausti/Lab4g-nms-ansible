# Guía del alumno: montar tu core 4G + VoLTE con Ansible

Con esta guía instalas, en una máquina virtual vacía, todo lo que hace falta para llamar entre móviles por VoLTE:
- el core 4G (Open5GS);
- la web de gestión (NMS);
- el IMS.

Lo hace Ansible solo: tú preparas tres ficheros y lanzas **un comando**.

Todo se hace **dentro de tu VM**, desde su terminal. No necesitas otro equipo.

> Tiempo aproximado: 15 min de preparación + 10-45 min de instalación automática (según el servidor).

---

## Antes de empezar (te lo da el profesor)

| Dato | Ejemplo | Para qué |
|---|---|---|
| Una VM con **Ubuntu 24.04** recién instalada | 4 vCPU (tipo `host`), 8 GB de RAM, 60 GB de disco | Aquí se instala todo |
| La **IP fija** de tu VM, en la red del eNodeB | `192.168.168.X` | Es lo único que cambia entre un alumno y otro |
| Usuario de la VM con permisos de `sudo` | `agente` | Ansible instala paquetes |
| Acceso al repositorio | URL de GitHub (y token), o un `.zip` | El código de Ansible |
| Las **SIM** de prueba con sus IMSI, K y OPc | — | Para dar de alta los móviles |

Comprueba la IP de tu VM:

```bash
ip -br a
```

Busca la interfaz que tiene la IP `192.168.168.X`. Si no la tiene, avisa al profesor antes de seguir.

---

## Paso 1. Instalar Ansible y Git

```bash
sudo apt update && sudo apt install -y git ansible
```

Comprueba la versión. Debe ser `core 2.16` o superior:

```bash
ansible --version | head -1
```

## Paso 2. Descargar el proyecto

```bash
cd ~
git clone https://github.com/MikelJuanesInsausti/Lab4g-nms-ansible.git
cd Lab4g-nms-ansible/ansible
```

Si te han dado un `.zip`, descomprímelo en `~` y entra en su carpeta `ansible`.

> Todos los comandos siguientes se ejecutan **dentro de la carpeta `ansible`**.

## Paso 3. Decir a Ansible cuál es tu máquina (inventario)

```bash
cp inventory/hosts.local.example.yml inventory/hosts.yml
nano inventory/hosts.yml
```

Cambia `192.0.2.10` por **la IP de tu VM**. No toques nada más. Guarda con `Ctrl+O`, `Enter` y sal con `Ctrl+X`.

Debe quedar así (con tu IP):

```yaml
        core1:
          ansible_host: 192.168.168.X
          ansible_connection: local
```

## Paso 4. Crear las contraseñas (vault)

Las contraseñas se guardan **cifradas** en un fichero llamado *vault*. Hay que crear dos cosas.

**4.1. La contraseña del vault**, que es la llave del cofre. Inventa una y apúntala. Al escribirla no verás nada; es normal:

```bash
read -rsp 'Contraseña del vault: ' p && printf '%s\n' "$p" > ~/.vault_pass_lab4g && chmod 600 ~/.vault_pass_lab4g && unset p; echo
```

**4.2. El vault.** El script te pide **una sola contraseña, dos veces**: la que quieres para entrar en la web del NMS con el usuario `admin`. El resto de secretos los inventa él:

```bash
tools/crear-vault.sh
```

Al final debe decir: `OK: group_vars/all/vault.yml creado y cifrado.`

> **No subas nunca a Git** `hosts.yml`, `vault.yml` ni `~/.vault_pass_lab4g`. El `.gitignore` ya los excluye.

## Paso 5. Lanzar la instalación

```bash
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g -K
```

- `-K` pide la contraseña de `sudo` de tu usuario (`BECOME password`). Escríbela y pulsa `Enter`.
- Verás pasar muchas tareas. `ok` (verde) significa que ya estaba bien. `changed` (amarillo) significa que lo ha cambiado. `skipping` significa que no hacía falta.
- **Si algo sale en rojo (`fatal`)**, lee el mensaje y mira la tabla de [problemas frecuentes](#problemas-frecuentes). Arreglado el problema, vuelve a lanzar **el mismo comando**: no rompe nada y sigue donde lo dejó.

Al terminar debe aparecer un **resumen** como este, y en la última línea `failed=0`:

```text
TASK [verify : Resumen]
  - Core LTE listo en 192.168.168.X (S1-MME SCTP 36412, S1-U UDP 2152). PLMN 001/01, TAC 1.
  - 'NMS: http://192.168.168.X:8888  (usuario admin; contraseña en vault.yml)'
  ...
PLAY RECAP
core1  : ok=85  changed=44  unreachable=0  failed=0 ...
```

**Comprobación de idempotencia** (opcional, pero recomendable): vuelve a lanzar el mismo comando. Ahora debe terminar con **`changed=0`**: no queda nada por cambiar.

## Paso 6. Entrar en la web del NMS

En el navegador abre `http://IP-DE-TU-VM:8888`.
- Usuario: `admin`.
- Contraseña: la que pusiste en el paso 4.2.

## Paso 7. Conectar la radio (eNodeB)

Normalmente lo hace el profesor, porque solo hay una radio. En la web del eNodeB:

| Parámetro | Valor |
|---|---|
| MME IP | La IP de tu VM |
| PLMN | 001 / 01 |
| TAC | 1 |

> ⚠️ **Después de cambiar la IP del MME hay que reiniciar el eNodeB.** Si no, no conecta con el core nuevo.

Para comprobar que ha conectado, en la VM:

```bash
sudo grep -E "eNB-S1.*accepted|Number of eNBs" /var/log/open5gs/mme.log | tail -3
```

Debe aparecer `Number of eNBs is now 1`.

## Paso 8. Dar de alta los móviles

En el NMS, para **cada SIM**:
1. **Subscribers → + Add Subscriber**.
2. Rellena **IMSI**, **K**, **OPc** y **MSISDN**. El MSISDN es el número de teléfono con el que llamarás, por ejemplo `00001234`. Sin MSISDN no hay VoLTE.
3. El formulario ya trae el APN `internet`. Pulsa **solo "+ IMS APN"**; no pulses "+ Internet APN", porque lo duplicaría.
4. Guarda.

Después ve a **IMS / VoLTE → Subscriber Sync** para copiar los abonados al IMS.

## Paso 9. Llamar

1. En cada móvil, activa y desactiva el **modo avión** para que se conecte a tu core.
2. Comprueba que aparece el icono **VoLTE / 4G** y que hay datos móviles.
3. Llama desde un móvil al **MSISDN** del otro.

> Solo se puede llamar entre móviles del laboratorio. Las llamadas a números reales no funcionan, porque el laboratorio no tiene salida a la red telefónica.

---

## Problemas frecuentes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| `Attempting to decrypt but no vault secrets found` | Falta `--vault-password-file` o no existe `~/.vault_pass_lab4g` | Repetir el paso 4.1 y lanzar con `--vault-password-file ~/.vault_pass_lab4g` |
| `Missing sudo password` | No has puesto `-K` | Añadir `-K` al comando |
| Falla `mongodb` o MongoDB no arranca (`Illegal instruction`) | La CPU de la VM no es tipo `host` (falta AVX) | Pedir al profesor CPU tipo `host` en Proxmox, apagar y encender la VM |
| `No space left on device` | Disco pequeño | Pedir 60 GB |
| `verify` dice que hay servicios inactivos | Algo no arrancó | Volver a lanzar el playbook; si persiste, `sudo systemctl status <servicio>` |
| El eNodeB no conecta (`Number of eNBs` no sube) | IP del MME mal puesta o eNodeB sin reiniciar | Revisar la IP y **reiniciar el eNodeB** |
| El móvil tiene datos pero no VoLTE | Abonado sin MSISDN, sin APN `ims` o sin sincronizar | Revisar el paso 8 y pulsar **Subscriber Sync**; poner y quitar el modo avión |
| He cambiado la contraseña de `admin` en la web y ahora falla el rol `ims` | El vault tiene la contraseña antigua | `ansible-vault edit --vault-password-file ~/.vault_pass_lab4g group_vars/all/vault.yml` y actualizar `vault_nms_admin_password` |

## Para saber más

- [ansible.md](ansible.md): qué hace cada rol, y cómo lanzarlo desde otro equipo y contra varias VMs.
- [ims.md](ims.md): cómo funciona el IMS y qué problemas resuelve Ansible por ti.
