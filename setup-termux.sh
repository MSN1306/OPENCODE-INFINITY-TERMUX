#!/usr/bin/env bash
# =============================================================================
# setup-termux.sh — Adaptação automática do OpenCode Infinite ao Termux + OpenCode
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
#
# Este script adapta o OpenCode Infinite para funcionar no seu Termux:
#   - Detecta o binário opencode no PATH
#   - Gera/ajusta config.env a partir do config.env.example
#   - Define caminhos absolutos do Termux (OC_REAL, OC_LINK)
#   - Ajusta portas do Tor/Privoxy (9050 / 8118)
#   - Testa se Tor e Privoxy respondem
#   - Confirma que o OpenCode enxerga o proxy HTTP 127.0.0.1:8118
#
# Rode sempre que mudar de dispositivo ou reinstalar o Termux.
# =============================================================================
set -uo pipefail

RED=$'\e[31m'; GRN=$'\e[32m'; YEL=$'\e[33m'; CYA=$'\e[36m'; RST=$'\e[0m'

echo "============================================================"
echo "  OpenCode Infinite — Setup Termux (adaptação automática)"
echo "============================================================"

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO_DIR"

# --- Detectar opencode ---
OC_REAL="$(command -v opencode 2>/dev/null || echo "")"
if [ -z "$OC_REAL" ]; then
  echo "${RED}ERRO:${RST} opencode não encontrado no PATH."
  echo "   Instale primeiro: ./install-termux.sh   ou   npm install -g @opencode/opencode"
  exit 1
fi
echo "${GRN}✓${RST} OpenCode detectado: $OC_REAL"

# --- Detectar tor e privoxy ---
TOR_BIN="$(command -v tor 2>/dev/null || echo "")"
PRIVOXY_BIN="$(command -v privoxy 2>/dev/null || echo "")"
[ -n "$TOR_BIN" ] && echo "${GRN}✓${RST} Tor detectado: $TOR_BIN" || echo "${YEL}!${RST} Tor não encontrado (instale com: pkg install tor)"
[ -n "$PRIVOXY_BIN" ] && echo "${GRN}✓${RST} Privoxy detectado: $PRIVOXY_BIN" || echo "${YEL}!${RST} Privoxy não encontrado (instale com: pkg install privoxy)"

# --- Gerar config.env a partir do exemplo se não existir ---
if [ ! -f config.env ]; then
  cp config.env.example config.env
  echo "${GRN}✓${RST} config.env criado a partir do config.env.example"
else
  echo "${YEL}•${RST} config.env já existente (será atualizado apenas nos caminhos)"
fi

# --- Ajustar caminhos no config.env ---
sed -i "s|^OC_REAL=.*|OC_REAL=$OC_REAL|" config.env
sed -i "s|^TOR_SOCKS_PORT=.*|TOR_SOCKS_PORT=9050|" config.env
sed -i "s|^TOR_HTTP_PORT=.*|TOR_HTTP_PORT=8118|" config.env
sed -i "s|^TOR_AUTO_INSTALL=.*|TOR_AUTO_INSTALL=1|" config.env
sed -i "s|^WATCH=.*|WATCH=1|" config.env
sed -i "s|^SETUP_DONE=.*|SETUP_DONE=1|" config.env

echo "${GRN}✓${RST} Caminhos gravados em config.env (OC_REAL=$OC_REAL, TOR 9050, HTTP 8118)"

# --- Tornar scripts executáveis ---
chmod +x app/opencode-infinite.sh ctl-infinite.sh setup-termux.sh install-termux.sh 2>/dev/null || true
echo "${GRN}✓${RST} Permissões ajustadas"

# --- Testar se Privoxy sobe na porta 8118 (se tor+privoxy instalados) ---
if [ -n "$TOR_BIN" ] && [ -n "$PRIVOXY_BIN" ]; then
  echo ""
  echo "--- Teste rápido do Tor + Privoxy ---"
  # Inicia tor se não estiver rodando
  if ! pgrep -x tor >/dev/null 2>&1; then
    tor --defaults-torrc /data/data/com.termux/files/home/.config/opencode-infinite/tor 2>/dev/null &
    sleep 2
  fi
  if ! pgrep -x privoxy >/dev/null 2>&1; then
    privoxy /data/data/com.termux/files/home/.config/opencode-infinite/privoxy.conf 2>/dev/null &
    sleep 2
  fi

  if curl -s --max-time 10 --socks5-hostname 127.0.0.1:9050 https://check.torproject.org >/dev/null 2>&1; then
    echo "${GRN}✓${RST} Tor SOCKS (9050) respondendo"
  else
    echo "${YEL}!${RST} Tor SOCKS (9050) não respondeu ainda (pode demorar a fazer bootstrap)"
  fi

  if curl -s --max-time 10 http://127.0.0.1:8118 >/dev/null 2>&1; then
    echo "${GRN}✓${RST} Privoxy HTTP (8118) respondendo"
  else
    echo "${YEL}!${RST} Privoxy HTTP (8118) não respondeu. Inicie com: ./ctl-infinite.sh start"
  fi
fi

# --- Resumo final ---
echo ""
echo "============================================================"
echo "  Setup concluído!"
echo "============================================================"
echo ""
echo "${CYA}Arquivos:${RST}"
echo "  - config.env        (editável — seus caminhos do Termux)"
echo "  - app/opencode-infinite.sh   (launcher principal)"
echo "  - ctl-infinite.sh            (controle do rotator Tor/Privoxy)"
echo ""
echo "${CYA}Próximos comandos:${RST}"
echo "  ./ctl-infinite.sh start   # inicia Tor + Privoxy + OpenCode com IP do Tor"
echo "  ./app/opencode-infinite.sh # launcher interativo (escolha TOR no egress)"
echo "  ./ctl-infinite.sh status  # mostra IP atual"
echo ""
echo "${YEL}Dica:${RST} Edite config.env para ajustar OC_EGRESS_DEFAULT=TOR se quiser iniciar direto com Tor."
echo ""
