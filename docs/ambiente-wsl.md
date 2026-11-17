# Ambiente local: Windows + WSL + VS Code + Claude Code

O mesmo fluxo que o Claude usa na nuvem (Linux), rodando no seu PC. No WSL (Ubuntu dentro do Windows), funcionam do mesmo jeito: Godot 4.7.2 Linux, testes GUT headless, clipes com `xvfb` + `ffmpeg`, emulador `stable-retro` e git com push. Testado em Ubuntu 24.04 (o padrão do `wsl --install`) em 2026-11-17: setup completo, **389 testes passando**, `smell_check` 0 e clipe gravado.

## Como fica a divisão

| Onde | Para quê |
|---|---|
| `~/top-racer` (no WSL) | **Clone de trabalho**: o Claude Code edita, testa, grava clipes, faz commit e push aqui. Rápido (disco do Linux). |
| `C:\Users\Jose\Documents\TOP_RACER` | Sua pasta de sempre: jogar no Godot do Windows (F5), `previas\`, a ROM, o Ghidra. Atualizada só com `--ff-only` por `tools/wsl/atualizar-windows.sh`. |

Não edite código nas duas pastas ao mesmo tempo. Se mexer na do Windows, faça commit e push de lá antes de continuar no WSL.

## Instalação (uma vez)

1. **WSL** — PowerShell como Administrador, depois reinicie o PC e crie o usuário do Ubuntu:
   ```powershell
   wsl --install -d Ubuntu
   ```
   No Windows 11, o WSLg já mostra janelas de programas Linux (o jogo e o editor do Godot).
2. **VS Code** com a extensão **WSL** (`ms-vscode-remote.remote-wsl`). O **Git for Windows** você já tem: as credenciais dele servem no WSL.
3. **Clone no WSL** — abra o **Ubuntu** (menu Iniciar) e rode:
   ```bash
   git config --global credential.helper "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"
   git clone https://github.com/josefralmeidaads/top-racer.git ~/top-racer
   cd ~/top-racer
   bash tools/wsl/setup.sh
   ```
   O setup instala os pacotes, o Godot 4.7.2 Linux (`~/.local/bin/godot`), o venv do emulador (`~/.venv-topracer`), configura o git (autor José Almeida, LF, `push.negotiate`) e grava `~/.config/top-racer/env` (`TOPRACER_WIN`, `TG_ROM`, `GODOT`). Pode rodar de novo quando quiser.
4. **Abrir no VS Code** (ainda no Ubuntu): `code .`. Aceite as extensões recomendadas (`.vscode/extensions.json`): **Claude Code**, godot-tools, Python e ShellCheck. Quando o VS Code oferecer, clique em **Install in WSL**. Faça login no Claude Code.
5. **Conferir**: no terminal do VS Code (é o Ubuntu), rode `bash tools/wsl/testar.sh`. Deve terminar com `OK: 389 testes passando.` Também dá pelo menu **Terminal > Run Task… > TOP_RACER: testes GUT + smell_check**.
6. **REA/Ghidra (opcional)**: `bash tools/wsl/setup.sh --rea` instala o Node do `.nvmrc` (nvm), o JDK 21 e o Ghidra 12.2. Depois rode `npx -y rea-agents@latest setup`, que é interativo: marque Claude Code e VS Code. A REA não lê o 65816 do SNES; o original é estudado pelo emulador.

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
