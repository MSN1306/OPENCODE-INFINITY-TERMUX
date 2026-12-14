#!/usr/bin/env bash
# =============================================================================
# install-termux.sh — Instalação automática do OpenCode Infinite no Termux
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
# Roda uma vez no Termux (Android). Instala dependências, o OpenCode CLI
# e prepara o ambiente para o app/opencode-infinite.sh.
# =============================================================================
set -euo pipefail

echo "============================================================"
echo "  OpenCode Infinite — Instalador para Termux"
echo "============================================================"

# --- 1. Atualizar repositórios do Termux ---
echo "[1/6] Atualizando pacotes do Termux..."
pkg update -y && pkg upgrade -y

# --- 2. Instalar dependências ---
echo "[2/6] Instalando dependências (git curl wget jq xdg-user-dirs tor privoxy nodejs)..."
pkg install -y git curl wget jq xdg-user-dirs tor privoxy nodejs openssl

# --- 3. OpenCode CLI (já instalado no Termux; npm @opencode/cli não suporta Android) ---
echo "[3/6] Verificando OpenCode CLI..."
if command -v opencode >/dev/null 2>&1; then
  echo "   OpenCode já instalado: $(command -v opencode)"
else
  # Fallback: tentar binário existente em ~/.local/bin/opencode
  if command -v opencode >/dev/null 2>&1; then
    echo "   OpenCode já instalado: $(command -v opencode)"
  else
    echo "   Instalando OpenCode para Termux via bd-loser/opencode-bionic..."
    pkg update -y && pkg upgrade -y
    pkg install -y curl git nodejs-lts
    curl -fsSL https://raw.githubusercontent.com/bd-loser/opencode-bionic/main/repo-setup.sh | bash
    if command -v opencode >/dev/null 2>&1; then
      echo "   OpenCode instalado: $(command -v opencode)"
    else
      echo "AVISO: opencode não encontrado após instalação. Rode o repo-setup manualmente."
    fi
  fi
fi

# --- 4. Verificar binário opencode ---
OC_REAL="$(command -v opencode 2>/dev/null || echo "")"
if [ -z "$OC_REAL" ]; then
  echo "ERRO: opencode não encontrado no PATH após instalação."
  echo "   Instale manualmente pelo opencode-bionic:"
  echo "   curl -fsSL https://raw.githubusercontent.com/bd-loser/opencode-bionic/main/repo-setup.sh | bash"
  exit 1
fi
echo "   opencode em: $OC_REAL"

# --- 5. Criar symlink se não houver ---
if [ ! -L "$HOME/.local/bin/opencode" ] && [ ! -f "$HOME/.local/bin/opencode" ]; then
  mkdir -p "$HOME/.local/bin"
  ln -sf "$OC_REAL" "$HOME/.local/bin/opencode" 2>/dev/null || true
  echo "   Symlink criado: ~/.local/bin/opencode -> $OC_REAL"
fi

# --- 6. Ajustar permissões dos scripts da pasta ---
echo "[4/6] Ajustando permissões..."
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
chmod +x "$REPO_DIR/app/opencode-infinite.sh" 2>/dev/null || true
chmod +x "$REPO_DIR/ctl-infinite.sh" 2>/dev/null || true
chmod +x "$REPO_DIR/setup-termux.sh" 2>/dev/null || true

# --- 7. Copiar config.env se não existir ---
echo "[5/6] Preparando config.env..."
if [ ! -f "$REPO_DIR/config.env" ]; then
  cp "$REPO_DIR/config.env.example" "$REPO_DIR/config.env"
  echo "   config.env criado a partir do exemplo. Edite antes de usar."
else
  echo "   config.env já existente (mantido)."
fi

# --- 8. Ajustar OC_REAL no config.env (ajuda inicial) ---
echo "[6/6] Ajustando caminhos no config.env..."
if [ -f "$REPO_DIR/config.env" ]; then
  # Substituir OC_REAL se apontar para caminho genérico
  sed -i "s|^OC_REAL=.*|OC_REAL=$OC_REAL|" "$REPO_DIR/config.env"
  echo "   OC_REAL=$OC_REAL gravado em config.env"
fi

echo ""
echo "============================================================"
echo "  Instalação concluída!"
echo "============================================================"
echo ""
echo "Próximos passos:"
echo "  1. Edite $REPO_DIR/config.env (ajuste OC_REAL, OC_LINK, TOR_*, etc.)"
echo "  2. Rode: ./setup-termux.sh   (adaptação automática ao Termux)"
echo "  3. Rode: ./app/opencode-infinite.sh   (iniciar launcher)"
echo ""
echo "Para usar rotator com Tor/Privoxy:"
echo "  ./ctl-infinite.sh start"
echo ""
