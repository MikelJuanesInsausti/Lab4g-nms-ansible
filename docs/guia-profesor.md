# Guía del profesor: desplegar el laboratorio en varias VMs a la vez

Con esta guía instalas **un core 4G + NMS + IMS por alumno**, todos a la vez, desde tu equipo.

Es el mismo playbook que usa el alumno en [guia-alumno.md](guia-alumno.md). La diferencia es dónde se ejecuta:

| | Guía del alumno | Esta guía |
|---|---|---|
| Dónde se ejecuta Ansible | Dentro de la propia VM | En **tu equipo** (equipo de control) |
| Cómo llega a las VMs | `ansible_connection: local` | **SSH** con tu clave |
| Cuántas VMs | 1 | Las que haya en el inventario, en paralelo |

> Tiempo aproximado: preparar las VMs (sobre todo la primera vez) + 10-45 min por tanda de instalación.

---

## Paso 1. Preparar tu equipo (una vez)

```bash
sudo apt update && sudo apt install -y git ansible
git clone https://github.com/MikelJuanesInsausti/Lab4g-nms-ansible.git
cd Lab4g-nms-ansible/ansible
```

Si no tienes una clave SSH para el laboratorio, créala. Pulsa `Enter` cuando te pregunte; puedes dejar la *passphrase* vacía o poner una:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_lab4g -C lab4g
```

> Todos los comandos siguientes se ejecutan **dentro de la carpeta `ansible`**, salvo que se indique otra cosa.

## Paso 2. Preparar las VMs

Cada VM necesita lo mismo que en la guía del alumno:

| Requisito | Valor |
|---|---|
| Sistema | Ubuntu 24.04 |
| CPU | 4 vCPU, **tipo `host`** (MongoDB 8 necesita AVX) |
| RAM / disco | 8 GB / **60 GB** |
| Red | **IP fija distinta** en cada VM, en la red del eNodeB, con salida a Internet |
| Acceso | Usuario (p. ej. `agente`) con `openssh-server`, **tu clave SSH** y **sudo sin contraseña** |

### Opción A (recomendada): plantilla en Proxmox

1. Prepara **una** VM base con todo lo anterior:
   ```bash
   # dentro de la VM base
   sudo apt update && sudo apt full-upgrade -y && sudo apt install -y openssh-server
   echo "agente ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/90-agente && sudo chmod 440 /etc/sudoers.d/90-agente && sudo visudo -c
   ```
   ```bash
   # desde tu equipo
   ssh-copy-id -i ~/.ssh/id_ed25519_lab4g.pub agente@IP-DE-LA-VM-BASE
   ```
2. Apágala y conviértela en plantilla (*Convert to template*).
3. Crea un **clon completo** (*Full Clone*) por alumno.
4. Pon a cada clon **su IP fija**. Si la plantilla usa cloud-init, desde la pestaña *Cloud-Init* del clon. Si no, entrando en la VM y editando `/etc/netplan/*.yaml` y después `sudo netplan apply`.

> Si el disco de la plantilla es más pequeño que 60 GB, amplíalo en cada clon (*Hardware → Hard Disk → Resize*). Después, dentro de la VM: `sudo growpart /dev/sda 2 && sudo resize2fs /dev/sda2`. Comprueba antes con `lsblk` que la partición raíz es `sda2`.

### Opción B: VMs instaladas una a una

En cada VM, con su contraseña, ejecuta desde tu equipo:

```bash
IP=192.168.168.11     # cambiar en cada VM
ssh-copy-id -i ~/.ssh/id_ed25519_lab4g.pub agente@$IP
ssh -t -i ~/.ssh/id_ed25519_lab4g agente@$IP 'echo "agente ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/90-agente && sudo chmod 440 /etc/sudoers.d/90-agente && sudo visudo -c'
```

### Aceptar las huellas SSH de todas las VMs

Si no las aceptas antes, Ansible se para preguntando por cada una. Ajusta el rango de IPs:

```bash
for ip in 192.168.168.{11..16}; do ssh-keyscan -H $ip; done >> ~/.ssh/known_hosts
```

> Si vuelves a crear una VM con la misma IP, borra antes su huella antigua: `ssh-keygen -R 192.168.168.11`.

## Paso 3. Inventario: una línea por alumno

```bash
cp inventory/hosts.example.yml inventory/hosts.yml
nano inventory/hosts.yml
```

```yaml
all:
  children:
    lab4g:
      hosts:
        alumno01: { ansible_host: 192.168.168.11 }
        alumno02: { ansible_host: 192.168.168.12 }
        alumno03: { ansible_host: 192.168.168.13 }
        alumno04: { ansible_host: 192.168.168.14 }
        alumno05: { ansible_host: 192.168.168.15 }
        alumno06: { ansible_host: 192.168.168.16 }
      vars:
        ansible_user: agente
        ansible_ssh_private_key_file: ~/.ssh/id_ed25519_lab4g
```

- El nombre (`alumno01`) es libre: es como lo llamará Ansible en los mensajes y en `--limit`.
- **Solo cambia la IP.** Cada core configura su IMS, BIND y Diameter con su propia IP.
- `hosts.yml` no se sube a Git.

Comprueba que llegas a todas. Debe responder `pong` cada una:

```bash
ansible all -m ping --vault-password-file ~/.vault_pass_lab4g
```

## Paso 4. Contraseñas

Primero crea la contraseña del vault y el vault común, igual que en la guía del alumno:

```bash
read -rsp 'Contraseña del vault: ' p && printf '%s\n' "$p" > ~/.vault_pass_lab4g && chmod 600 ~/.vault_pass_lab4g && unset p; echo
tools/crear-vault.sh
```

La contraseña que pide `crear-vault.sh` es la de `admin` del NMS. Con esto **todas las VMs tienen la misma**.

### Opcional: una contraseña de NMS distinta por alumno

Crea un vault por VM que **solo sustituye** esa clave; el resto de secretos se toma del vault común:

```bash
mkdir -p host_vars/alumno01
ansible-vault create --vault-password-file ~/.vault_pass_lab4g host_vars/alumno01/vault.yml
```

Contenido (una sola línea):

```yaml
vault_nms_admin_password: "contraseña-del-alumno01"
```

Repite con cada alumno. Para no usar el editor, puedes hacerlo de golpe; pedirá la contraseña de cada alumno:

```bash
for h in alumno01 alumno02 alumno03; do
  mkdir -p host_vars/$h
  read -rsp "Contraseña NMS de $h: " p; echo
  printf 'vault_nms_admin_password: "%s"\n' "$p" | ansible-vault encrypt --vault-password-file ~/.vault_pass_lab4g --output host_vars/$h/vault.yml -
done; unset p
```

> `host_vars/` está en el `.gitignore`: las contraseñas de los alumnos no se suben al repositorio.

### Opcional: abonados precargados por alumno

Si quieres que cada core arranque con las SIM de su alumno, crea un CSV por alumno en `sims/`, que tampoco se sube a Git. El formato es el de [ansible.md](ansible.md) §2. Después indica a cada VM cuál le toca:

```bash
mkdir -p host_vars/alumno01
echo 'lab_subscribers_csv: "{{ playbook_dir }}/../sims/alumno01.csv"' > host_vars/alumno01/main.yml
```

Normalmente **no hace falta**: dar de alta los móviles en el NMS es parte de la práctica del alumno.

## Paso 5. Lanzar la instalación

**Todas a la vez:**

```bash
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --forks 6
```

- `--forks 6` es el número de VMs que se instalan en paralelo. Por defecto son 5.
- Al terminar, cada VM muestra **su propio resumen** con su URL del NMS (`http://IP:8888`).
- El `PLAY RECAP` tiene una línea por VM. Todas deben tener `failed=0`:

  ```text
  alumno01 : ok=85 changed=44 unreachable=0 failed=0 ...
  alumno02 : ok=85 changed=44 unreachable=0 failed=0 ...
  alumno03 : ok=40 changed=20 unreachable=0 failed=1 ...   ← repetir esta
  ```

**Solo algunas:**

```bash
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit alumno03
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit alumno01,alumno05
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit '~alumno0[1-3]'
```

- Varias VMs sueltas: separadas por comas, sin espacios.
- Un rango: **`~` delante** y comillas simples (`'~alumno0[1-3]'` es una expresión regular). Sin `~`, Ansible no encuentra ninguna VM.

Si una VM falla, **las demás siguen**. Corrige el problema y repite el mismo comando solo para esa VM con `--limit`. Es seguro repetirlo: lo que ya está bien no se toca.

**Por tandas.** Recomendado con muchas VMs, mira el apartado [Cosas a tener en cuenta](#cosas-a-tener-en-cuenta):

```bash
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit '~alumno0[1-4]'
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --limit '~alumno0[5-8]'
```

**Comprobar todas después:** solo verificación, sin cambiar nada:

```bash
ansible-playbook site.yml --vault-password-file ~/.vault_pass_lab4g --tags verify
```

## Paso 6. Entregar a cada alumno

A cada alumno dale:
- la URL de su NMS: `http://IP-DE-SU-VM:8888`;
- usuario `admin` y su contraseña (la común o la de su `host_vars`);
- las SIM con IMSI, K y OPc, y el MSISDN que debe usar.

Desde ahí, el alumno sigue la [guía del alumno](guia-alumno.md) desde el **paso 6**: entrar en el NMS, la radio, dar de alta los abonados y llamar.

## Paso 7. La radio: un core cada vez

Con **un solo eNodeB**, solo un core tiene móviles cada vez. Para pasar la radio al core de otro alumno:
1. En la web del eNodeB, pon como **MME IP** la IP de la VM del alumno.
2. **Reinicia el eNodeB.** Sin reiniciar, no conecta con el core nuevo.
3. Comprueba en la VM del alumno:
   ```bash
   ansible alumno03 -b -m shell -a 'grep "Number of eNBs" /var/log/open5gs/mme.log | tail -1' --vault-password-file ~/.vault_pass_lab4g
   ```
   Debe decir `Number of eNBs is now 1`.
4. Los alumnos ponen y quitan el **modo avión** en sus móviles.

Todos los cores usan el mismo PLMN (001/01) y TAC (1). No hay conflicto, porque el eNodeB solo está conectado a uno.

---

## Cosas a tener en cuenta

| Tema | Qué pasa | Qué hacer |
|---|---|---|
| **Límite de Docker Hub** | Cada NMS descarga unas 8 imágenes de Docker Hub (nginx, grafana, prometheus, genieacs…), más las de compilación. Docker Hub limita las descargas **anónimas por IP pública**, y todas las VMs salen por la del centro. Con muchas VMs a la vez puede fallar con `toomanyrequests` | Instalar **por tandas** (4-6 VMs), o iniciar sesión en Docker Hub en las VMs (`docker login` con una cuenta gratuita sube el límite). Si falla una VM, repetirla más tarde con `--limit` |
| **Carga del servidor** | Compilar el NMS y el IMS usa mucha CPU y disco. Muchas VMs a la vez sobre el mismo Proxmox van lentas | Tandas de 4-6 VMs (`--forks 4`) |
| **Ancho de banda** | Cada VM descarga paquetes de Ubuntu, Open5GS, MongoDB, Docker y el NMS | Tandas; evitar horas de clase |
| **Huellas SSH** | Si una IP se reutiliza con una VM nueva, SSH la rechaza (`REMOTE HOST IDENTIFICATION HAS CHANGED`) | `ssh-keygen -R IP` y repetir `ssh-keyscan` |
| **Contraseña del vault** | Sin `~/.vault_pass_lab4g` no se puede volver a lanzar nada | Guarda una copia en un lugar seguro, fuera del repositorio |
| **El alumno cambia su contraseña en la web** | El rol `ims` deja de poder usar la API del NMS de esa VM | Actualizar su `host_vars/<alumno>/vault.yml` (o el común) con la contraseña nueva |

## Mantenimiento: volver a lanzar en toda la clase

El playbook es **idempotente**: si lo vuelves a lanzar, solo cambia lo que difiere. Sirve para:
- **Aplicar una mejora del repositorio a todos:** `git pull` en tu equipo y relanzar el playbook.
- **Reparar una VM que un alumno ha estropeado:** relanzar con `--limit alumnoXX`. Restaura la configuración del core, el IMS y los servicios. **No borra** los abonados ni los datos del NMS.
- **Ver qué cambiaría sin tocar nada:** añadir `--check --diff`.

> Para empezar una VM **totalmente de cero**, lo más rápido es borrar el clon, crear otro desde la plantilla con la misma IP (y `ssh-keygen -R IP`) y relanzar con `--limit`.

## Ver también

- [guia-alumno.md](guia-alumno.md): instalación en una sola VM, ejecutada desde dentro.
- [ansible.md](ansible.md): referencia de roles, variables y limitaciones.
