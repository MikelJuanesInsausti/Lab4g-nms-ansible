# Lab-4g-nms-ansible

Laboratorio docente 4G LTE reproducible:

- **Core:** EPC Open5GS.
- **Gestión:** NMS web.
- **Voz:** IMS para VoLTE.
- **Radio:** eNodeB Baicells real.
- **Automatización:** Ansible.

> **Estado: Fase 1 (investigación y diseño).** Todavía no se ha instalado ni modificado ningún sistema. Cada fase siguiente requiere aprobación expresa.

## Documentación

| Documento | Contenido |
|---|---|
| [PROJECT_SPEC.md](PROJECT_SPEC.md) | Especificación y reglas del proyecto |
| [docs/investigacion.md](docs/investigacion.md) | Resultados de la investigación (NMS, Open5GS, IMS, Baicells, regulación), con fuentes |
| [docs/arquitectura.md](docs/arquitectura.md) | Arquitectura propuesta y diagrama Mermaid |
| [docs/decisiones-tecnicas.md](docs/decisiones-tecnicas.md) | Decisiones técnicas (nativo frente a contenedores, NMS, IMS…) |
| [docs/requisitos.md](docs/requisitos.md) | Requisitos y matriz de compatibilidad y dependencias |
| [docs/diseno-red.md](docs/diseno-red.md) | Segmentos, direccionamiento, puertos y firewall |
| [docs/seguridad.md](docs/seguridad.md) | Gestión de secretos, riesgos y copias de seguridad |
| [docs/plan-fases.md](docs/plan-fases.md) | Fases y pruebas de aceptación |
| [docs/pendientes.md](docs/pendientes.md) | Información pendiente del usuario |
| [docs/informe-fase2.md](docs/informe-fase2.md) | Informe de preparación del servidor (Fase 2) |

`docs/instalacion.md` y `docs/troubleshooting.md` se escribirán a partir de las Fases 3 a 6, cuando haya un despliegue real que documentar.

## Resumen de la arquitectura propuesta

- **Open5GS 2.8.x nativo** (PPA oficial, Ubuntu 24.04): MME, HSS, PCRF, SGW-C/U y SMF/UPF (que hacen de PGW-C/U).
- **MongoDB 8.0** nativa. Requiere que la CPU de la VM exponga AVX.
- **NMS**: `paulmataruso/open5gs-nms` en Docker Compose. Es de terceros y está en beta; **confirmado por el usuario**. La WebUI oficial queda como plan B.
- **IMS**: Kamailio P/I/S-CSCF, PyHSS, RTPengine y BIND en contenedores (Fase 4).
- **Dos APN**: `internet` (10.45.0.0/16, con NAT) e `ims` (10.46.0.0/16, solo IPv4).
- **Monitorización**: Prometheus + Grafana con las métricas nativas de Open5GS.
- **Ansible**: roles por componente y `site.yml` con playbooks por fase (Fase 6).

## Estructura del repositorio

```text
.
├── README.md
├── PROJECT_SPEC.md
├── CHANGELOG.md
├── .gitignore            # excluye secretos, inventarios reales, pcaps y datos SIM
├── .env.example          # plantilla, sin valores reales
├── docs/                 # documentación de la Fase 1
└── ansible/
    ├── ansible.cfg
    ├── inventory/hosts.example.yml
    └── group_vars/all/{main.yml,vault.yml.example}
```

`docker/`, `config/`, `scripts/`, `tests/` y `ansible/roles` y `ansible/playbooks` se crearán cuando tengan contenido real (Fases 3 a 6). Así se evita versionar carpetas vacías.

## Uso (futuro)

```bash
cp ansible/inventory/hosts.example.yml ansible/inventory/hosts.yml   # editar
ansible-vault create ansible/group_vars/all/vault.yml
cd ansible && ansible-playbook playbooks/site.yml
```

## Seguridad

No se versionan contraseñas, claves, IMSI reales ni K/OPc. Ver [docs/seguridad.md](docs/seguridad.md).
Las pruebas de radio solo se hacen en condiciones legalmente autorizadas (cable con atenuadores, caja apantallada o autorización de la SETID).
