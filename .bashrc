# Performance Termux - 4GB RAM limitado
export MALLOC_ARENA_MAX=1
export MALLOC_MMAP_MAX_=65536
export MALLOC_TRIM_THRESHOLD_=65536
export MAKEFLAGS="-j$(nproc)"
export CFLAGS="-O2 -pipe"
export CXXFLAGS="-O2 -pipe"

export PATH="$HOME/.local/bin:$PATH"  # opencode-infinite

# NOTA (2026-12-13): removidos desta inicialização o "DJ M.S.N. rotator"
# (gateway com arquivos ausentes), o auto-start do oc-ip-rotate e o proxy
# global via Tor/Privoxy. Eles reiniciavam o OpenCode em loop e não
# contornam o limite da conta free.
# Backup: ~/opencode-rotator-backups/bashrc-*.bak
#
# Proxy Tor opcional (manual, descomente só quando quiser):
# export HTTP_PROXY="http://127.0.0.1:8118"
# export HTTPS_PROXY="http://127.0.0.1:8118"
# export ALL_PROXY="http://127.0.0.1:8118"
# export NO_PROXY="127.0.0.1,localhost,::1"
