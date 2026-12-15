# Informe de preparación del servidor (Fase 1)

> En el plan original era la "Fase 2". Ver la renumeración en `plan-fases.md`.

**Fecha:** 2026-12-15
**Método:** SSH por clave (`agente@<IP de la VM>`, ver el inventario local), **solo comandos de lectura**. No se ha instalado, reiniciado ni modificado nada.

## 1. Resultado de las comprobaciones

| Comprobación | Resultado | Requisito | Estado |
|---|---|---|---|
| SO | Ubuntu 24.04.3 LTS, kernel 7.0.0-43-generic | Ubuntu 24.04 | ✅ |
| Tipo de instalación | **Ubuntu Desktop** (`graphical.target`, GDM activo, CUPS, avahi) | Server recomendado | ⚠️ Consume RAM y CPU; no bloquea |
| vCPU | **1** | Mínimo 2; recomendado 4 | ❌ **Insuficiente** |
| AVX / AVX2 | Presentes (CPU en modo `host`) | Necesario para MongoDB ≥ 5 | ✅ |
| RAM | 7,8 GiB (6,0 GiB disponibles) + 4 GiB de swap | 8 GB + 4 GB de swap (NMS completo) | ✅ Justo |
| Disco | 32 GB, 19 GB libres | 20 GB (núcleo); 60 GB (todos los módulos del NMS) | ⚠️ Suficiente para EPC + NMS básico; corto para IMS + compilaciones |
| Red | 1 NIC `ens18`, MTU 1500, en `192.168.168.0/24`, puerta de enlace .1 | — | ✅ |
| Direccionamiento | **DHCP** (NetworkManager) | IP fija: el eNB apunta a la IP de la MME | ⚠️ Fijar la IP |
| DNS / Internet | DNS 8.8.8.8 / 8.8.4.4; resuelve github.com | Salida a Internet | ✅ |
| Módulo SCTP | Disponible (`sctp.ko`), aún no cargado | Necesario para S1-MME | ✅ (se carga al instalar) |
| `/dev/net/tun` | Presente | Necesario para `ogstun` | ✅ |
| `ip_forward` | 0 | 1 (NAT de los UE) | Configurado al instalar el core |
| Firewall | Servicio `ufw` cargado, pero **cortafuegos inactivo** (comprobado después con sudo) | Reglas explícitas | Activado al instalar el core |
| Hora | NTP sincronizado, Europe/Madrid | Sincronizado | ✅ |
| sudo | `agente` está en el grupo `sudo`; **pide contraseña** | Ansible `become` | ⚠️ Ver la sección 3 |
| Software ya presente | python3. **No hay** docker, mongodb, open5gs, node, git ni curl | — | Instalación limpia ✅ |
| Puertos en escucha | 22 (SSH), 631 (CUPS, local), 53 (resolved, local), 5353 (mDNS) | Sin conflicto con 36412, 2152, 3868, 8805, 9999, 8888, 3000 o 9090 | ✅ |

## 2. Acciones recomendadas antes de instalar el core (las hace el usuario)

1. **Subir la VM a 4 vCPU** en Proxmox (Hardware → Processors). Con 1 vCPU, el NMS (que compila componentes y tarda de 1,5 a 4 h incluso con 4 vCPU) y el IMS serán muy lentos o inestables. **Es bloqueante para el NMS completo.**
2. **Ampliar el disco a ~60 GB**. Necesario antes de la Fase 2 (IMS); no era imprescindible para el core.
3. **Fijar la IP de la VM**, con una reserva DHCP en el router (opción más sencilla) o una IP estática en NetworkManager. El eNB Baicells apuntará a esta IP como MME.
4. *(Opcional)* Valorar desactivar el entorno gráfico (`systemctl set-default multi-user.target`) para liberar ~1 GB de RAM.

## 3. Privilegios para la automatización

`agente` necesita `sudo` con contraseña, y Claude no introduce contraseñas. Hay dos opciones:

- **A (recomendada para el laboratorio):** el usuario crea una regla `sudo` sin contraseña solo para `agente`:
  ```bash
  echo 'agente ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/90-agente && sudo chmod 440 /etc/sudoers.d/90-agente && sudo visudo -c
  ```
  Ventaja: Ansible y Claude pueden instalar sin intervención. Inconveniente: quien tenga la clave SSH es root. Es aceptable en una VM de laboratorio aislada y protegida por clave.
- **B:** el usuario ejecuta él mismo los playbooks con `ansible-playbook ... -K` (pide la contraseña de sudo), y Claude prepara los playbooks y revisa la salida.

## 4. Conclusión

La VM es **apta** para el EPC Open5GS y MongoDB (AVX presente, Ubuntu 24.04 limpio, SCTP y TUN disponibles). **Antes de desplegar el NMS hay que subir a 4 vCPU y fijar la IP.** Hay que decidir el modo de privilegios (sección 3).
