# setup-top-racer.ps1
# Prepara o projeto TOP_RACER:
#   1. Instala e ativa via nvm a versao do Node pedida no .nvmrc (24.22.1, exigida pelo REA)
#   2. Copia as skills de .agents\skills para .claude\skills (para o Claude Code)
#   3. Roda "npx rea-agents setup"
#
# Como rodar (PowerShell, de preferencia como Administrador por causa do "nvm use"):
#   cd C:\Users\Jose\Documents\TOP_RACER
#   powershell -ExecutionPolicy Bypass -File .\setup-top-racer.ps1

$ErrorActionPreference = 'Stop'
$projeto = $PSScriptRoot
Set-Location $projeto

# --- 1. Node via nvm -------------------------------------------------------
$versao = (Get-Content (Join-Path $projeto '.nvmrc') -Raw).Trim()
Write-Host "==> Node exigido pelo projeto: $versao" -ForegroundColor Cyan

if (-not (Get-Command nvm -ErrorAction SilentlyContinue)) {
    throw "nvm nao encontrado no PATH. Abra um novo PowerShell (ou reinstale o nvm-windows) e tente de novo."
}

nvm install $versao
if ($LASTEXITCODE -ne 0) { throw "nvm install $versao falhou." }
nvm use $versao
if ($LASTEXITCODE -ne 0) { throw "nvm use $versao falhou. Rode este script num PowerShell como Administrador." }

$atual = (node -v).Trim()
Write-Host "==> node ativo: $atual  |  npm: $((npm -v).Trim())" -ForegroundColor Green
if ($atual -ne "v$versao") {
    throw "O node ativo ($atual) nao e o v$versao. Feche e reabra o PowerShell e rode o script de novo."
}

# --- 2. Skills para o Claude Code ------------------------------------------
$origem  = Join-Path $projeto '.agents\skills'
$destino = Join-Path $projeto '.claude\skills'
New-Item -ItemType Directory -Force $destino | Out-Null
Get-ChildItem $origem -Directory | ForEach-Object {
    Copy-Item $_.FullName -Destination $destino -Recurse -Force
    Write-Host "    skill copiada: $($_.Name)"
}
Write-Host "==> Skills disponiveis em .claude\skills e .agents\skills" -ForegroundColor Green

# --- 3. REA -----------------------------------------------------------------
Write-Host "==> Iniciando: npx rea-agents setup (escolha seus agentes e aprove as mudancas)" -ForegroundColor Cyan
npx -y rea-agents@latest setup
