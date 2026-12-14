#!/bin/bash
# =============================================================================
#  ASSIO (88020) - Practica 4: Monitorizacion del sistema, tareas programadas
#  y mantenimiento. Escenario AURORA Aerospace - Proyecto AURORA-6
#  Grupo 8: Eva Maria Ramos Juarez, Alberto Garcia Martin,
#           Javier Jiahao Cheng Hu.
#  Roles: eva (A, CPU/RAM), alberto (B, red), javier (C, disco/E-S).
#  Uso: bash 88020_P4_Script_AGJCER.sh [preparar|1|2|2a|2b|2c|3|4|5|limpiar|todo]
#  Se ejecuta con la cuenta de administracion (director) y usa sudo.
#  Los generadores de carga y los scripts status_* los proporciona el profesor:
#  el script solo los instala (sin modificarlos) desde ~/p4_scripts, los lanza
#  con la cuenta de cada rol y mide antes, durante y despues.
#  Variables: P4_SCRIPTS (origen), P4_DESTINO (destino ICMP indicado por el
#  docente, por defecto 10.0.2.2), P4_ESPERA_CRON (segundos por rol, 190).
#  Para validar un escenario desde otra sesion SSH, un companero abre otra
#  terminal y ejecuta top, ip -s link o df -h mientras corre la carga.
# =============================================================================
H=$(hostname); T=${P4_TOOLS:-/opt/aurora6/tools}; L=${P4_LOG:-/var/log/aurora6}
SRC=${P4_SCRIPTS:-$HOME/p4_scripts}
DESTINO=${P4_DESTINO:-10.0.2.2}
ESPERA_CRON=${P4_ESPERA_CRON:-190}
CRON=${P4_CRON:-/etc/cron.d/aurora6-p4}
R='\033[0m'; V='\033[1;32m'; Z='\033[1;34m'; M='\033[1;35m'; RJ='\033[1;31m'; AM='\033[1;33m'

ADMIN=$(id -un)   # (director)
NOPERM="Acceso restringido: no dispones de los permisos necesarios"
NOADMIN="Acceso restringido: no tienes permisos de administrador"

# top: se toma la segunda muestra (la primera da valores desde el arranque)
TOP="top -b -n2 -d2 | awk '/^top - /{n++} n==2' | head -12"

como() { local u=$1; shift
  printf "${V}%s@%s${R}:${Z}~${R}\$ %s\n" "$u" "$H" "$*"
  local err; err=$(mktemp)
  sudo -u "$u" -H bash -c "cd ~; $*" 2>"$err"; local e=$?
  if grep -qiE "sorry|sudoers|not allowed to run sudo|password is required|se requiere una contrase" "$err"; then printf "    ${RJ}%s${R}\n" "$NOADMIN"
  elif grep -qiE "permission denied|permiso denegado|operation not permitted|operaci.n no permitida" "$err"; then printf "    ${RJ}%s${R}\n" "$NOPERM"
  else cat "$err"; fi
  rm -f "$err"
  if [ $e -eq 0 ]; then printf "    ${V}[OK - codigo %s]${R}\n" $e; else printf "    ${RJ}[DENEGADO - codigo %s]${R}\n" $e; fi; }
adm() { printf "${V}%s@%s${R}:${Z}~${R}\$ sudo %s\n" "$ADMIN" "$H" "$*"; sudo bash -c "$*"; }
titulo() { echo; printf "${M}== %s ==${R}\n" "$*"; }
fase() { echo; printf "${AM}--- %s ---${R}\n" "$*"; }
pausa() { echo; read -r -p "------ [Intro para continuar] ------" _; clear; }

# Lanza la carga con la cuenta del rol en segundo plano; su salida va a un fichero
lanza() { local u=$1 cmd=$2 out=$3
  printf "${V}%s@%s${R}:${Z}~${R}\$ %s   ${AM}(segundo plano)${R}\n" "$u" "$H" "$cmd"
  sudo -u "$u" -H bash -c "cd ~; $cmd" >"$out" 2>&1 &
  PIDBG=$!; }
termina() { wait "$PIDBG"; local e=$?; printf "    carga terminada (codigo %s). Salida del generador:\n" "$e"; sed 's/^/    | /' "$1"; }

# Instala los scripts del docente sin modificarlos (solo los que falten)
preparar() {
  titulo "Preparacion: scripts del docente y carpeta de logs"
  adm "install -d -o root -g root -m 755 /opt/aurora6 $T; install -d -o root -g root -m 750 $L"
  for f in generar_carga_cpu generar_trafico_red generar_carga_disco status_cpu status_red status_disco; do
    if [ ! -f "$T/$f.sh" ]; then
      if [ -f "$SRC/$f.sh" ]; then adm "install -o root -g root -m 755 $SRC/$f.sh $T/$f.sh"
      else printf "${RJ}    Falta %s: hay que pedirlo al profesor (no se programa otro)${R}\n" "$f.sh"; fi
    fi
  done
  adm "ls -l $T; ls -ld $L; sha256sum $T/generar_*.sh $T/status_*.sh"
}

p1() { titulo "1) Estado inicial del sistema (linea base comun)"
  adm "$TOP"
  adm 'free -h'
  adm 'df -h'
  adm 'ip a'
  adm 'uptime'
  printf "${AM}    top: procesos y CPU. free: RAM y swap. df: espacio por sistema de archivos. uptime: tiempo encendido y carga media 1/5/15 min${R}\n"
  pausa
}

obs_cpu() { adm "$TOP; ps aux --sort=-%cpu | head -5; ps -eo pid,user,comm,%cpu,%mem --sort=-%cpu | head -4; free -h; uptime"; }
p2a() { titulo "2) Miembro A (eva): carga de CPU/RAM"
  fase "ANTES"; obs_cpu
  fase "DURANTE (generar_carga_cpu.sh 40 s, ${P4_PROCS:-1} proceso, 64 MiB)"
  lanza eva "$T/generar_carga_cpu.sh 40 ${P4_PROCS:-1} 64" /tmp/p4_cpu.out
  sleep 10; obs_cpu
  termina /tmp/p4_cpu.out
  fase "DESPUES"; sleep 3; obs_cpu
  printf "${AM}    El proceso que mas CPU consume es aurora6-cpu (usuario eva). Validacion: otro companero lo ve con top en su sesion SSH${R}\n"
  pausa
}

obs_red() { adm 'ip -s link show; ss -tuna | head -15'; }
p2b() { titulo "2) Miembro B (alberto): actividad y latencia de red (destino $DESTINO)"
  fase "ANTES"; obs_red; adm "ping -c 10 $DESTINO"
  fase "DURANTE (generar_trafico_red.sh $DESTINO 40 s, 1 paquete/s)"
  lanza alberto "$T/generar_trafico_red.sh $DESTINO 40 1" /tmp/p4_red.out
  sleep 8; obs_red; adm "ping -c 10 $DESTINO"
  termina /tmp/p4_red.out
  fase "DESPUES"; obs_red
  printf "${AM}    ss -tuna lista TCP/UDP y no muestra ICMP; los paquetes ICMP se ven en los contadores de ip -s link${R}\n"
  pausa
}

obs_disco() { adm "df -h; du -sh /tmp/aurora6-* 2>/dev/null; $TOP"; }
p2c() { titulo "2) Miembro C (javier): carga de disco/E-S"
  fase "ANTES"; obs_disco; adm 'findmnt -T /tmp -o TARGET,SOURCE,FSTYPE'
  fase "DURANTE (generar_carga_disco.sh 128 MiB en 40 s)"
  lanza javier "$T/generar_carga_disco.sh 128 40" /tmp/p4_disco.out
  sleep 15; obs_disco
  termina /tmp/p4_disco.out
  fase "DESPUES (los ficheros se conservan para medir)"
  obs_disco; adm 'ls -lh /tmp/aurora6-disco-*/'
  printf "${AM}    Ficheros temporales: aurora6-disco-*/datos.bin y LEEME.txt (propietario javier). Se retiran con la opcion limpiar${R}\n"
  pausa
}
p2() { p2a; p2b; p2c; }

p3() { titulo "3) Supervision de logs (con sudo: director no esta en adm ni systemd-journal)"
  adm "journalctl --since '15 minutes ago' --no-pager | grep -iE 'aurora6|CRON|sshd|systemd\\[1\\]' | tail -25"
  adm "journalctl -t aurora6-p4 --since '30 minutes ago' --no-pager | tail -20"
  adm 'journalctl -p warning -b --no-pager | tail -15'
  adm "journalctl -u ssh --since '15 minutes ago' --no-pager | tail -10"
  pausa
}

p4() { titulo "4) Automatizacion con cron (cada minuto, temporal)"
  preparar
  fase "Ejecucion manual previa de cada script"
  adm "$T/status_cpu.sh; tail -4 $L/status_cpu.log"
  adm "$T/status_red.sh; tail -6 $L/status_red.log"
  adm "$T/status_disco.sh; tail -6 $L/status_disco.log"
  for n in cpu red disco; do
    fase "Miembro $(case $n in cpu) echo A;; red) echo B;; disco) echo C;; esac): status_$n.sh cada minuto"
    printf '# ASSIO P4 - tarea temporal de %s (se retira al terminar)\nSHELL=/bin/bash\nPATH=/usr/sbin:/usr/bin:/sbin:/bin\nMAILTO=""\n* * * * * root %s/status_%s.sh >> %s/cron_%s.error.log 2>&1\n' "$n" "$T" "$n" "$L" "$n" | sudo tee "$CRON" >/dev/null
    adm "chown root:root $CRON; chmod 644 $CRON; stat -c '%U:%G %a %n' $CRON; cat $CRON; systemctl is-active cron"
    printf "${AM}    Esperando %s s (al menos tres cambios de minuto)...${R}\n" "$ESPERA_CRON"; sleep "$ESPERA_CRON"
    adm "grep -c '^===' $L/status_$n.log; grep '^===' $L/status_$n.log | tail -5; ls -l $L; journalctl -u cron --since '5 minutes ago' --no-pager | tail -5"
    adm "rm -f $CRON; ls /etc/cron.d"
  done
  printf "${AM}    Los logs se conservan como evidencia. Parar cron = retirar /etc/cron.d/aurora6-p4${R}\n"
  pausa
}

estado_mant() { adm "du -sh /var/log; du -sh /var/cache/apt/archives; journalctl --disk-usage; df -h /"; }
p5() { titulo "5) Mantenimiento del sistema y liberacion de espacio"
  fase "ANTES"; estado_mant
  fase "apt autoremove y apt clean (con -y para no esperar confirmacion)"
  adm 'apt autoremove -y'
  adm 'apt clean'
  fase "DESPUES"; estado_mant
  pausa
}

limpiar() { titulo "Limpieza: tarea de cron y ficheros temporales de disco (los logs se conservan)"
  adm "rm -f $CRON"
  adm "for d in /tmp/aurora6-disco-*; do [ -d \"\$d\" ] && rm -f -- \"\$d/datos.bin\" \"\$d/LEEME.txt\" && rmdir -- \"\$d\"; done; ls -d /tmp/aurora6-* 2>/dev/null || echo 'sin ficheros temporales'"
  rm -f /tmp/p4_cpu.out /tmp/p4_red.out /tmp/p4_disco.out
}

[ "${P4_SOURCE_ONLY:-}" = 1 ] && return 0 2>/dev/null
sudo -v || exit 1
case "${1:-todo}" in
  preparar) preparar;; 1) p1;; 2) p2;; 2a) p2a;; 2b) p2b;; 2c) p2c;; 3) p3;; 4) p4;; 5) p5;; limpiar) limpiar;;
  todo) clear; preparar; pausa; p1; p2; p3; p4; p5;;
  *) echo "Uso: bash $0 [preparar|1|2|2a|2b|2c|3|4|5|limpiar|todo]"; exit 2;;
esac
