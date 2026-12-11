#!/usr/bin/env bash
# =============================================================================
# opencode-infinite-bg.sh — OpenCode Infinite em modo servidor/background
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
#
# Roda o OpenCode no terminal em background (sem abrir o TUI do launcher).
# Comandos:
#   start     inicia o OpenCode em background (setsid, sem tela)
#   stop      para o OpenCode deste background
#   restart   para e inicia so o servidor OpenCode (nao fecha o launcher)
#   status    mostra se esta online e qual o IP
#   ip        mostra apenas o IP de saida atual
# =============================================================================

set -u

DIR="$(cd "$(dirname "$0")" && pwd -P)"
SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_SH="$SELF_DIR/opencode-infinite.sh"

STATE_DIR="${OCI_STATE:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode-infinite}"
LOG="$STATE_DIR/bg.log"
PIDFILE="$STATE_DIR/bg.pid"
FOLDER_FILE="$STATE_DIR/bg.folder"

mkdir -p "$STATE_DIR"

# ------------------------------------------------------------- helpers

is_up() {
  # considera "up" se o PID do bg esta vivo
  local pid
  pid="$(cat "$PIDFILE" 2>/dev/null || true)"
  [ -n "${pid:-}" ] && kill -0 "$pid" 2>/dev/null
}

current_ip() {
  curl -s -m 10 -x "http://127.0.0.1:8118" https://api.ipify.org 2>/dev/null || \
  curl -s -m 10 https://api.ipify.org 2>/dev/null || echo "?"
}

load_cfg() {
  [ -f "$STATE_DIR/config.env" ] && . "$STATE_DIR/config.env" 2>/dev/null || true
}

# ------------------------------------------------------------- start

cmd_start() {
  local folder preset egress
  load_cfg

  # ja rodando?
  if is_up; then
    echo "OpenCode Infinite ja esta rodando em background (pid $(cat "$PIDFILE"))"
    echo "IP: $(current_ip)"
    return 0
  fi

  # pega a ultima pasta usada ou a atual
  if [ -f "$FOLDER_FILE" ]; then
    folder="$(cat "$FOLDER_FILE")"
  else
    folder="$PWD"
  fi
  [ -d "$folder" ] || folder="$PWD"

  # egress: usa o default do config.env ou TOR
  egress="${OC_EGRESS_DEFAULT:-TOR}"

  echo "Iniciando OpenCode Infinite em background..."
  echo "  Pasta: $folder"
  echo "  Egress: $egress"
  echo "  Log: $LOG"

  # inicia em background com setsid, sem TUI (sem home/main_menu)
  # cd na pasta alvo para que $PWD seja a pasta do OpenCode
  # --preset TOR executa direto o opencode na rota e sai; --quiet evita prompts
  local orig_dir="$PWD"
  cd "$folder"
  setsid bash "$APP_SH" --quiet --preset "$egress" --here --same-ip \
    >> "$LOG" 2>&1 &
  local bgpid=$!
  cd "$orig_dir" 2>/dev/null || true
  echo $bgpid > "$PIDFILE"
  echo "$folder" > "$FOLDER_FILE"

  # aguarda subir (tenta ate 30s)
  local i
  for i in $(seq 1 60); do
    if is_up; then
      echo "OpenCode Infinite online em background (pid $bgpid)"
      echo "IP: $(current_ip)"
      return 0
    fi
    sleep 0.5
  done

  echo "AVISO: nao confirmou subida. Veja o log: $LOG"
  return 1
}

# ------------------------------------------------------------- stop

cmd_stop() {
  local pid
  pid="$(cat "$PIDFILE" 2>/dev/null || true)"
  if [ -n "${pid:-}" ] && kill -0 "$pid" 2>/dev/null; then
    echo "Parando OpenCode Infinite (pid $pid)..."
    kill "$pid" 2>/dev/null || true
    local i
    for i in $(seq 1 20); do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.2
    done
    if kill -0 "$pid" 2>/dev/null; then
      kill -9 "$pid" 2>/dev/null || true
      echo "Forcado a parar (pid $pid)."
    else
      echo "OpenCode Infinite parado."
    fi
  else
    echo "OpenCode Infinite nao esta rodando em background."
  fi
  rm -f "$PIDFILE"
}

# ------------------------------------------------------------- restart

cmd_restart() {
  echo "Reiniciando apenas o servidor OpenCode (nao fecha o launcher)..."
  cmd_stop
  sleep 2
  cmd_start
}

# ------------------------------------------------------------- status

cmd_status() {
  if is_up; then
    echo "OpenCode Infinite: ONLINE (background, pid $(cat "$PIDFILE"))"
    echo "  IP de saida: $(current_ip)"
    echo "  Log: $LOG"
  else
    echo "OpenCode Infinite: OFFLINE (background nao esta rodando)"
  fi
}

# ------------------------------------------------------------- ip

cmd_ip() {
  echo "$(current_ip)"
}

# ------------------------------------------------------------- principal

case "${1:-}" in
  start)   cmd_start ;;
  stop)    cmd_stop ;;
  restart) cmd_restart ;;
  status)  cmd_status ;;
  ip)      cmd_ip ;;
  *)
    echo "Uso: $0 {start|stop|restart|status|ip}"
    echo ""
    echo "  start    inicia o OpenCode em background (sem TUI, sem tela)"
    echo "  stop     para o OpenCode deste background"
    echo "  restart  so reinicia o servidor OpenCode (nao fecha tudo)"
    echo "  status   mostra se esta online e o IP"
    echo "  ip       mostra apenas o IP de saida atual"
    echo ""
    echo "Exemplo: ./app/opencode-infinite-bg.sh start"
    ;;
esac
