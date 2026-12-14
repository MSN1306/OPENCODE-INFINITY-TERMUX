# Termux: shells de login tambem precisam ler o .bashrc
# (sem isso, "opencodeinf: command not found" em shell de login)
[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"
