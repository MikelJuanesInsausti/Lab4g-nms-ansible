# PROJECT_SPEC.md
# Laboratorio docente 4G LTE con Open5GS, NMS, IMS y Ansible

**Versión:** 1.0  
**Servidor de laboratorio:** Ubuntu Server 24.04 LTS en Proxmox  
**Equipo de desarrollo:** portátil con Claude Desktop / Claude Code  
**Repositorio:** GitHub privado `Lab-4g-nms-ansible`

## 1. Objetivo

Construir un laboratorio docente 4G LTE reproducible que permita desplegar y administrar un core EPC, una interfaz NMS, servicios IMS para llamadas entre terminales y una estación base eNodeB Baicells real.

La automatización final se realizará con Ansible. Docker Compose podrá utilizarse para los componentes cuya documentación y compatibilidad lo permitan.

El objetivo inicial es investigar, diseñar y documentar. No se debe instalar ni modificar infraestructura hasta recibir autorización expresa.

## 2. Infraestructura conocida

### Equipo de desarrollo
- Portátil con Claude Desktop y Claude Code.
- Claude Code trabajará inicialmente en una carpeta local vinculada a este repositorio Git.
- El portátil y la VM de laboratorio están en la misma red local.

### Servidor de laboratorio
- VM en Proxmox.
- Ubuntu 24.04 LTS.
- Tiene conectividad a Internet.
- Su IP, usuario SSH y método de autenticación se facilitarán más adelante.

### Equipamiento móvil
- eNodeB Baicells 4G LTE.
- SIM de OpenCell.
- Experiencia previa con Open5GS, dos APN (Internet e IMS), IMS y llamadas entre terminales.

## 3. Arquitectura objetivo a investigar

Evaluar una arquitectura que incluya:

- Open5GS como EPC 4G.
- Open5GS NMS o el NMS indicado por el usuario, verificando primero su identidad, procedencia, estado, funcionalidades y compatibilidad.
- IMS para servicios VoLTE y llamadas entre terminales.
- Componentes auxiliares como base de datos, DNS, SIP y RTP, según las necesidades verificadas.
- eNodeB Baicells real.
- Automatización mediante Ansible.
- Docker/Compose cuando sea técnicamente adecuado.

No asumir que un NMS administra automáticamente la radio, el IMS o todos los elementos del core. Separar claramente monitorización, configuración y gestión.

No mezclar funciones EPC 4G con funciones 5G Core salvo que se documenten como evolución futura.

## 4. Investigación obligatoria

Investiga el repositorio de referencia facilitado por el usuario:

https://github.com/paulmataruso/open5gs-nms

Verifica que el repositorio corresponde realmente al producto que se pretende utilizar. Si el enlace no es oficial, está desactualizado o no corresponde al NMS esperado, indícalo y solicita confirmación antes de basar el diseño en él.

Investiga y documenta:

1. Estado de mantenimiento y actividad del proyecto.
2. Arquitectura y componentes.
3. Funcionalidades implementadas y limitaciones.
4. Dependencias y versiones compatibles.
5. Requisitos de sistema operativo y hardware.
6. Método de instalación y actualización.
7. Uso de Docker y Docker Compose.
8. Gestión de abonados y configuración del EPC.
9. Monitorización y visualización.
10. Interfaces de integración disponibles.
11. Posible integración con eNodeB Baicells.
12. Posible integración con IMS.

Utiliza preferentemente documentación oficial, repositorios originales y documentación técnica de los fabricantes. Incluye enlaces y fecha de consulta. Distingue hechos comprobados, hipótesis y aspectos pendientes.

## 5. Diseño del Core LTE

Documenta los componentes EPC de Open5GS que sean necesarios para LTE, por ejemplo:

- MME.
- HSS.
- SGW-C y SGW-U.
- Interfaces S1-MME y S1-U.
- APN/DNN según la terminología aplicable.
- Conectividad de datos y salida a Internet.
- Gestión de suscriptores y credenciales SIM.

No incluyas componentes 5GC como AMF, AUSF o UPF en el diseño LTE salvo en una sección separada de evolución 5G.

## 6. Diseño IMS

Investiga una arquitectura IMS compatible con el EPC y los terminales disponibles. Evalúa componentes como Kamailio, RTPengine, HSS/UDR o soluciones equivalentes, únicamente cuando la documentación confirme su idoneidad.

Documenta:
- Registro SIP.
- Autenticación IMS.
- Relación entre abonado LTE y abonado IMS.
- APN de IMS y conectividad necesaria.
- Señalización y tráfico RTP.
- DNS y direccionamiento.
- Requisitos de los terminales para VoLTE.
- Pruebas de registro y llamadas entre dos terminales.

No prometas llamadas VoLTE hasta verificar compatibilidad de terminales, radio, SIM, core e IMS.

## 7. Integración de la radio Baicells

El modelo exacto y firmware están pendientes. Antes de proponer configuración solicita esos datos.

Investiga:
- Bandas LTE y ancho de banda.
- Modelo y firmware.
- Interfaces Ethernet y direccionamiento.
- Requisitos de sincronización.
- Conectividad con EPC.
- S1-MME y S1-U.
- Gestión local/remota y APIs disponibles.
- Requisitos regulatorios y de autorización para transmitir.

No cambies la configuración de la radio ni habilites transmisiones sin autorización expresa del usuario y sin confirmar que el despliegue se realiza en condiciones legalmente autorizadas.

## 8. Estrategia de automatización

Una vez validado un despliegue manual, diseñar roles Ansible independientes para:

- Preparación de Ubuntu.
- Docker y Docker Compose.
- Base de datos.
- Open5GS.
- NMS.
- IMS.
- Monitorización.
- Pruebas y validación.

Proponer un playbook principal `ansible/playbooks/site.yml` y playbooks por fases. Los roles deben ser idempotentes siempre que sea posible, usar variables y permitir ejecutar componentes por separado.

Los secretos deben gestionarse mediante Ansible Vault u otro mecanismo seguro. Nunca incluir credenciales reales en Git.

## 9. Estructura inicial del repositorio

Proponer y justificar una estructura similar a:

```text
Lab-4g-nms-ansible/
├── README.md
├── PROJECT_SPEC.md
├── CHANGELOG.md
├── .gitignore
├── .env.example
├── docs/
│   ├── arquitectura.md
│   ├── requisitos.md
│   ├── decisiones-tecnicas.md
│   ├── seguridad.md
│   ├── diseno-red.md
│   ├── instalacion.md
│   └── troubleshooting.md
├── docker/
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/
│   ├── playbooks/
│   ├── roles/
│   └── group_vars/
├── config/
├── scripts/
└── tests/
```

No crear archivos vacíos sin propósito. Ajustar la estructura según las conclusiones de la investigación.

## 10. Seguridad y límites de autorización

Reglas obligatorias:

- No acceder a Proxmox ni modificar el hipervisor.
- No intentar conexiones SSH hasta recibir IP, usuario, método de autenticación y autorización.
- No escanear redes ni descubrir equipos sin autorización.
- No abrir SSH ni otros servicios a Internet.
- No almacenar contraseñas, claves privadas, tokens, IMSI reales, claves K/OPc ni credenciales SIM en Git.
- No realizar cambios destructivos.
- No reiniciar servicios ni modificar red, firewall o radio sin autorización.
- Antes de modificar sistemas existentes, proponer un plan y una copia de seguridad.
- Utilizar permisos mínimos y autenticación SSH por clave cuando sea posible.

## 11. Flujo de trabajo con GitHub

El repositorio es privado. Trabajar en una rama de desarrollo y proponer cambios mediante commits descriptivos. No publicar directamente en la rama principal sin revisión.

Antes de cada commit:
- Revisar `git status`.
- Comprobar que no hay secretos.
- Revisar los cambios.
- Actualizar la documentación pertinente.

No afirmar que se ha subido código si no se ha confirmado que el `push` ha terminado correctamente.

## 12. Fases del proyecto

### Fase 1 — Investigación y diseño
- Analizar NMS, Open5GS, IMS y Baicells.
- Comparar instalación nativa y contenedores.
- Definir arquitectura, dependencias, recursos y red.
- Preparar documentación técnica.
- No instalar ni modificar sistemas.

### Fase 2 — Preparación del servidor
Solo tras aprobación:
- Comprobar Ubuntu, CPU, RAM, disco, interfaces y conectividad mediante SSH.
- Presentar informe de preparación.
- No modificar red ni instalar componentes principales sin autorización.

### Fase 3 — Despliegue EPC y NMS
Solo tras aprobación:
- Desplegar componentes compatibles.
- Validar estado de servicios, base de datos e interfaz NMS.
- Probar gestión de abonados y funciones documentadas.

### Fase 4 — IMS
Solo tras aprobación:
- Desplegar IMS.
- Configurar integración.
- Probar registro SIP y llamadas con terminales compatibles.

### Fase 5 — Integración Baicells
Solo tras aprobación:
- Confirmar modelo y firmware.
- Preparar conectividad y parámetros.
- Integrar la radio y validar registro de terminales.

### Fase 6 — Automatización Ansible
- Convertir el despliegue validado en roles y playbooks.
- Probar idempotencia.
- Documentar instalación desde cero y recuperación.

## 13. Entregables de la primera fase

Preparar:
- `docs/arquitectura.md`
- `docs/requisitos.md`
- `docs/decisiones-tecnicas.md`
- `docs/seguridad.md`
- `docs/diseno-red.md`
- `README.md` inicial
- Diagrama de arquitectura (preferiblemente Mermaid).
- Matriz de compatibilidad y dependencias.
- Lista de información pendiente del usuario.
- Plan de fases y pruebas de aceptación.

## 14. Primer encargo a Claude Code

Comienza exclusivamente por la Fase 1.

1. Lee este documento completo.
2. Investiga el repositorio NMS y verifica que sea el producto correcto.
3. Investiga documentación oficial de Open5GS y de las alternativas IMS.
4. Diseña la arquitectura y compara instalación nativa frente a contenedores.
5. Prepara los entregables de la primera fase.
6. Trabaja en una rama independiente del repositorio.
7. Presenta un resumen de conclusiones, fuentes, riesgos y decisiones pendientes.

No instales software, no accedas por SSH, no modifiques la VM Ubuntu, no accedas a Proxmox y no configures la radio.

Detente al terminar la Fase 1 y espera la aprobación expresa del usuario antes de continuar.
