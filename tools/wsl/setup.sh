#!/usr/bin/env bash
# Prepara o Ubuntu do WSL para trabalhar no TOP_RACER do mesmo jeito que o Claude trabalha na nuvem:
# Godot 4.7.2 Linux, testes GUT headless, clipes com xvfb + ffmpeg, emulador (stable-retro) e git.
#
# Uso (no terminal WSL do VS Code, na raiz do clone ~/top-racer):
#   bash tools/wsl/setup.sh          # essencial (uns 5 min na primeira vez)
#   bash tools/wsl/setup.sh --rea    # + Node 24.22.1 (nvm), JDK 25 (Temurin) e Ghidra 12.2 para a REA
#   wsl -u root ... setup.sh --pacotes [--rea]   # só o apt, como root (sem pedir senha do sudo);
#                                                 # usado por tools/wsl/primeira-vez.ps1
#
# Pode rodar de novo quando quiser: só instala o que faltar. Guia completo: docs/ambiente-wsl.md
set -euo pipefail

GODOT_VERSION="4.7.2"
NODE_VERSION="$(cat "$(dirname "$0")/../../.nvmrc" 2>/dev/null || echo 24.22.1)"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
ENV_FILE="$HOME/.config/top-racer/env"
OPT="$HOME/.local/opt"
# JDK da REA: o Ghidra 12.2 pela REA exige JDK 25+ (o openjdk-21 do apt não serve). Temurin portátil,
# mesma versão de tools/jdk-25.0.5+8 no Windows, conferido pelo sha256; fica em $OPT, sem root.
JDK_VERSION="25.0.5+8"
JDK_URL="https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.5%2B8/OpenJDK25U-jdk_x64_linux_hotspot_25.0.5_8.tar.gz"
JDK_SHA256="68982529869257d0ee6b824ec5aa270ff8b118bb438670da0b97ebdab178d7fb"
BIN="$HOME/.local/bin"
VENV="$HOME/.venv-topracer"
SUDO=""; [[ "$(id -u)" -ne 0 ]] && SUDO="sudo"

WITH_REA=0; ONLY_PKGS=0
for a in "$@"; do
  case "$a" in
    --rea) WITH_REA=1 ;;
    --pacotes) ONLY_PKGS=1 ;;
    -h|--help) sed -n 2,11p "$0"; exit 0 ;;
    *) echo "Opção desconhecida: $a (use --rea, --pacotes ou --help)"; exit 2 ;;
  esac
done

etapa() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()    { printf '\033[1;32m    ok:\033[0m %s\n' "$*"; }
aviso() { printf '\033[1;33m    aviso:\033[0m %s\n' "$*"; }

is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

# --- 1. Pacotes ------------------------------------------------------------------------------
etapa "1/7 Pacotes do sistema (apt)"
asound="libasound2t64"; apt-cache show "$asound" >/dev/null 2>&1 || asound="libasound2"
pkgs=(git curl unzip ca-certificates python3 python3-venv python3-pip python3-pil python3-numpy
  ffmpeg xvfb xauth libgl1 libgl1-mesa-dri libglx-mesa0 libx11-6 libxcursor1 libxinerama1 libxrandr2
  libxi6 libxext6 libxrender1 libxkbcommon0 libfontconfig1 "$asound" libpulse0)
if dpkg -s "${pkgs[@]}" >/dev/null 2>&1; then
  ok "já instalados"
else
  $SUDO apt-get update -qq
  $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${pkgs[@]}" >/dev/null
  ok "git, python3 (+Pillow, numpy), ffmpeg, xvfb e bibliotecas do Godot"
fi
if [[ "$ONLY_PKGS" -eq 1 ]]; then echo "Pacotes prontos (--pacotes)."; exit 0; fi

# --- 2. Godot ---------------------------------------------------------------------------------
etapa "2/7 Godot $GODOT_VERSION (Linux)"
mkdir -p "$OPT" "$BIN"
GODOT_BIN="$OPT/godot-$GODOT_VERSION/Godot_v${GODOT_VERSION}-stable_linux.x86_64"
if [[ ! -x "$GODOT_BIN" ]]; then
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
  unzip -oq "$tmp/godot.zip" -d "$OPT/godot-$GODOT_VERSION"
  rm -rf "$tmp"
fi
ln -sf "$GODOT_BIN" "$BIN/godot"
ok "$("$GODOT_BIN" --version 2>/dev/null | tail -1) em $BIN/godot"

# --- 3. Emulador (análise do original) --------------------------------------------------------
etapa "3/7 Emulador: venv $VENV com stable-retro, numpy e pillow"
[[ -x "$VENV/bin/python" ]] || python3 -m venv "$VENV"
"$VENV/bin/pip" install -q --upgrade pip
if "$VENV/bin/pip" install -q stable-retro numpy pillow; then
  ok "$("$VENV/bin/python" -c 'import stable_retro, numpy, PIL; print("stable-retro", stable_retro.__version__ if hasattr(stable_retro, "__version__") else "instalado")' 2>/dev/null || echo 'instalado')"
else
  aviso "pip não instalou o stable-retro. Veja 'PyPI bloqueado' em docs/ambiente-wsl.md (compilar só o núcleo snes)."
fi
# O mesmo venv roda o quality_check.py da skill pixel-art-studio e o tools/video_antes_depois.py.

# --- 4. Variáveis do projeto ------------------------------------------------------------------
etapa "4/7 Variáveis (pasta do Windows, ROM, Godot) em $ENV_FILE"
mkdir -p "$(dirname "$ENV_FILE")"
if [[ ! -f "$ENV_FILE" ]]; then
  win_dir="${TOPRACER_WIN:-}"
  if [[ -z "$win_dir" ]] && is_wsl && command -v cmd.exe >/dev/null 2>&1; then
    win_home="$(cd /mnt/c 2>/dev/null && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r' || true)"
    [[ -n "$win_home" ]] && win_dir="$(wslpath "$win_home")/Documents/TOP_RACER"
  fi
  [[ -n "$win_dir" ]] || win_dir="/mnt/c/Users/Jose/Documents/TOP_RACER"
  cat > "$ENV_FILE" <<EOF
# TOP_RACER no WSL (gerado por tools/wsl/setup.sh; pode editar)
export TOPRACER_REPO="$REPO"
# Pasta do Windows onde o Godot do Windows abre o jogo e onde ficam previas/, a ROM e o Ghidra
export TOPRACER_WIN="\${TOPRACER_WIN:-$win_dir}"
# ROM: só referência local (ADR-0002); nunca copiar para o repositório
# usa a cópia da raiz do clone (disco do Linux, mais rápido); senão, a da pasta do Windows
if [ -f "\$TOPRACER_REPO/Top_Gear_(USA).sfc" ]; then _rom="\$TOPRACER_REPO/Top_Gear_(USA).sfc"; else _rom="\$TOPRACER_WIN/Top_Gear_(USA).sfc"; fi
export TG_ROM="\${TG_ROM:-\$_rom}"; unset _rom
export GODOT="\${GODOT:-$BIN/godot}"
export TOPRACER_VENV="$VENV"
case ":\$PATH:" in *":$BIN:"*) ;; *) export PATH="$BIN:\$PATH" ;; esac
EOF
fi
# .bashrc (terminais) e .profile (bash -lc, usado pelo wsl.exe e por agentes sem terminal)
for rc in "$HOME/.bashrc" "$HOME/.profile"; do
  grep -q 'top-racer/env' "$rc" 2>/dev/null || \
    printf '\n# TOP_RACER\n[ -f "%s" ] && . "%s"\n' "$ENV_FILE" "$ENV_FILE" >> "$rc"
done
# shellcheck disable=SC1090
. "$ENV_FILE"
ok "TOPRACER_WIN=$TOPRACER_WIN"
if [[ -d "$TOPRACER_WIN" ]]; then ok "pasta do Windows encontrada"; else aviso "pasta do Windows não encontrada: ajuste TOPRACER_WIN em $ENV_FILE"; fi
if [[ -f "$TG_ROM" ]]; then ok "ROM encontrada"; else aviso "ROM não encontrada em \$TG_ROM (só faz falta para o emulador)"; fi

# --- 5. Git -----------------------------------------------------------------------------------
etapa "5/7 Git (autor, fim de linha e credenciais)"
git -C "$REPO" config user.name "José Almeida"
git -C "$REPO" config user.email "josefralmeidaads@users.noreply.github.com"
git -C "$REPO" config core.autocrlf false
git -C "$REPO" config push.negotiate true
# Valor antigo entre aspas o git lê como "git credential-\"...\"": refaz com o espaço escapado.
if [[ "$(git config --global credential.helper || true)" == \"* ]]; then
  git config --global --unset-all credential.helper
fi
if [[ -z "$(git config --global credential.helper || true)" ]]; then
  gcm=""
  for c in "/mnt/c/Program Files/Git/mingw64/bin/git-credential-manager.exe" \
           "/mnt/c/Program Files/Git/mingw64/libexec/git-core/git-credential-manager.exe"; do
    [[ -f "$c" ]] && gcm="$c" && break
  done
  if [[ -n "$gcm" ]]; then
    git config --global credential.helper "${gcm// /\\ }"   # o git roda pelo shell: espaço escapado
    ok "credenciais pelo Git Credential Manager do Windows (mesmo login do PowerShell)"
  else
    aviso "sem Git Credential Manager do Windows: rode 'gh auth login' ou instale o Git for Windows"
  fi
else
  ok "credential.helper já configurado: $(git config --global credential.helper)"
fi

# --- 6. REA (opcional) ------------------------------------------------------------------------
if [[ "$WITH_REA" -eq 1 ]]; then
  etapa "6/7 REA: Node $NODE_VERSION (nvm), JDK 25 e Ghidra 12.2"
  JDK_DIR="$OPT/jdk-$JDK_VERSION"
  if [[ ! -x "$JDK_DIR/bin/java" ]]; then
    mkdir -p "$OPT"; tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/jdk.tar.gz" "$JDK_URL"
    echo "$JDK_SHA256  $tmp/jdk.tar.gz" | sha256sum -c --quiet -
    tar -xzf "$tmp/jdk.tar.gz" -C "$OPT"; rm -rf "$tmp"
  fi
  grep -q JAVA_HOME "$ENV_FILE" || cat >> "$ENV_FILE" <<EOF
# JDK 25 portátil (Temurin): a REA/Ghidra 12.2 exige JDK 25+
export JAVA_HOME="$JDK_DIR"
case ":\$PATH:" in *":\$JAVA_HOME/bin:"*) ;; *) export PATH="\$JAVA_HOME/bin:\$PATH" ;; esac
EOF
  export JAVA_HOME="$JDK_DIR"
  # checkpoints do Ghidra: a REA guarda ali as anotações (nomes, comentários) entre sessões
  CKPT="$HOME/.local/share/rea/ghidra-checkpoints"
  mkdir -p "$CKPT" && chmod 700 "$CKPT" "$(dirname "$CKPT")"
  grep -q REA_GHIDRA_CHECKPOINT_DIR "$ENV_FILE" || echo "export REA_GHIDRA_CHECKPOINT_DIR=\"$CKPT\"" >> "$ENV_FILE"
  ok "$("$JDK_DIR/bin/java" -version 2>&1 | head -1)"
  export NVM_DIR="$HOME/.nvm"
  if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then
    # roda fora do repo: com o .nvmrc na pasta, o instalador tenta "nvm use" e sai com erro
    (cd "$HOME" && curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash >/dev/null)
  fi
  # --no-use: sem ele, o nvm.sh lê o .nvmrc daqui e sai com 3 (versão ainda não instalada), e o set -e
  # encerrava o setup calado. O nvm também não aguenta set -u: desliga só aqui.
  set +eu
  # shellcheck disable=SC1091
  . "$NVM_DIR/nvm.sh" --no-use
  if nvm install "$NODE_VERSION" >/dev/null && nvm alias default "$NODE_VERSION" >/dev/null; then
    ok "node $(node -v)"
    # rea global: o registro do MCP aponta para ele; pelo npx apontaria para o cache do npm, que some
    if npm i -g rea-agents@latest >/dev/null 2>&1; then ok "rea $(rea --version 2>/dev/null | tail -1)"
    else aviso "npm não instalou o rea-agents; rode depois: npm i -g rea-agents@latest"; fi
  else
    aviso "nvm não instalou o Node $NODE_VERSION (veja as mensagens acima); siga sem ele e rode de novo depois"
  fi
  set -eu
  GHIDRA_DIR="$(ls -d "$OPT"/ghidra_12.2*_PUBLIC 2>/dev/null | head -1 || true)"
  if [[ -z "$GHIDRA_DIR" ]]; then
    url="${GHIDRA_ZIP_URL:-$(curl -fsSL https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/tags/Ghidra_12.2_build \
      | grep -o '"browser_download_url": *"[^"]*\.zip"' | head -1 | cut -d'"' -f4)}"
    if [[ -n "$url" ]]; then
      tmp="$(mktemp -d)"; curl -fsSL -o "$tmp/ghidra.zip" "$url"; unzip -oq "$tmp/ghidra.zip" -d "$OPT"; rm -rf "$tmp"
      GHIDRA_DIR="$(ls -d "$OPT"/ghidra_12.2*_PUBLIC | head -1)"
    else
      aviso "não achei o zip do Ghidra 12.2; rode de novo com GHIDRA_ZIP_URL=<link do zip>"
    fi
  fi
  if [[ -n "$GHIDRA_DIR" ]]; then
    grep -q GHIDRA_INSTALL_DIR "$ENV_FILE" || echo "export GHIDRA_INSTALL_DIR=\"$GHIDRA_DIR\"" >> "$ENV_FILE"
    ok "GHIDRA_INSTALL_DIR=$GHIDRA_DIR"
    # extensão ghidra-snes (processador 65816 + loader LoROM): vem do Ghidra da pasta do Windows
    snes_ext="$(ls -d "${TOPRACER_WIN:-/nonexistent}"/tools/ghidra_12.2_PUBLIC/Ghidra/Extensions/ghidra-snes-* 2>/dev/null | head -1 || true)"
    if [[ -d "$GHIDRA_DIR/Ghidra/Extensions/$(basename "${snes_ext:-x}")" ]]; then
      ok "extensão $(basename "$snes_ext") já instalada"
    elif [[ -n "$snes_ext" ]]; then
      cp -r "$snes_ext" "$GHIDRA_DIR/Ghidra/Extensions/" && rm -f "$GHIDRA_DIR/Ghidra/Extensions/$(basename "$snes_ext")"/data/languages/*.lock
      ok "extensão $(basename "$snes_ext") instalada (ROM do SNES no Ghidra: tools/analise-original/ghidra/)"
    else
      aviso "extensão ghidra-snes não encontrada em \$TOPRACER_WIN/tools/ghidra_12.2_PUBLIC/Ghidra/Extensions (só faz falta para ler a ROM no Ghidra)"
    fi
  fi
  echo "    Falta registrar a REA nos clientes (num terminal novo, sem Claude Desktop):"
  echo "      rea setup --client claude_code --client vscode --client copilot_cli --yes && rea doctor"
  echo "    Se ele responder needs_human por um registro \"rea\" antigo (do npx), apague essa entrada"
  echo "    em ~/.claude.json, ~/.config/Code/User/mcp.json e ~/.copilot/mcp-config.json e rode de novo."
  echo "    Lembrete: a REA não lê o 65816 do SNES; o código da ROM vai pelo Ghidra direto (tools/analise-original/ghidra/)."
else
  etapa "6/7 REA: pulada (rode com --rea se precisar)"
fi

# --- 7. Projeto -------------------------------------------------------------------------------
etapa "7/7 Importando o projeto no Godot (headless)"
"$GODOT" --headless --path "$REPO" --import >/dev/null 2>&1 || true
ok "importado"

printf '\n\033[1;32mPronto.\033[0m Abra um terminal novo (ou rode: . %s) e confira tudo com:\n' "$ENV_FILE"
echo "    bash tools/wsl/testar.sh"
