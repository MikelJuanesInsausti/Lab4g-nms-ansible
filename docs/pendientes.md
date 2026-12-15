# Información pendiente del usuario

| # | Pregunta | Bloquea | Por qué importa |
|---|---|---|---|
| P-01 | ¿Confirmas que `paulmataruso/open5gs-nms` (de terceros, beta, AGPL-3.0, backend privilegiado) es el NMS que quieres usar? ¿O prefieres la WebUI oficial, o ambas? | Fase 3 | Condiciona la DT-02 y el modelo de seguridad |
| P-02 | IP de la VM, usuario SSH, método de autenticación (clave) y autorización para conexiones de solo lectura | Fase 2 | — |
| P-03 | Tipo de CPU de la VM en Proxmox (¿expone AVX?), vCPU, RAM y disco asignados | Fase 2/3 | MongoDB ≥ 5 requiere AVX; el NMS completo pide 12 GB de RAM |
| P-04 | ¿Puede la VM tener una segunda vNIC o VLAN para la red S1? ¿Cuál es la red local de gestión? | Fase 3/5 | Diseño de red |
| P-05 | Modelo exacto del Baicells, número de serie (para soporte) y versión de firmware | Fase 5 | Bandas, sincronización y soporte TR-069 |
| P-06 | ¿El eNB está ligado a CloudCore/HaaS o a la OMC de Baicells? | Fase 5 | Puede impedir apuntarlo a una MME propia |
| P-07 | Banda y frecuencia que pretendes usar y en qué condiciones: cable con atenuadores, caja apantallada o autorización de la SETID | Fase 5 | Legalidad de la transmisión |
| P-08 | ¿Hay GPS disponible para el eNB? | Fase 5 | Sincronización TDD |
| P-09 | SIM de OpenCells: versión de tarjeta, PLMN programada, ¿tienes K/OPc y ADM? (**no compartirlos por Git**) | Fase 3/5 | Alta de abonados |
| P-10 | Modelos y versión de SO de los terminales para VoLTE | Fase 4 | Compatibilidad VoLTE (carrier config, CoIMS, ARA-M) |
| P-11 | En tu experiencia previa con Open5GS + IMS, ¿qué IMS usaste (docker_open5gs, Kamailio nativo…) y qué terminales funcionaron? | Fase 4 | Reutilizar una configuración probada |
| P-12 | ¿Orden de fases 3 → 5 → 4 (radio antes que IMS)? | Planificación | — |
