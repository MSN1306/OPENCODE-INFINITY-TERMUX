#!/data/data/com.termux/files/usr/bin/bash
# DJ M.S.N. FREE AI ROTATOR + OPENCODE INFINITE IP ROTATION
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
# Integra o rotator DJMSN com a rotação de IP do OpenCode Infinite (Tor/WARP).
#
# Como funciona:
#   - Tor + Privoxy ja rodam graças ao OpenCode Infinite (9050 SOCKS / 8118 HTTP)
#   - Este script inicia o rotator com HTTP_PROXY/HTTPS_PROXY -> chamadas de IA saem com IP do Tor
#   - monitora o log do rotator por linhas de "limit" e faz rotate-ip automaticamente
#   - watchdog tambem roda com proxy para nao quebrar a rota em restart
#
# Uso:
#   ./ctl-infinite.sh start          inicia rotator com proxy Tor (IP rotacionado)
#   ./ctl-infinite.sh stop           para rotator + watchdog
#   ./ctl-infinite.sh restart        reinicia rotator (mesma rota)
#   ./ctl-infinite.sh rotate-ip      pede novo IP ao Tor + reinicia rotator
#   ./ctl-infinite.sh status         mostra se esta online e qual o IP
#   ./ctl-infinite.sh ip             mostra o IP de saida atual
#   ./ctl-infinite.sh watchdog start [s]  inicia watchdog com proxy
#   ./ctl-infinite.sh watchdog stop       para watchdog

set -u

DIR="$(cd "$(dirname "$0")" && pwd -P)"
PORT="${DJMSN_PORT:-20128}"
PIDFILE="$DIR/gateway.pid"
LOG="${DJMSN_LOG:-$DIR/logs/gateway.log}"
WLOG="$DIR/logs/watchdog.log"
PROXY_PORT=8118
SOCKS_PORT=9050
TOR_DATA_DIR="$HOME/.config/opencode-infinite/tor"
TOR_LOG="$HOME/.config/opencode-infinite/tor.log"
ROTATOR_CONFIG="$DIR/providers.json"
MAX_LOG_TAIL_MB=5

mkdir -p "$(dirname "$LOG")" "$TOR_DATA_DIR"

# ------------------------------------------------------------- helpers

is_up() { curl -s -m 2 "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; }

show_ip() {
  local ip
  ip=$(curl -s -m 10 -x "http://127.0.0.1:$PROXY_PORT" https://api.ipify.org 2>/dev/null || echo "?")
  echo "$ip"
}

ip_direct() {
  curl -s -m 10 https://api.ipify.org 2>/dev/null || echo "?"
}

# ------------------------------------------------------------- Tor / Privoxy

ensure_tor() {
  if pgrep -x tor >/dev/null 2>&1; then
    return 0
  fi
  echo "iniciando tor..."
  tor --SocksPort "127.0.0.1:$SOCKS_PORT" \
      --ControlPort "127.0.0.1:9051" \
      --HashedControlPassword "" \
      --DataDirectory "$TOR_DATA_DIR" \
      --Log "notice file $TOR_LOG" \
      --pidfile "$HOME/.config/opencode-infinite/tor.pid" \
      --runasdaemon 1 >/dev/null 2>&1 &
  local i
  for i in $(seq 1 30); do
    if pgrep -x tor >/dev/null 2>&1; then return 0; fi
    sleep 0.5
  done
  echo "AVISO: tor pode nao ter iniciado"
  return 1
}

ensure_privoxy() {
  if pgrep -x privoxy >/dev/null 2>&1; then
    return 0
  fi
  echo "iniciando privoxy..."
  mkdir -p "$HOME/.config/opencode-infinite"
  cat > "$HOME/.config/opencode-infinite/privoxy.conf" <<EOF
listen-address 127.0.0.1:$PROXY_PORT
forward-socks5t / 127.0.0.1:$SOCKS_PORT .
EOF
  privoxy --no-daemon "$HOME/.config/opencode-infinite/privoxy.conf" \
    --pidfile "$HOME/.config/opencode-infinite/privoxy.pid" >/dev/null 2>&1 &
  local i
  for i in $(seq 1 15); do
    if pgrep -x privoxy >/dev/null 2>&1; then return 0; fi
    sleep 0.5
  done
  echo "AVISO: privoxy pode nao ter iniciado"
  return 1
}

rotate_tor_ip() {
  echo "solicitando novo IP ao Tor (NEWNYM)..."
  if command -v ncat >/dev/null 2>&1 || command -v nc >/dev/null 2>&1; then
    local cmd="$(command -v ncat || command -v nc)"
    if printf 'AUTHENTICATE ""\r\nSIGNAL NEWNYM\r\nQUIT\r\n' | $cmd -q 2 127.0.0.1 9051 >/dev/null 2>&1; then
      echo "IP rotacionado via NEWNYM"
      return 0
    fi
  fi
  echo "NEWNYM nao disponível. Reiniciando Tor para novo IP..."
  restart_tor
}

restart_tor() {
  pkill -x tor 2>/dev/null || true
  sleep 2
  rm -f "$HOME/.config/opencode-infinite/tor.pid"
  tor --SocksPort "127.0.0.1:$SOCKS_PORT" \
      --ControlPort "127.0.0.1:9051" \
      --HashedControlPassword "" \
      --DataDirectory "$TOR_DATA_DIR" \
      --Log "notice file $TOR_LOG" \
      --pidfile "$HOME/.config/opencode-infinite/tor.pid" \
      --runasdaemon 1 >/dev/null 2>&1 &
  local i
  for i in $(seq 1 30); do
    if pgrep -x tor >/dev/null 2>&1; then echo "Tor reiniciado com novo IP"; return 0; fi
    sleep 0.5
  done
  echo "AVISO: Tor pode nao ter reiniciado"
  return 1
}

# ------------------------------------------------------------- Rotator (com proxy)

start_rotator() {
  ensure_tor || return 1
  ensure_privoxy || return 1

  if is_up; then
    echo "rotator ja rodando na porta $PORT"
    return 0
  fi

  export HTTP_PROXY="http://127.0.0.1:$PROXY_PORT"
  export HTTPS_PROXY="http://127.0.0.1:$PROXY_PORT"
  export NO_PROXY="127.0.0.1,localhost,::1"

  echo "iniciando rotator com proxy Tor ($PROXY_PORT)..."
  DJMSN_LOG="$LOG" DJMSN_PORT="$PORT" \
    HTTP_PROXY="$HTTP_PROXY" HTTPS_PROXY="$HTTPS_PROXY" NO_PROXY="$NO_PROXY" \
    bash "$DIR/ctl.sh" start >> "$LOG" 2>&1

  local i
  for i in $(seq 1 25); do
    if is_up; then
      echo "rotator online com rotacao de IP (proxy: $PROXY_PORT, IP: $(show_ip))"
      return 0
    fi
    sleep 0.4
  done
  echo "ERRO: rotator nao subiu. Veja o log: $LOG"
  return 1
}

stop_rotator() {
  bash "$DIR/ctl.sh" stop >> "$LOG" 2>&1 || true
  echo "rotator parado"
}

restart_rotator() {
  stop_rotator
  sleep 2
  start_rotator
}

# ------------------------------------------------------------- Watchdog (com proxy)

watchdog_start() {
  local interval="${1:-60}"
  if bash "$DIR/watchdog.sh" "$interval" >> "$WLOG" 2>&1 & then
    echo $! > "$DIR/watchdog.pid"
    echo "watchdog iniciado (pid $!, intervalo ${interval}s)"
  fi
}

watchdog_stop() {
  local pid p i
  pid="$(cat "$DIR/watchdog.pid" 2>/dev/null || true)"
  if [ -n "${pid:-}" ] && kill -0 "$pid" 2>/dev/null; then kill "$pid" 2>/dev/null; fi
  rm -f "$DIR/watchdog.pid"
  for i in $(seq 1 20); do
    [ -z "$(pgrep -f 'watchdog\.sh')" ] && break
    sleep 0.1
  done
  echo "watchdog parado"
}

# ------------------------------------------------------------- Monitoramento de limite

# Lê o log do rotator procurando linhas de limite (quota/rate/429/etc.).
# Quando encontra, faz rotate-ip + restart automatico.
monitor_limit() {
  local pos=0 f size line hit
  mkdir -p "$(dirname "$LOG")"

  # posicao inicial = fim do log atual
  if [ -f "$LOG" ]; then
    pos=$(stat -c%s "$LOG" 2>/dev/null || echo 0)
  fi

  while sleep 3; do
    [ -f "$LOG" ] || continue
    size=$(stat -c%s "$LOG" 2>/dev/null || echo 0)
    if [ "$size" -gt "$pos" ]; then
      line=$(tail -c +$((pos + 1)) "$LOG" 2>/dev/null || true)
      pos=$size

      if printf '%s' "$line" | grep -Eiq \
        'usage limit|out of usage|insufficient credits|payment required|' \
        'rate limit|rate_limit_exceeded|too many requests|HTTP 429|429|' \
        'ip (is )?blocked|blocked ip|403.*region|region.*403|' \
        'quota.*exceeded|quota exhausted|free usage'; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') limite detectado no log do rotator, fazendo rotate-ip..." >> "$LOG"
        rotate_tor_ip
        sleep 3
        restart_rotator
      fi
    fi
  done
}

MONITOR_PIDFILE="$DIR/monitor.pid"

monitor_start() {
  if [ -f "$MONITOR_PIDFILE" ] && kill -0 "$(cat "$MONITOR_PIDFILE" 2>/dev/null)" 2>/dev/null; then
    echo "monitor ja rodando"
    return 0
  fi
  monitor_limit >> "$WLOG" 2>&1 &
  echo $! > "$MONITOR_PIDFILE"
  echo "monitor de limite iniciado (pid $!)"
}

monitor_stop() {
  local pid
  pid="$(cat "$MONITOR_PIDFILE" 2>/dev/null || true)"
  if [ -n "${pid:-}" ]; then kill "$pid" 2>/dev/null || true; fi
  rm -f "$MONITOR_PIDFILE"
  echo "monitor parado"
}

# ------------------------------------------------------------- Principal

status() {
  if is_up; then
    echo "rotator: ONLINE na porta $PORT"
    echo "proxy: HTTP_PROXY=http://127.0.0.1:$PROXY_PORT"
    echo "IP de saida (via proxy): $(show_ip)"
    echo "IP direto (sem proxy): $(ip_direct)"
    [ -f "$MONITOR_PIDFILE" ] && kill -0 "$(cat "$MONITOR_PIDFILE" 2>/dev/null)" 2>/dev/null && echo "monitor: ATIVO" || echo "monitor: INATIVO"
    [ -f "$DIR/watchdog.pid" ] && kill -0 "$(cat "$DIR/watchdog.pid" 2>/dev/null)" 2>/dev/null && echo "watchdog: ATIVO" || echo "watchdog: INATIVO"
  else
    echo "rotator: OFFLINE"
  fi
}

case "${1:-}" in
  start)        start_rotator ;;
  stop)         stop_rotator ;;
  restart)      restart_rotator ;;
  rotate-ip)    rotate_tor_ip; sleep 3; restart_rotator ;;
  status)       status ;;
  ip)           echo "$(show_ip)" ;;
  watchdog)
    case "${2:-}" in
      start)   watchdog_start "${3:-60}" ;;
      stop)    watchdog_stop ;;
      *)       echo "Uso: $0 watchdog {start|stop} [interval]" ;;
    esac
    ;;
  monitor)
    case "${2:-}" in
      start)   monitor_start ;;
      stop)    monitor_stop ;;
      *)       echo "Uso: $0 monitor {start|stop}" ;;
    esac
    ;;
  *)
    echo "Uso: $0 {start|stop|restart|rotate-ip|status|ip|watchdog|monitor}"
    echo ""
    echo "  start         inicia rotator com proxy Tor (IP rotacionado)"
    echo "  stop          para o rotator"
    echo "  restart       reinicia o rotator"
    echo "  rotate-ip     pede novo IP ao Tor e reinicia o rotator"
    echo "  status        mostra status detalhado (IP, proxy, monitor, watchdog)"
    echo "  ip            mostra apenas o IP de saida atual"
    echo "  watchdog      inicia/para o watchdog com proxy"
    echo "  monitor       inicia/para o monitor automatico de limite"
    ;;
esac
