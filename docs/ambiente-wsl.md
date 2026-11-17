# Ambiente local: Windows + WSL + VS Code + Claude Code

O mesmo fluxo que o Claude usa na nuvem (Linux), rodando no seu PC. No WSL (Ubuntu dentro do Windows), funcionam do mesmo jeito: Godot 4.7.2 Linux, testes GUT headless, clipes com `xvfb` + `ffmpeg`, emulador `stable-retro` e git com push. Testado em Ubuntu 24.04 (o padrão do `wsl --install`) em 2026-11-17: `setup.sh --pacotes` como root, `primeira-vez.sh` (clone + setup + testes), **389 testes passando**, `smell_check` 0 e clipe gravado; o `primeira-vez.ps1` foi validado pelo parser do PowerShell 7 (os passos que só existem no Windows — `wsl.exe`, `code`, `git.exe`, WSLg — rodam pela primeira vez no seu PC).

## Como fica a divisão

| Onde | Para quê |
|---|---|
| `~/top-racer` (no WSL) | **Clone de trabalho**: o Claude Code edita, testa, grava clipes, faz commit e push aqui. Rápido (disco do Linux). |
| `C:\Users\Jose\Documents\TOP_RACER` | Sua pasta de sempre: jogar no Godot do Windows (F5), `previas\`, a ROM, o Ghidra. Atualizada só com `--ff-only` por `tools/wsl/atualizar-windows.sh`. |

Não edite código nas duas pastas ao mesmo tempo. Se mexer na do Windows, faça commit e push de lá antes de continuar no WSL.

## Instalação (uma vez)

1. **WSL** (só se ainda não tiver). No PowerShell como Administrador, rode o comando abaixo, reinicie o PC, abra **Ubuntu** no menu Iniciar e crie o usuário e a senha:
   ```powershell
   wsl --install -d Ubuntu
   ```
   No Windows 11, o WSLg mostra as janelas de programas Linux (o jogo e o editor do Godot).
2. **Um comando faz o resto.** No PowerShell ou no terminal do VS Code, na pasta do Windows:
   ```powershell
   cd C:\Users\Jose\Documents\TOP_RACER
   git checkout main
   git pull --ff-only origin main
   powershell -ExecutionPolicy Bypass -File .\tools\wsl\primeira-vez.ps1        # -Rea: + Node, JDK e Ghidra
   ```
   O `primeira-vez.ps1` faz, em ordem:
   - confere o WSL e o usuário do Ubuntu;
   - instala as extensões do VS Code (WSL, Claude Code, godot-tools e Python);
   - instala os pacotes do Ubuntu **como root, sem pedir senha** (`setup.sh --pacotes`);
   - roda `tools/wsl/primeira-vez.sh`, que configura as credenciais do git pelo Git for Windows, clona `~/top-racer` (ou dá `pull`), roda o `setup.sh` (Godot 4.7.2 Linux em `~/.local/bin/godot`, venv do emulador `~/.venv-topracer`, git com autor José Almeida, LF e `push.negotiate`, e o arquivo `~/.config/top-racer/env` com `TOPRACER_WIN`, `TG_ROM` e `GODOT`) e roda os **389 testes**;
   - abre o VS Code no WSL.

   Pode rodar de novo quando quiser: ele só faz o que faltar.
3. **Na janela do VS Code no WSL** (o canto inferior esquerdo mostra "WSL: Ubuntu"), aceite as extensões recomendadas (`.vscode/extensions.json`) e instale o **Claude Code** com "Install in WSL". Faça login e cole o prompt de retomada local do `HANDOFF.md`.
4. **Conferir quando quiser**: rode `bash tools/wsl/testar.sh` no terminal do VS Code, ou **Terminal > Run Task… > TOP_RACER: testes GUT + smell_check**. Deve terminar com `OK: 389 testes passando.`
5. **REA/Ghidra (opcional)**: use `-Rea` no passo 2, ou `bash tools/wsl/setup.sh --rea` no WSL. Isso instala o Node do `.nvmrc` (nvm), o `rea` global (`npm i -g rea-agents`), o JDK 25 portátil (Temurin 25.0.5+8 em `~/.local/opt`, sem root; a REA não aceita o JDK 21 do apt) com `JAVA_HOME` em `~/.config/top-racer/env`, a pasta privada `~/.local/share/rea/ghidra-checkpoints` (`REA_GHIDRA_CHECKPOINT_DIR`, para as anotações do Ghidra durarem entre sessões) e o Ghidra 12.2. Depois, num terminal novo, registre a REA: `rea setup --client claude_code --client vscode --client copilot_cli --yes && rea doctor` (sem Claude Desktop). Use o `rea` global, não o `npx`: pelo `npx`, o registro aponta para o cache do npm, que pode ser apagado. Se o setup responder `needs_human` por um registro `rea` antigo, apague essa entrada em `~/.claude.json`, `~/.config/Code/User/mcp.json` e `~/.copilot/mcp-config.json` e rode de novo. A REA não lê o 65816 do SNES: o código da ROM vai pelo Ghidra direto, com a extensão `ghidra-snes` (o setup copia da pasta do Windows; comando em `tools/analise-original/README.md`), e o comportamento pelo emulador.

Para fazer tudo à mão, no Ubuntu: `git config --global credential.helper "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"`, `git clone https://github.com/josefralmeidaads/top-racer.git ~/top-racer`, `cd ~/top-racer && bash tools/wsl/setup.sh && code .`.

### Comandos no PowerShell (sem abrir o WSL)

```powershell
# atualizar a sua pasta do Windows (jogar no Godot do Windows com F5)
cd C:\Users\Jose\Documents\TOP_RACER; git checkout main; git pull --ff-only origin main
# testes e clipe no WSL
wsl -d Ubuntu -- bash -lc "cd ~/top-racer && git pull --ff-only && bash tools/wsl/testar.sh"
wsl -d Ubuntu -- bash -lc "cd ~/top-racer && bash tools/wsl/clipe.sh /tmp/rio.mp4 600 -- --track=rio --autopilot --weather=noite && bash tools/wsl/copiar-previa.sh /tmp/rio.mp4 teste"
# emulador (com a ROM na pasta do Windows)
wsl -d Ubuntu -- bash -lc "cd ~/top-racer/tools/analise-original && ~/.venv-topracer/bin/python emu.py"
# abrir o VS Code no WSL
wsl -d Ubuntu -- bash -lc "cd ~/top-racer && code ."
```

## Dia a dia

Abra o VS Code pelo Ubuntu (`cd ~/top-racer && code .`), ou pelo VS Code do Windows em **Conectar ao WSL** → pasta `~/top-racer`. No painel do Claude Code, cole o prompt de retomada do `HANDOFF.md`.

| Na nuvem (antes) | No WSL (agora) |
|---|---|
| `add_repo` + `git clone --depth 1` | já existe: `cd ~/top-racer && git pull --ff-only` |
| baixar o Godot a cada sessão | já instalado: `godot` |
| `godot --headless … gut_cmdln.gd` | `bash tools/wsl/testar.sh` |
| `xvfb-run … --write-movie` + ffmpeg | `bash tools/wsl/clipe.sh <saida.mp4> <quadros> [-s script] -- <opções do jogo>` |
| `device_commit_files` das prévias | `bash tools/wsl/copiar-previa.sh <arquivos…> pistas` → `previas\pistas\` |
| bundle + `device_bash` na sua pasta | `git push` e depois `bash tools/wsl/atualizar-windows.sh` |
| permissão de apagar (`.lock`) | o script remove `.lock` sobrando sozinho (só sem git rodando) |
| ROM anexada na conversa | `TG_ROM` aponta para a ROM da sua pasta do Windows |

Exemplos:
```bash
bash tools/wsl/clipe.sh /tmp/rio_noite.mp4 2000 -- --track=rio --autopilot --weather=noite
bash tools/wsl/clipe.sh /tmp/pit_chuva.mp4 1080 -s res://tools/preview_pit.gd -- --car=azul --weather=chuva
python3 tools/video_antes_depois.py /tmp/clipes/antes /tmp/clipes/depois /tmp/x_antes_depois.mp4
bash tools/wsl/copiar-previa.sh /tmp/rio_noite.mp4 pistas
GODOT=godot bash tools/art/generate.sh --verify
python3 -I .claude/skills/pixel-art-studio/scripts/quality_check.py <png> --palette-cap 92
```
O "antes" de um antes/depois sai de um commit antigo: `git worktree add /tmp/old <commit> && godot --headless --path /tmp/old --import`. Depois grave com o `clipe.sh` rodado de dentro de `/tmp/old`.

**Jogar**: no WSL, rode `godot --path .` (janela pelo WSLg; F2 clima, F3 pista, F4 mês). Ou, no Windows, rode `bash tools/wsl/atualizar-windows.sh` e aperte F5 no Godot do Windows na pasta de sempre.

## Problemas comuns

- **Tudo lento**: o clone está em `/mnt/c/...`. Trabalhe em `~/top-racer` (disco do Linux).
- **Push pede usuário e senha**: rode de novo o `git config --global credential.helper …` do passo 3, ou `gh auth login`.
- **`git.exe` não encontrado** no `atualizar-windows.sh`: no PowerShell, na pasta do projeto, rode `git checkout main; git pull --ff-only origin main`.
- **A pasta do Windows não avança**: há mudanças locais suas (`project.godot`, `.import` do editor). O script não sobrescreve nada e mostra o `git status`.
- **O jogo não abre janela** (Windows 10 sem WSLg): jogue pelo Godot do Windows. Testes e clipes não precisam de janela.
- **PyPI bloqueado** (`pip` não instala o `stable-retro`): compile só o núcleo do SNES, seguindo "Emulador" em `HANDOFF.md`, "Lições do dia".
- **Pasta do Windows ou ROM em outro lugar**: edite `~/.config/top-racer/env`.
