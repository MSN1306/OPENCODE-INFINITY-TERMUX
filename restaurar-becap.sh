#!/data/data/com.termux/files/usr/bin/bash
# Restauracao — OpenCode Infinite + IP Rotator (becap 20261212-081359)
# Atualizado em 13/12/2026:
#   - mantem a mecanica do projeto: TOR + AUTO_ROTATE + soft_restart
#     com FALLBACK_DIRECT=1 (IP novo limitado -> tenta direto uma vez)
#   - NAO restaura o rotator legado (ctl-infinite.sh) nem inicia monitor externo
#   - .bashrc sem proxy global e sem auto-start
#   - .bash_profile carrega o .bashrc em shells de login
#   - instala dependencias que faltarem (curl, jq, xdg-user-dirs, tor, privoxy)
#     e roda "opencodeinf --install" para ajustar OC_REAL/comandos
# Uso: bash restaurar-becap.sh
set -u
BKP="$(cd "$(dirname "$0")" && pwd -P)"
H="$HOME"
TS=$(date +%Y%m%d-%H%M%S)
SAFE="$H/opencode-rotator-backups/restore-$TS"
RC=0
say(){ echo "[$(date '+%H:%M:%S')] $*"; }

echo "========================================"
echo "  RESTAURACAO — OpenCode Infinite 0.4.10"
echo "========================================"
say "Origem: $BKP"

# ---------- 0. validar md5 ----------
if [ ! -f "$BKP/MD5SUMS.txt" ]; then
  say "ERRO: MD5SUMS.txt nao encontrado no backup"; exit 1
fi
say "Validando checksums..."
if ! ( cd "$BKP" && md5sum -c MD5SUMS.txt --ignore-missing ); then
  say "ERRO: arquivo corrompido — restauracao abortada"; exit 1
fi

# ---------- 0b. dependencias ----------
# pkg names: curl, jq, tor, privoxy, xdg-user-dirs (comando xdg-user-dir)
say "Verificando dependencias..."
MISSING=()
command -v curl        >/dev/null 2>&1 || MISSING+=(curl)
command -v jq          >/dev/null 2>&1 || MISSING+=(jq)
command -v xdg-user-dir >/dev/null 2>&1 || MISSING+=(xdg-user-dirs)
command -v tor         >/dev/null 2>&1 || MISSING+=(tor)
command -v privoxy     >/dev/null 2>&1 || MISSING+=(privoxy)
if [ ${#MISSING[@]} -gt 0 ]; then
  if command -v pkg >/dev/null 2>&1; then
    say "Instalando: ${MISSING[*]}"
    pkg install -y "${MISSING[@]}" || say "AVISO: falha ao instalar: ${MISSING[*]}"
  else
    say "AVISO: faltam ${MISSING[*]} — instale a mao (pkg nao disponivel)"
  fi
fi
for c in curl jq xdg-user-dir tor privoxy; do
  if command -v "$c" >/dev/null 2>&1; then say "  OK    $c"; else say "  FALTA $c"; fi
done
if command -v opencode >/dev/null 2>&1; then
  say "  OK    opencode ($(opencode --version 2>/dev/null | head -n1))"
else
  say "  FALTA opencode — instale com: npm i -g @opencode/cli"
fi

# ---------- 1. backup dos atuais ----------
mkdir -p "$SAFE"
for f in "$H/.config/opencode-infinite/app/opencode-infinite.sh" \
         "$H/.config/opencode-infinite/config.env" \
         "$H/.local/bin/oc-ip-rotate" \
         "$H/.local/bin/opencodeinf" \
         "$H/.bashrc" \
         "$H/.bash_profile"; do
  [ -f "$f" ] && cp -p "$f" "$SAFE/$(basename "$f")"
done
say "Atuais salvos em: $SAFE"

# ---------- 2. restaurar arquivos ----------
# No GitHub o config.env real não é versionado; usa-se o exemplo.
CONF_SRC="$BKP/config.env"
[ -f "$CONF_SRC" ] || CONF_SRC="$BKP/config.env.example"
if [ ! -f "$CONF_SRC" ]; then say "ERRO: config.env/config.env.example nao encontrado"; exit 1; fi

say "[1/7] opencode-infinite.sh"
mkdir -p "$H/.config/opencode-infinite/app"
cp -f "$BKP/opencode-infinite.sh" "$H/.config/opencode-infinite/app/opencode-infinite.sh" || RC=1
chmod 700 "$H/.config/opencode-infinite/app/opencode-infinite.sh"

say "[2/7] config.env (NONE/direto + auto-rotate + fallback direto)"
cp -f "$CONF_SRC" "$H/.config/opencode-infinite/config.env" || RC=1
chmod 600 "$H/.config/opencode-infinite/config.env"

say "[3/7] .bashrc (sem proxy global e sem auto-start)"
cp -f "$BKP/.bashrc" "$H/.bashrc" || RC=1
chmod 600 "$H/.bashrc"

say "[4/7] .bash_profile (login shell carrega o .bashrc)"
cp -f "$BKP/.bash_profile" "$H/.bash_profile" || RC=1
chmod 600 "$H/.bash_profile"

say "[5/7] oc-ip-rotate (ferramenta manual, sem auto-start)"
mkdir -p "$H/.local/bin"
cp -f "$BKP/oc-ip-rotate" "$H/.local/bin/oc-ip-rotate" || RC=1
chmod 700 "$H/.local/bin/oc-ip-rotate"

say "[6/7] comandos opencodeinf/opencodeoc/opencode-tor/-warp/-proxy"
for w in opencodeinf opencodeoc opencode-tor opencode-warp opencode-proxy; do
  [ -f "$BKP/$w" ] || continue
  cp -f "$BKP/$w" "$H/.local/bin/$w" || RC=1
  chmod 700 "$H/.local/bin/$w"
done

say "[7/7] privoxy.conf"
cp -f "$BKP/privoxy.conf" "$H/.config/opencode-infinite/privoxy.conf" || RC=1
chmod 600 "$H/.config/opencode-infinite/privoxy.conf"

# ctl-infinite.sh (rotator legado) nao e mais restaurado:
# dependia de ctl.sh/watchdog.sh/providers.json (ausentes) e reiniciava o servico.

# ---------- 3. validar sintaxe ----------
say "Validando sintaxe..."
for f in "$H/.config/opencode-infinite/app/opencode-infinite.sh" \
         "$H/.local/bin/oc-ip-rotate" \
         "$H/.bashrc" \
         "$H/.bash_profile"; do
  if ! bash -n "$f"; then say "ERRO de sintaxe em $f"; RC=1; fi
done

# ---------- 3b. comandos + OC_REAL (idempotente) ----------
if command -v opencode >/dev/null 2>&1 && [ -x "$H/.local/bin/opencodeinf" ]; then
  say "Ajustando comandos e OC_REAL (opencodeinf --install)..."
  "$H/.local/bin/opencodeinf" --install >/dev/null 2>&1 || say "AVISO: opencodeinf --install falhou"
fi

# ---------- 4. status ----------
echo ""
say "STATUS:"
bash "$H/.local/bin/oc-ip-rotate" status 2>&1
echo ""
if [ "$RC" -eq 0 ]; then
  echo "RESTAURACAO CONCLUIDA COM SUCESSO."
  echo "Dependencias verificadas/instaladas: curl, jq, xdg-user-dirs, tor, privoxy."
  echo "Tor/Privoxy ficam por conta do launcher (mecanica do projeto)."
  echo "Ligue o app de VPN e abra de novo: opencodeinf --auto"
  echo "No launcher: NONE = direto/VPN (padrao); TOR sobe Tor+Privoxy."
  echo "Se o IP novo do TOR continuar limitado, ele cai para direto sozinho (FALLBACK_DIRECT=1)."
else
  echo "RESTAURACAO COM ERROS (RC=$RC). Veja as mensagens acima."
fi
exit $RC
