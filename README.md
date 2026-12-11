# OpenCode Infinite for Termux / Android

Launcher do **OpenCode** adaptado para **Termux (Android)** com rotação de IP automática (WARP / TOR / PROXY / NONE), retomada de chat ao atingir limite de uso e monitor de erros.

**Repositório oficial:** https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX  
**Créditos:** Desenvolvido e adaptado por **DJ M.S.N.**  
Baseado no [OpenCode Infinite (jekooo)](https://gitlab.com/jekooo/opencode-infinite), adaptado para rodar no Termux e ser compartilhado como repositório público.

---

## 📦 O que está nesta pasta

| Pasta/Arquivo | Função |
|---|---|
| `app/opencode-infinite.sh` | Launcher principal (bash). Gerencia egress, rotação, probe, resume e auto-atualização. |
| `ctl-infinite.sh` | Controle do rotator com IP via Tor/Privoxy (start/stop/status/rotate). |
| `config.env.example` | Template de configuração. Copie para `config.env` e ajuste ao seu Termux. |
| `privoxy.conf` | Configuração do Privoxy (ponte HTTP → Tor SOCKS). |
| `themes/` | Temas do launcher. |
| `install-termux.sh` | Instalação automática no Termux (dependências + opencode). |
| `setup-termux.sh` | Adaptação automática do OpenCode Infinite ao Termux/OpenCode. |
| `.gitignore` | Ignora logs, pids, caches do Tor e estado do dispositivo. |
| `README.md` | Este arquivo. |

---

## 🚀 Instalação rápida no Termux

### 1. Baixe/clone este repositório (SEM login, SEM senha)

O repositorio e **publico**. Qualquer pessoa pode baixar sem cadastro:

```bash
pkg update && pkg upgrade -y
pkg install git curl wget tor privoxy nodejs -y

git clone https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git
cd OPENCODE-INFINITY-TERMUX
```

Ou use o script pronto:

```bash
./baixar.sh
```

> Nao e necessario informar usuario ou senha para baixar.
> Apenas o dono do repositorio precisa de token para **enviar** atualizacoes (push).

---

### 🚀 Instalação rápida (UM COMANDO SÓ)

Quer tudo instalado e rodando automaticamente? Copie e cole este comando no Termux:

```bash
curl -fsSL https://raw.githubusercontent.com/MSN1306/OPENCODE-INFINITY-TERMUX/main/app/instalar-opencode-infinite.sh | bash
```

O que ele faz sozinho:
1. Atualiza pacotes do Termux
2. Instala dependências (`git curl wget tor privoxy nodejs-lts openssl`)
3. Instala o **OpenCode** via `opencode-bionic` (funciona no Android — não usa `@opencode/cli`)
4. Baixa/atualiza este repositório do GitHub
5. Corrige permissões (`chmod +x`) de todos os scripts
6. Roda o `setup-termux.sh`
7. Desativa prompts de atualização via npm (evita loop de erro no Android)
8. Inicia o OpenCode em **background** (sem abrir a tela do launcher)

Depois termine com:

```bash
cd ~/OPENCODE-INFINITY-TERMUX
./app/opencode-infinite-bg.sh status   # ver se está online
./app/opencode-infinite-bg.sh ip        # ver o IP de saída
```

---

### 2. Instale o OpenCode (CLI)

No Termux/Android **não use** `npm install -g @opencode/cli` (não suporta Android — erro `EBADPLATFORM`).

Use o método que funciona no Termux:

```bash
# Via opencode-bionic (funciona no Android/Termux)
pkg install -y curl git nodejs-lts
curl -fsSL https://raw.githubusercontent.com/bd-loser/opencode-bionic/main/repo-setup.sh | bash

# Confirme onde ficou o binário:
command -v opencode
```

Ou pule este passo: o `install-termux.sh` já faz essa instalação automaticamente se o `opencode` não estiver no PATH.

### 3. Rode o instalador do Termux

```bash
chmod +x install-termux.sh setup-termux.sh
./install-termux.sh
```

O script vai:
- Instalar dependências ausentes (`tor`, `privoxy`, `curl`, `wget`, `nodejs`, etc.)
- Criar o symlink do `opencode` se necessário
- Ajustar permissões dos scripts

### 4. Configure o ambiente

```bash
cp config.env.example config.env
# Edite config.env e ajuste OC_REAL, OC_LINK, TOR_*, etc. ao seu Termux
```

### 5. Inicie o launcher

```bash
./app/opencode-infinite.sh
```

No primeiro uso, ele pergunta o **egress** (WARP / TOR / PROXY / NONE). Escolha **TOR** para usar rotação via Tor+Privoxy na porta 8118.

---

## 🔧 Scripts de controle

### ctl-infinite.sh (rotator com Tor/Privoxy)

```bash
./ctl-infinite.sh start   # inicia Tor + Privoxy + OpenCode com IP do Tor
./ctl-infinite.sh stop    # para tudo
./ctl-infinite.sh status  # mostra IP atual e se está ativo
./ctl-infinite.sh rotate-ip  # força rotação de IP + reinicia o OpenCode
```

### app/opencode-infinite.sh (launcher completo)

```bash
./app/opencode-infinite.sh          # início interativo (pergunta egress)
./app/opencode-infinite.sh --egress tor   # inicia direto com TOR
./app/opencode-infinite.sh --help       # opções disponíveis
```

---

## ⚙️ Adaptação automática (setup-termux.sh)

O script `setup-termux.sh` adapta o OpenCode Infinite ao seu Termux/OpenCode:

- Detecta o caminho do binário `opencode`
- Gera o `config.env` a partir do `config.env.example`
- Ajusta caminhos absolutos para o Termux (`/data/data/com.termux/...`)
- Testa se o Tor e o Privoxy estão funcionando
- Confirma a porta HTTP do Privoxy (8118) usada pelo OpenCode

Rode sempre que mudar de dispositivo ou reinstalar o Termux:

```bash
./setup-termux.sh
```

---

## 🌐 Como funciona a rotação de IP

1. O launcher inicia o **Tor** (SOCKS 9050) e o **Privoxy** (HTTP 8118).
2. O OpenCode é iniciado com `HTTP_PROXY/HTTPS_PROXY` apontando para `127.0.0.1:8118`.
3. Quando o OpenCode atinge um **limite de uso/rate limit**, o launcher detecta no log, pede um novo IP ao Tor (`SIGNAL NEWNYM`) e reinicia o OpenCode com o novo IP.
4. O chat é retomado automaticamente com a mensagem de `RESUME_MSG` (padrão: `continue`).

Modos de egress:
- **WARP** — usa Cloudflare WARP (precisa de `warp-cli`)
- **TOR** — usa Tor + Privoxy local (padrão nesta adaptação)
- **PROXY** — usa uma lista de proxies HTTP públicos
- **NONE** — sem rotação, conexão direta

---

## 🛡️ Segurança

⚠️ **Nunca commite** `config.env`, `*.pid`, `*.lock`, `tor/` ou logs. Eles contêm dados do seu dispositivo.

Use sempre o `config.env.example` como base e adicione `config.env` ao `.gitignore` (já incluído).

---

## 🤝 Contribuindo

1. Faça um fork deste repositório
2. Crie uma branch: `git checkout -b minha-melhoria`
3. Faça suas mudanças e teste no Termux
4. Abra um Pull Request

---

## 📄 Licença

Livre para uso e compartilhamento. Mantenha os créditos ao projeto original OpenCode Infinite (jekooo) e ao OpenCode.

---

## 📬 Suporte

- Problemas com Termux → abra uma Issue neste repositório
- Problemas com o OpenCode → docs oficiais: https://opencode.ai
- Problemas com rotação de IP → verifique `launcher.log`, `tor.log` e `opencode-monitor.log`
