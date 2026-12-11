#!/data/data/com.termux/files/usr/bin/bash
# =============================================================================
# atualizar-github.sh — Baixa alterações do GitHub e envia as locais
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
# =============================================================================

set -euo pipefail

REPO="/storage/emulated/0/OPENCODE INFINITY TERMUX BY DJ M.S.N/OPENCODE INFINITY TERMUX"

cd "$REPO" || {
  echo "ERRO: Nao foi possivel acessar a pasta do repositorio."
  exit 1
}

git config --global --add safe.directory "$REPO" 2>/dev/null || true

echo "============================================================"
echo "  Atualizando repositorio antes de enviar"
echo "============================================================"
echo ""

echo "[1/2] Baixando alteracoes do GitHub (git pull)..."
git pull --rebase origin main

echo ""
echo "[2/2] Enviando alteracoes locais para o GitHub (git push)..."
echo ""
echo "Se pedir usuario digite: MSN1306"
echo "Se pedir senha cole o TOKEN (nao a senha da conta)"
echo ""

git push -u origin main

echo ""
echo "============================================================"
echo "  CONCLUIDO!"
echo "============================================================"
echo ""
echo "Acesse: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX"
