# primeira-vez.ps1 - prepara o TOP_RACER no Windows para o fluxo WSL + VS Code + Claude Code.
# Rode no PowerShell (ou no terminal do VS Code), na pasta do projeto, depois do git pull:
#   cd C:\Users\Jose\Documents\TOP_RACER
#   git checkout main; git pull --ff-only origin main
#   powershell -ExecutionPolicy Bypass -File .\tools\wsl\primeira-vez.ps1          # essencial
#   powershell -ExecutionPolicy Bypass -File .\tools\wsl\primeira-vez.ps1 -Rea     # + Node/JDK/Ghidra
# Faz: confere o WSL/Ubuntu, instala as extensoes do VS Code (lado Windows), instala os pacotes do
# Ubuntu como root (sem pedir senha), clona ~/top-racer no WSL, roda o setup e os 389 testes,
# e abre o VS Code no WSL. Pode rodar de novo: so faz o que faltar. Guia: docs/ambiente-wsl.md

param(
    [switch]$Rea,
    [string]$Distro = ''
)

$ErrorActionPreference = 'Stop'
$projeto = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$env:WSL_UTF8 = '1'   # saida do wsl.exe em UTF-8 (sem os nulos do UTF-16)

function Etapa($t) { Write-Host "`n==> $t" -ForegroundColor Cyan }
function Ok($t)    { Write-Host "    ok: $t" -ForegroundColor Green }
function Aviso($t) { Write-Host "    aviso: $t" -ForegroundColor Yellow }

# --- 1. WSL e Ubuntu ------------------------------------------------------------------------
Etapa '1/5 WSL e Ubuntu'
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    throw 'WSL nao encontrado. Rode como Administrador: wsl --install -d Ubuntu ; reinicie e rode este script de novo.'
}
$distros = @(wsl.exe -l -q 2>$null | ForEach-Object { ($_ -replace "`0", '').Trim() } | Where-Object { $_ })
if (-not $Distro) { $Distro = $distros | Where-Object { $_ -match '^Ubuntu' } | Select-Object -First 1 }
if (-not $Distro) {
    Aviso 'Nenhum Ubuntu no WSL.'
    Write-Host '    1) PowerShell como Administrador:  wsl --install -d Ubuntu'
    Write-Host '    2) Reinicie o PC, abra "Ubuntu" no menu Iniciar e crie o usuario e a senha.'
    Write-Host '    3) Rode este script de novo.'
    exit 1
}
$usuario = (wsl.exe -d $Distro -- whoami 2>$null | Out-String).Trim()
if (-not $usuario -or $usuario -eq 'root') {
    Aviso "O $Distro ainda nao tem usuario comum. Abra '$Distro' no menu Iniciar, crie o usuario e rode de novo."
    exit 1
}
Ok "$Distro (usuario $usuario)"

# --- 2. Extensoes do VS Code (lado Windows) -------------------------------------------------
Etapa '2/5 Extensoes do VS Code (lado Windows)'
$code = Get-Command code -ErrorAction SilentlyContinue
if ($code) {
    $instaladas = @(& code --list-extensions 2>$null)
    foreach ($e in 'ms-vscode-remote.remote-wsl', 'anthropic.claude-code', 'geequlim.godot-tools', 'ms-python.python') {
        if ($instaladas -contains $e) { Ok "$e (ja instalada)" }
        else { & code --install-extension $e --force | Out-Null; Ok "$e instalada" }
    }
} else {
    Aviso "comando 'code' fora do PATH: instale as extensoes WSL, Claude Code e godot-tools pelo VS Code."
}

# --- 3. Pacotes do Ubuntu (como root, sem senha) --------------------------------------------
Etapa '3/5 Pacotes do Ubuntu (apt, como root)'
$args3 = @('-d', $Distro, '-u', 'root', '--cd', $projeto, '--', 'bash', 'tools/wsl/setup.sh', '--pacotes')
if ($Rea) { $args3 += '--rea' }
& wsl.exe @args3
if ($LASTEXITCODE -ne 0) { throw 'Falhou a instalacao dos pacotes do Ubuntu (veja as mensagens acima).' }

# --- 4. Clone, setup e testes (como o seu usuario) ------------------------------------------
Etapa '4/5 Clone ~/top-racer, setup e testes (pode levar uns 5 min na primeira vez)'
$args4 = @('-d', $Distro, '--cd', $projeto, '--', 'bash', 'tools/wsl/primeira-vez.sh')
if ($Rea) { $args4 += '--rea' }
& wsl.exe @args4
if ($LASTEXITCODE -ne 0) { throw 'O setup ou os testes falharam no WSL (veja as mensagens acima).' }

# --- 5. Abrir o VS Code no WSL --------------------------------------------------------------
Etapa '5/5 Abrindo o VS Code no WSL (~/top-racer)'
if ($code) {
    & wsl.exe -d $Distro -- bash -lc 'cd ~/top-racer && code .'
    Ok 'Na janela nova (canto inferior esquerdo: "WSL: Ubuntu"), aceite as extensoes recomendadas'
    Write-Host '       e instale o Claude Code nela ("Install in WSL"). Depois cole o prompt de retomada local do HANDOFF.md.'
} else {
    Write-Host '    No Ubuntu: cd ~/top-racer && code .'
}
if ($Rea) { Write-Host "`n    REA: falta registrar nos clientes, num terminal novo do WSL: rea setup --client claude_code --client vscode --client copilot_cli --yes" }
Write-Host "`nPronto." -ForegroundColor Green
