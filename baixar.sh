#!/usr/bin/env bash
# =============================================================================
# baixar.sh — Baixar o OpenCode Infinite (SEM login, SEM senha)
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
# =============================================================================

set -euo pipefail

REPO_URL="https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git"
PASTA="OPENCODE-INFINITY-TERMUX"

echo "============================================================"
echo "  Baixando OpenCode Infinite (sem login, sem senha)"
echo "============================================================"
echo ""

if [ -d "$PASTA" ]; then
  echo "A pasta $PASTA ja existe. Atualizando..."
  cd "$PASTA"
  git pull
else
  echo "Clonando repositorio publico..."
  git clone "$REPO_URL"
  cd "$PASTA"
fi

echo ""
echo "============================================================"
echo "  Download concluido!"
echo "============================================================"
echo ""
echo "Proximos passos:"
echo "  chmod +x install-termux.sh setup-termux.sh app/opencode-infinite.sh ctl-infinite.sh"
echo "  ./install-termux.sh"
echo "  ./setup-termux.sh"
echo "  ./ctl-infinite.sh start"
echo ""
echo "Nenhum login ou senha foi necessario para baixar."
echo "Apenas o dono do repositorio precisa de token para enviar atualizacoes."
echo ""
echo "Creditos: DJ M.S.N."
