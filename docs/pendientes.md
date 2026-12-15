# Información pendiente del usuario

Última actualización: 2026-12-15. Los secretos (contraseñas, K/OPc) **no** se anotan aquí.

| # | Pregunta | Estado | Respuesta / qué falta |
|---|---|---|---|
| P-01 | ¿Usar `paulmataruso/open5gs-nms`? | ✅ Resuelta | **Sí.** La WebUI oficial solo gestiona abonados, no es un NMS. DT-02 aceptada |
| P-02 | Acceso a la VM | ⏳ Parcial | IP de la VM en la LAN de laboratorio (en el inventario local, no versionado). SSH instalado. **Falta el usuario SSH.** Se usará autenticación por **clave** (ver más abajo) |
| P-03 | CPU de la VM / AVX | ✅ Resuelta | CPU en modo `host`; MongoDB funciona. Se verificará AVX en la Fase 2 |
| P-04 | Red | ✅ Resuelta | Red plana `192.168.168.0/24` para gestión, S1 e Internet (ver `diseno-red.md`) |
| P-05..P-08 | Baicells: modelo, firmware, banda, sincronización, condiciones RF | ✅ Fuera de alcance | El usuario conectará la radio al core. Este proyecto deja el core listo (S1-MME/S1-U escuchando en la IP de la VM) y documenta los parámetros (PLMN, TAC) |
| P-09 | SIM | ⏳ Parcial | 2 SIM de pruebas con PLMN 001/01 y K/OPc de prueba (guardados fuera de Git). **Los IMSI facilitados tienen 13 dígitos; un IMSI tiene 15.** Pendiente confirmar los IMSI exactos |
| P-10 | Terminales VoLTE | ⏳ Pendiente | Modelos y versión de SO (para la Fase 4) |
| P-11 | IMS usado previamente | ⏳ Pendiente | Para la Fase 4 |
| P-12 | Orden de fases | ⏳ Pendiente | Propuesto 3 → 5 → 4 |

## Acceso SSH por clave (recomendado por PROJECT_SPEC §10)

Claude no introduce contraseñas para autenticarse. El usuario instala la clave una sola vez:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_lab4g -C lab4g
ssh-copy-id -i ~/.ssh/id_ed25519_lab4g.pub USUARIO@IP_VM
```

Una vez instalada la clave, conviene cambiar la contraseña de la VM, porque se ha compartido por chat.
