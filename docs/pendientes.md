# Información pendiente del usuario

Última actualización: 2026-12-15. Los secretos (contraseñas, K/OPc) **no** se anotan aquí.

| # | Pregunta | Estado | Respuesta / qué falta |
|---|---|---|---|
| P-01 | ¿Usar `paulmataruso/open5gs-nms`? | ✅ Resuelta | **Sí.** La WebUI oficial solo gestiona abonados, no es un NMS. DT-02 aceptada |
| P-02 | Acceso a la VM | ✅ Resuelta | Usuario `agente`, acceso SSH por clave `~/.ssh/id_ed25519_lab4g` comprobado. sudo pide contraseña (resuelto: sudo sin contraseña en la VM de desarrollo; ver `informe-preparacion-servidor.md` §3) |
| P-03 | CPU de la VM / AVX | ✅ Resuelta | CPU en modo `host`; MongoDB funciona. AVX/AVX2 verificados |
| P-04 | Red | ✅ Resuelta | Red plana `192.168.168.0/24` para gestión, S1 e Internet (ver `diseno-red.md`) |
| P-05..P-08 | Baicells: modelo, firmware, banda, sincronización, condiciones RF | ✅ Fuera de alcance | El usuario conectará la radio al core. Este proyecto deja el core listo (S1-MME/S1-U escuchando en la IP de la VM) y documenta los parámetros (PLMN, TAC) |
| P-09 | SIM | ✅ Resuelta | 2 SIM con PLMN 001/01 (IMSI de 15 dígitos confirmados). IMSI y K/OPc de prueba guardados en `sims/` (ignorado por Git) |
| P-10 | Terminales VoLTE | ✅ Resuelta | El usuario ya los ha usado con VoLTE en Open5GS y funcionan |
| P-11 | IMS usado previamente | ✅ Resuelta | El de los tutoriales de Open5GS. Para este laboratorio se usará el módulo IMS del NMS (DT-03) |
| P-12 | Orden de fases | ✅ Resuelta | Renumeradas: Fase 1 (core + radio), Fase 2 (IMS) y Fase 3 (Ansible) |
| P-13 | MSISDN de las 2 SIM | ✅ Resuelta | Asignados en el HSS EPC (y en `sims/`, no versionado) |
| P-14 | Reinicio de prueba de la VM | ⏳ Pendiente | Autorización para reiniciar y comprobar que todo arranca solo |

## Acceso SSH por clave (recomendado por PROJECT_SPEC §10)

Claude no introduce contraseñas para autenticarse. El usuario instala la clave una sola vez:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_lab4g -C lab4g
ssh-copy-id -i ~/.ssh/id_ed25519_lab4g.pub USUARIO@IP_VM
```

Una vez instalada la clave, conviene cambiar la contraseña de la VM, porque se ha compartido por chat.
