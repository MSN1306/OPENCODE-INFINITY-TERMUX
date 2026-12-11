#!/usr/bin/env bash
# =============================================================================
# push-para-github.sh — Envia o OpenCode Infinite para o seu GitHub
# Creditos: Desenvolvido e adaptado por DJ M.S.N.
# =============================================================================

set -euo pipefail

REPO_DIR="/storage/emulated/0/OPENCODE INFINITY TERMUX BY DJ M.S.N/OPENCODE INFINITY TERMUX"
REMOTE_URL="https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git"

echo "============================================================"
echo "  Enviando OpenCode Infinite para o GitHub"
echo "============================================================"
echo ""

cd "$REPO_DIR" || {
  echo "ERRO: Nao foi possivel acessar a pasta do repositorio."
  exit 1
}

# Verificar se o git esta configurado
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "ERRO: Esta nao e uma pasta do Git."
  exit 1
fi

# Adicionar remote se nao existir
if ! git remote get-url origin >/dev/null 2>&1; then
  echo "[1/4] Adicionando remote origin..."
  git remote add origin "$REMOTE_URL"
else
  echo "[1/4] Remote origin ja existe, atualizando URL..."
  git remote set-url origin "$REMOTE_URL"
fi

# Garantir branch main
echo "[2/4] Garantindo branch main..."
git branch -M main

# Adicionar e commitar eventuais alteracoes pendentes
echo "[3/4] Verificando alteracoes pendentes..."
git add -A
if git diff --cached --quiet; then
  echo "   Nenhuma alteracao nova para commitar."
else
  git -c user.email="djmsn@termux.local" -c user.name="DJ M.S.N." commit -m "atualizacao antes de enviar para o GitHub"
fi

# Fazer push
echo "[4/4] Enviando para o GitHub..."
echo ""
echo "   Se pedir usuario, digite: MSN1306"
echo "   Se pedir senha, cole seu Personal Access Token (PAT)"
echo "   (Nao e a senha da conta do GitHub)"
echo ""

git push -u origin main

echo ""
echo "============================================================"
echo "  CONCLUIDO!"
echo "============================================================"
echo ""
echo "Acesse: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX"
echo ""
