# Información pendiente del usuario

Última actualización: 2026-12-15. Los secretos (contraseñas, K/OPc) **no** se anotan aquí.

| # | Pregunta | Estado | Respuesta / qué falta |
|---|---|---|---|
| P-01 | ¿Usar `paulmataruso/open5gs-nms`? | ✅ Resuelta | **Sí.** La WebUI oficial solo gestiona abonados, no es un NMS. DT-02 aceptada |
| P-02 | Acceso a la VM | ✅ Resuelta | Usuario `agente`, acceso SSH por clave `~/.ssh/id_ed25519_lab4g` comprobado. sudo pide contraseña (ver `informe-fase2.md` §3) |
| P-03 | CPU de la VM / AVX | ✅ Resuelta | CPU en modo `host`; MongoDB funciona. Se verificará AVX en la Fase 2 |
| P-04 | Red | ✅ Resuelta | Red plana `192.168.168.0/24` para gestión, S1 e Internet (ver `diseno-red.md`) |
| P-05..P-08 | Baicells: modelo, firmware, banda, sincronización, condiciones RF | ✅ Fuera de alcance | El usuario conectará la radio al core. Este proyecto deja el core listo (S1-MME/S1-U escuchando en la IP de la VM) y documenta los parámetros (PLMN, TAC) |
| P-09 | SIM | ✅ Resuelta | 2 SIM con PLMN 001/01 (IMSI de 15 dígitos confirmados). IMSI y K/OPc de prueba guardados en `sims/` (ignorado por Git) |
| P-10 | Terminales VoLTE | ⏳ Pendiente | Modelos y versión de SO (para la Fase 4) |
| P-11 | IMS usado previamente | ⏳ Pendiente | Para la Fase 4 |
| P-12 | Orden de fases | ⏳ Pendiente | Propuesto 3 → 5 → 4 |
| P-13 | MSISDN de las 2 SIM | ⏳ Pendiente | Necesario para el IMS (Fase 4); debe coincidir en el HSS EPC y en el IMS |
| P-14 | Reinicio de prueba de la VM | ⏳ Pendiente | Autorización para reiniciar y comprobar que todo arranca solo |

## Acceso SSH por clave (recomendado por PROJECT_SPEC §10)

Claude no introduce contraseñas para autenticarse. El usuario instala la clave una sola vez:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_lab4g -C lab4g
ssh-copy-id -i ~/.ssh/id_ed25519_lab4g.pub USUARIO@IP_VM
```

Una vez instalada la clave, conviene cambiar la contraseña de la VM, porque se ha compartido por chat.
