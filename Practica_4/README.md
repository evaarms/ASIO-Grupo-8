<div align="center">

# P4 · Monitorización, tareas programadas y mantenimiento

**Administración y Servicios de Sistemas Operativos (88020)** · Grupo 8

![Issue](https://img.shields.io/badge/issue-I004-872046)
![SO](https://img.shields.io/badge/Ubuntu%20Server-26.04%20LTS-E95420?logo=ubuntu&logoColor=white)
![VirtualBox](https://img.shields.io/badge/VirtualBox-NAT%202222%E2%86%9222-183A61?logo=virtualbox&logoColor=white)
![cron](https://img.shields.io/badge/cron-%2Fetc%2Fcron.d-30D475)

</div>

---

## 📝 Descripción

Sobre el servidor `server-asio-01` (proyecto ficticio **AURORA-6** de AURORA Aerospace) se mide el estado del sistema antes, durante y después de una carga controlada, se supervisan los registros con `journalctl`, se automatiza un registro periódico con **cron** y se hace el mantenimiento del sistema.

Los generadores de carga y los scripts `status_*.sh` los proporciona el profesor y se instalan **sin modificarlos** en `/opt/aurora6/tools/` (propiedad de `root:root`, permisos `755`). Los registros se guardan en `/var/log/aurora6/` (`root:root`, `750`).

**Issue:** `I004` · **Ramas:** `I004_Documentacion_ERJ` (documentación) · `I004_Codigo_ERJ` (código)

---

## 👥 Integrantes y roles

| Miembro | Integrante | Usuario | Escenario | Script de cron |
|---|---|---|---|---|
| **A** | Eva María Ramos Juárez | `eva` | CPU y memoria (`generar_carga_cpu.sh`) | `status_cpu.sh` |
| **B** | Alberto García Martín | `alberto` | Red (`generar_trafico_red.sh`) | `status_red.sh` |
| **C** | Javier Jiahao Cheng Hu | `javier` | Disco (`generar_carga_disco.sh`) | `status_disco.sh` |

---

## 🖥️ Entorno

| | |
|---|---|
| **Servidor** | `server-asio-01` · Ubuntu Server 26.04.1 LTS |
| **Virtualización** | VirtualBox (VM `Ubuntu-Server-ASSIO`) sobre Mac Apple Silicon |
| **Red** | NAT con reenvío de puertos `2222 (anfitrión) → 22 (VM)` |
| **Herramientas** | `/opt/aurora6/tools/` · registros en `/var/log/aurora6/` |
| **Cron** | `/etc/cron.d/aurora6-p4` (cron de sistema, campo `root`, modo `0644`) |

---

## ✅ Lo realizado

1. **Línea base**: `top`, `free -h`, `df -h`, `ip a` y `uptime`.
2. **Escenario por rol**: medidas antes, durante y después de la carga de cada miembro, y validación desde una segunda sesión SSH.
3. **Supervisión de logs**: `journalctl` (intervalo, `-p warning`, unidad `ssh` y etiqueta `aurora6-p4`).
4. **Automatización con cron**: ejecución cada minuto del `status_*.sh` del rol y comprobación de al menos tres entradas automáticas; la tarea se retira al terminar.
5. **Mantenimiento**: `du -sh /var/log`, `apt autoremove` y `apt clean`, comparando el sistema de archivos antes y después.

---

## 📁 Estructura de la carpeta

```
Practica_4/
├── README.md
├── Documentacion/                            # Rama I004_Documentacion_ERJ
│   ├── 88020_P4_Memoria_AGJCER.pdf            # Memoria
│   └── 88020_P4_Plantilla_rellenada_AGJCER.pdf # Plantilla del profesor rellenada
├── Presentacion/                             # Rama I004_Documentacion_ERJ
│   └── 88020_P4_Presentacion_AGJCER.pdf       # Diapositivas
├── Anexos/                                   # Rama I004_Documentacion_ERJ
│   ├── 88020_P4_Enunciado_AGJCER.pdf          # Enunciado del profesor (documento de referencia)
│   └── 88020_P4_Guion_AGJCER.pdf              # Guion de la presentación
└── Codigo/                                   # Rama I004_Codigo_ERJ
    ├── 88020_P4_Script_AGJCER.sh              # Script de la práctica
    └── 88020_P4_Comandos_AGJCER.txt           # Comandos utilizados
```

---

## ▶️ Cómo ejecutar el script

```bash
bash 88020_P4_Script_AGJCER.sh [preparar|1|2|2a|2b|2c|3|4|5|limpiar|todo]
```

Se ejecuta con la cuenta `director` (la única con `sudo`). Los scripts del profesor se leen de `~/p4_scripts`.
