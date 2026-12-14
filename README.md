# OpenCode Infinite no Termux / Android

Launcher em **bash** que mantém um chat do [OpenCode](https://opencode.ai) funcionando quando o limite da conta free acaba: em vez de mostrar um `continue` visível, ele troca a rota/IP, testa a nova saída e **retoma a mesma conversa** — sem fechar a TUI.

Este repositório é a adaptação para **Termux (Android)** do [OpenCode Infinite](https://gitlab.com/jekooo/opencode-infinite), com as correções de **13/12/2026** aplicadas e testadas.

**Repositório:** https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX<br>
**Estado:** launcher `linux-0.4.10` + patches locais<br>
**Egress padrão:** `NONE` (conexão direta do sistema, **VPN incluída**)<br>
**Licença:** GPL-3.0-or-later (ver [LICENSE](LICENSE) e [NOTICE](NOTICE))

---

> ### ✅ Recomendado no Android: use um app de VPN + `--auto`
>
> Ligue um **aplicativo de VPN** no celular (o do seu provedor ou um app de VPN confiável) e rode:
>
> ```bash
> opencodeinf --auto
> ```
>
> O `--auto` respeita `OC_EGRESS_DEFAULT=NONE` e usa a conexão do sistema — **VPN incluída**, sem Tor e sem proxy. É o caminho que funciona: os exits do Tor recebem `429 FreeUsageLimitError` do gateway free, enquanto a VPN/direto responde normalmente. Não é preciso escolher rota no menu nem reiniciar o serviço.
>
> **VPN usada nos testes:** [VPN - Super Unlimited Proxy](https://play.google.com/store/apps/details?id=com.free.vpn.super.hotspot.open) (VPN Super Inc, pacote `com.free.vpn.super.hotspot.open`). Instale pela Play Store; o APK não é redistribuído neste repositório por licença e segurança.

> ### 🔁 Quando bater a cota/limite: alterne a VPN
>
> 1. **VPN ligada + cota/limite/429** → **desligue a VPN** e continue na conexão direta. Como o `--auto` usa `NONE`, o tráfego novo já sai pelo IP direto.
> 2. **Bateu a cota de novo na conexão direta** → **ligue a VPN outra vez** (de preferência em outro servidor/país) e continue.
> 3. Repita o ciclo. Não use Tor para isso: os exits do Tor recebem `429`.
>
> Se o chat não retomar sozinho depois de trocar a VPN, use `/restart` na TUI (reinicia só o serviço, sem fechar a tela) ou feche e rode `opencodeinf --auto` de novo.

---

## O que está neste repositório

| Arquivo | Função |
|---|---|
| `opencode-infinite.sh` | Launcher principal (v0.4.10 + patches de 13/12). |
| `app/opencode-infinite.sh` | Cópia usada pelo instalador de um comando. |
| `restaurar-becap.sh` | **Instalação/restauração recomendada**: valida MD5, instala dependências, copia os arquivos, testa sintaxe e ajusta o `opencode`. |
| `config.env.example` | Template de configuração (`NONE`, `WATCH=1`, `AUTO_ROTATE=1`, `FALLBACK_DIRECT=1`). |
| `oc-ip-rotate` | Ferramenta **manual** de IP (`up`, `rotate`, `ip`, `status`, `monitor start\|stop`). Nunca reinicia o OpenCode. |
| `opencodeinf` | Atalho do launcher (instalado em `~/.local/bin`). |
| `opencodeoc` | Abre o `opencode` puro, sem launcher. |
| `opencode-tor` / `-warp` / `-proxy` | Atalhos de preset de egress. |
| `privoxy.conf` | Ponte HTTP `8118` → Tor SOCKS `9050`. |
| `.bashrc` / `.bash_profile` | Shell limpo: sem proxy global e sem auto-start. |
| `MD5SUMS.txt` | Checksums dos arquivos restauráveis. |
| `app/opencode-infinite-bg.sh` | Modo servidor/background (referência). |
| `app/instalar-opencode-infinite.sh` | Instalador de um comando. |
| `ctl-infinite.sh` | Rotator legado — **não é restaurado** (ver correções). |
| `themes/` | Temas extras do launcher. |

---

## Requisitos

- Termux atualizado (`pkg update && pkg upgrade -y`)
- `git`, `curl`, `jq`, `xdg-user-dirs`
- `tor` + `privoxy` (só para a rota TOR; opcionais para uso direto)
- Um `opencode` funcional no Android. No Termux **não use** `npm i -g @opencode/cli` (erro `EBADPLATFORM`); use o [opencode-bionic](https://github.com/bd-loser/opencode-bionic) — o `install-termux.sh` e o instalador de um comando já fazem isso.

---

## Instalação recomendada (restaurar)

```bash
pkg update -y && pkg upgrade -y
pkg install -y git
git clone https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git
cd OPENCODE-INFINITY-TERMUX
bash restaurar-becap.sh
```

O `restaurar-becap.sh`:

1. valida os checksums (`md5sum -c MD5SUMS.txt`);
2. instala o que faltar via `pkg` (`curl`, `jq`, `xdg-user-dirs`, `tor`, `privoxy`);
3. salva a configuração atual em `~/opencode-rotator-backups/restore-<data>/`;
4. restaura o launcher, `config.env`, `.bashrc`, `.bash_profile`, atalhos e `privoxy.conf`;
5. valida a sintaxe (`bash -n`) e roda `opencodeinf --install` (ajusta `OC_REAL` e comandos);
6. mostra o status e **não** inicia monitor externo.

Depois, conecte o **app de VPN** e abra de novo:

```bash
opencodeinf --auto
```

> O `opencodeinf` fica em `~/.local/bin`, já no `PATH` pelo `.bashrc`.

---

## Instalação manual

```bash
chmod +x install-termux.sh setup-termux.sh app/opencode-infinite.sh
./install-termux.sh               # dependências + opencode + config.env
./setup-termux.sh                 # adapta caminhos ao seu Termux
./app/opencode-infinite.sh --install   # cria opencodeinf/opencodeoc/atalhos
opencodeinf
```

Na primeira abertura, o menu pergunta a rota. Com `OC_EGRESS_DEFAULT=NONE` (padrão), ele usa a conexão do sistema — **com VPN, sem proxy**.

### Instalação em um comando só

```bash
curl -fsSL https://raw.githubusercontent.com/MSN1306/OPENCODE-INFINITY-TERMUX/main/app/instalar-opencode-infinite.sh | bash
```

O instalador atualiza a pasta com `git fetch` + `git reset --hard origin/main` (sem apagar a pasta), instala dependências, roda `--install` e deixa os comandos prontos.

---

## Como funciona

1. `opencodeinf` inicia o OpenCode com a rota escolhida. Em **TOR**, sobe Tor (9050) + Privoxy (8118) e exporta o proxy **só para o processo do OpenCode** (o Termux continua direto).
2. O watcher lê o log. Em limite/429, pede um novo IP, reinicia **somente o serviço** (`/restart`, equivalente a `opencode service restart`) e retoma o chat. **A TUI nunca fecha.**
3. Se o IP novo continuar limitado e `FALLBACK_DIRECT=1`, tenta a **conexão direta uma vez** e continua nela.
4. Se a direta também estiver limitada, para a rotação automática (grava `watch.stopped`).

### Por que o padrão é NONE

O gateway free do OpenCode responde `429 FreeUsageLimitError` para IPs de saída do Tor (3 exits diferentes testados em 13/12/2026). O mesmo modelo **direto funciona**. Rotacionar IP não contorna o limite da conta e só queima tentativas.

- Teste das 18:29: rotação Tor → 429; fallback direto → 429 naquele instante (rajada); dois minutos depois o mesmo modelo direto respondeu `ok`.
- Use TOR apenas para testes manuais: menu → Connection → **TOR**, ou `opencodeinf --tor`.

### Quando bater a cota: alterne a VPN

A cota free pode voltar ao trocar o IP de saída. O ciclo prático é:

| Situação | Ação |
|---|---|
| VPN ligada e apareceu cota/limite/429 | **Desligue a VPN** e continue na conexão direta. |
| A cota bateu de novo na conexão direta | **Ligue a VPN outra vez** (de preferência outro servidor/país) e continue. |
| Repetiu | Alterne novamente. Não use Tor para isso. |

O `--auto` usa `NONE`, ou seja, segue a conexão do sistema: ligar/desligar a VPN muda o IP sem precisar escolher rota no menu. Se o serviço ficar preso na conexão antiga, use `/restart` na TUI (reinicia só o serviço) ou reabra com `opencodeinf --auto`.

> Isso é um paliativo: a cota é da conta. Alternar o IP pode liberar a próxima janela de uso, mas não aumenta o limite.

---

## Uso diário

```bash
opencodeinf              # launcher interativo (recomendado)
opencodeinf --auto       # usa OC_EGRESS_DEFAULT sem perguntar
opencodeinf --tor        # força rota Tor nesta sessão
opencodeoc               # opencode puro, sem launcher
oc-ip-rotate status      # estado do Tor/IP (manual)
oc-ip-rotate rotate      # novo IP Tor (manual)
```

Presets: `opencode-tor`, `opencode-warp`, `opencode-proxy`.

---

## Configuração (`config.env`)

Copie o exemplo e ajuste:

```bash
cp config.env.example config.env
```

| Chave | Padrão | Para que serve |
|---|---|---|
| `OC_EGRESS_DEFAULT` | `NONE` | `ASK`, `WARP`, `TOR`, `PROXY` ou `NONE` (direto/VPN). |
| `WATCH` | `1` | Monitora o log e retoma o chat no limite. |
| `AUTO_ROTATE` | `1` | Rotação automática. |
| `FALLBACK_DIRECT` | `1` | Se o IP novo falhar, tenta direto uma vez. |
| `RESUME_MSG` | `continue` | Mensagem usada para retomar. |
| `RESUME_TIMEOUT` | `90` | Espera antes de retomar (s). |
| `UPDATE_CHECK` | `0` | Desligado no Termux para evitar loops do npm. |
| `OC_REAL` | caminho do `opencode` | Ajustado por `--install`/`restaurar-becap.sh`. |

O `config.env` real não é versionado (`.gitignore`); use o exemplo.

---

## Correção de 13/12/2026 — o que mudou

O que causava o loop e foi removido:

- monitor externo do `oc-ip-rotate` reiniciava `opencode service` a cada ~25 s (`ECONNRESET`, "Failed to drain Session") — **não é mais auto-iniciado**;
- proxy global no `.bashrc` (todo o Termux saía pelo Tor) — removido;
- rotator DJMSN (`ctl-infinite.sh`) sem `ctl.sh`/`watchdog.sh`/`providers.json` — **não é mais restaurado**;
- servidor órfão na porta 4096 — encerrado;
- `opencodeinf: command not found` em shell de login — criado `~/.bash_profile`.

Correções no launcher:

- `--auto` respeita `OC_EGRESS_DEFAULT=NONE` e usa a conexão do sistema (**VPN incluída**), sem trocar por TOR/PROXY;
- `ensure_service_route`: ao iniciar em NONE, se o serviço compartilhado herdou proxy de uma sessão anterior, ele é reiniciado limpo; em TOR/PROXY, só reinicia se o proxy for diferente;
- `soft_restart`: limite/429 reinicia **só o serviço** via `/restart`, mantendo a TUI aberta;
- `--install` idempotente (corrigido `cp: ... are the same file`);
- `restaurar-becap.sh` instala dependências ausentes e valida o `config.env.example` quando o real não existe.

### Testes executados (13/12/2026)

| Teste | Resultado |
|---|---|
| `bash -n` em todos os scripts | OK |
| `egress_up` + `export_proxy` | OK (`http://127.0.0.1:8118`) |
| Rotação `egress_new` | OK (IP mudou) |
| `service_url` + `service_healthy` | OK |
| `limit_hit`: limite / 429 / contexto | rotate / ask / noop |
| `soft_restart` com fallback | cai para direto ou para a rotação |
| `opencodeinf --install` | OK (idempotente) |
| `restaurar-becap.sh` | rc=0, MD5 validado, deps instaladas |
| `--auto` com `NONE` | usa direto/VPN, sem proxy |
| `ensure_service_route` A/B/C | reinicia limpo / não reinicia / reinicia com proxy novo |
| Rota TOR real (tor 0.4.9.18 + privoxy 4.2.0) | bootstrap OK, bridge 8118, sem órfãos |
| `md5sum -c MD5SUMS.txt` | OK |

**Pendente de teste E2E** (exige fechar a TUI): fluxo real Tor → 429 → `soft_restart` no serviço → `resume_run` → fallback direto; abrir com VPN em NONE e confirmar que o serviço reinicia limpo; menus/presets interativos; WARP (não instalado).

---

## Estrutura de instalação

| Arquivo do repo | Instala em |
|---|---|
| `opencode-infinite.sh` | `~/.config/opencode-infinite/app/opencode-infinite.sh` |
| `config.env` (ou exemplo) | `~/.config/opencode-infinite/config.env` |
| `.bashrc` | `~/.bashrc` |
| `.bash_profile` | `~/.bash_profile` |
| `oc-ip-rotate` | `~/.local/bin/oc-ip-rotate` |
| `opencodeinf` + atalhos | `~/.local/bin/` |
| `privoxy.conf` | `~/.config/opencode-infinite/privoxy.conf` |

Os backups do que existia antes ficam em `~/opencode-rotator-backups/`.

---

## Segurança

- **Nunca** versione `config.env`, `auth.json`, `*.log`, `tor/`, PIDs ou locks.
- Os logs históricos do backup original (2,3 MB) **não** foram publicados.
- Nenhum token, e-mail ou credencial foi encontrado nos arquivos publicados.
- O proxy do Tor é exportado somente para o processo do OpenCode, nunca para o shell inteiro.

---

## Créditos e licença

- **OpenCode Infinite** — projeto original de **jeko1107** ([GitLab](https://gitlab.com/jekooo/opencode-infinite)), licenciado sob **GPL-3.0-or-later**. Este repositório é um fork não oficial com modificações de 12–13/12/2026.
- **Adaptação Termux, rotator e scripts de integração** — **DJ M.S.N.** (partes originalmente publicadas sob MIT; ver [LICENSE-MIT](LICENSE-MIT)).
- **OpenCode** — https://opencode.ai

O conjunto é distribuído sob **GPL-3.0-or-later** (ver [LICENSE](LICENSE)). Não há garantia. Não é afiliado nem endossado pelos autores originais.

---

## Links

- Repositório: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX
- Issues: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX/issues
- OpenCode Infinite original: https://gitlab.com/jekooo/opencode-infinite
- OpenCode: https://opencode.ai
