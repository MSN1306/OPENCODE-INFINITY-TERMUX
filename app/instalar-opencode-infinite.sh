#!/data/data/com.termux/files/usr/bin/bash
# =============================================================================
# instalar-opencode-infinite.sh — UMA SÓ INSTALAÇÃO para o OpenCode Infinite
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
#
# O que faz (tudo automatico):
#   1. Atualiza pacotes do Termux
#   2. Instala dependencias (git curl wget jq xdg-user-dirs tor privoxy nodejs-lts)
#   3. Instala o OpenCode via opencode-bionic (funciona no Android)
#   4. Baixa/atualiza o repositorio do GitHub (MSN1306/OPENCODE-INFINITY-TERMUX)
#   5. Corrige permissoes (chmod +x) de todos os scripts
#   6. Roda o setup-termux.sh
#   7. Desativa prompts de atualizacao via npm (evita loop no Android)
#   8. Inicia o OpenCode em BACKGROUND (sem abrir o TUI/tela do launcher)
#
# Uso: copie e cole este comando no Termux:
#   curl -fsSL https://raw.githubusercontent.com/MSN1306/OPENCODE-INFINITY-TERMUX/main/app/instalar-opencode-infinite.sh | bash
# =============================================================================
set -euo pipefail

echo "============================================================"
echo "  Instalacao UNICA — OpenCode Infinite no Termux"
echo "  Creditos: DJ M.S.N."
echo "============================================================"
echo ""

# ------------------------------------------------------------- 1. Atualizar pacotes
echo "[1/7] Atualizando pacotes do Termux..."
pkg update -y && pkg upgrade -y

# ------------------------------------------------------------- 2. Dependencias
echo "[2/7] Instalando dependencias..."
pkg install -y git curl wget jq xdg-user-dirs tor privoxy nodejs-lts openssl

# ------------------------------------------------------------- 3. OpenCode (opencode-bionic, funciona no Android)
echo "[3/7] Instalando OpenCode (metodo que funciona no Android)..."
if command -v opencode >/dev/null 2>&1; then
  echo "   OpenCode ja instalado: $(command -v opencode)"
else
  curl -fsSL https://raw.githubusercontent.com/bd-loser/opencode-bionic/main/repo-setup.sh | bash
  if command -v opencode >/dev/null 2>&1; then
    echo "   OpenCode instalado: $(command -v opencode)"
  else
    echo "ERRO: nao consegui instalar o OpenCode. Tente rodar o repo-setup manualmente."
    exit 1
  fi
fi

# ------------------------------------------------------------- 4. Baixar/atualizar repositorio
echo "[4/7] Baixando/atualizando o repositorio do GitHub..."
cd "$HOME" || exit 1
REPO_DIR="$HOME/OPENCODE-INFINITY-TERMUX"

if [ -d "$REPO_DIR" ]; then
  cd "$REPO_DIR"
  git config --global --add safe.directory "$REPO_DIR" 2>/dev/null || true
  # atualiza sem apagar a pasta (apagar quebra o shell que esta dentro dela)
  git fetch origin main 2>/dev/null && git reset --hard origin/main 2>/dev/null || \
    { echo "AVISO: nao consegui atualizar; seguindo com a copia local."; }
else
  git clone https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git "$REPO_DIR"
  cd "$REPO_DIR"
fi

# ------------------------------------------------------------- 4b. Instalar comandos opencodeinf/opencodeoc
echo "[4b] Instalando comandos opencodeinf/opencodeoc..."
bash "$REPO_DIR/app/opencode-infinite.sh" --install >/dev/null 2>&1 || \
  echo "AVISO: --install falhou; os comandos podem nao existir."
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH";;
esac

# ------------------------------------------------------------- 5. Permissoes
echo "[5/7] Ajustando permissoes de execucao..."
chmod +x "$REPO_DIR/app/opencode-infinite.sh" "$REPO_DIR/app/opencode-infinite-bg.sh" \
         "$REPO_DIR/ctl-infinite.sh" "$REPO_DIR/install-termux.sh" \
         "$REPO_DIR/setup-termux.sh" "$REPO_DIR/baixar.sh" 2>/dev/null || true

# ------------------------------------------------------------- 6. Setup do Termux
echo "[6/7] Rodando o setup do Termux..."
bash "$REPO_DIR/setup-termux.sh" 2>/dev/null || true

# ------------------------------------------------------------- 7. Desativar prompts de atualizacao via npm (evita loop)
echo "[7/7] Configurando para nao travar em loops de atualizacao via npm..."
CONFIG="$REPO_DIR/config.env"
if [ -f "$CONFIG" ]; then
  if grep -q '^UPDATE_ASK=' "$CONFIG"; then
    sed -i 's/^UPDATE_ASK=.*/UPDATE_ASK=never/' "$CONFIG"
  else
    echo 'UPDATE_ASK=never' >> "$CONFIG"
  fi
else
  cp "$REPO_DIR/config.env.example" "$CONFIG" 2>/dev/null || true
  sed -i 's/^UPDATE_ASK=.*/UPDATE_ASK=never/' "$CONFIG" 2>/dev/null || true
fi

# ------------------------------------------------------------- 8. Iniciar background
echo ""
echo "============================================================"
echo "  INICIANDO O OpenCode Infinite EM BACKGROUND"
echo "============================================================"
echo ""

# Inicia Tor + Privoxy primeiro (para IP rotacionado)
bash "$REPO_DIR/ctl-infinite.sh" start >/dev/null 2>&1 || true

# Inicia o OpenCode em background (sem TUI)
bash "$REPO_DIR/app/opencode-infinite-bg.sh" start

echo ""
echo "============================================================"
echo "  INSTALACAO CONCLUIDA!"
echo "============================================================"
echo ""
echo "Comandos uteis:"
echo "  Ver status:   cd ~/OPENCODE-INFINITY-TERMUX && ./app/opencode-infinite-bg.sh status"
echo "  Ver IP:       cd ~/OPENCODE-INFINITY-TERMUX && ./app/opencode-infinite-bg.sh ip"
echo "  Reiniciar so o servidor OpenCode: ./app/opencode-infinite-bg.sh restart"
echo "  Parar:        ./app/opencode-infinite-bg.sh stop"
echo "  Rotator (Tor): ./ctl-infinite.sh {start|stop|restart|status|ip}"
echo ""
echo "O OpenCode esta rodando em background, sem abrir a tela do launcher."
echo "Log: ~/.config/opencode-infinite/bg.log"
echo ""
