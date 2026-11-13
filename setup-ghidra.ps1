# setup-ghidra.ps1
# Liga o Ghidra 12.2 (ja extraido em tools\) a REA:
#   1. Grava GHIDRA_INSTALL_DIR nas variaveis do seu usuario (permanente)
#   2. Roda "npx rea-agents setup" com JAVA_HOME apontando para o JDK 25 portatil
#      SO neste processo, para o registro da REA herdar isso sem mudar o Java do sistema
#   3. Roda "npx rea-agents doctor"
#
# Como rodar (na raiz do TOP_RACER):
#   powershell -ExecutionPolicy Bypass -File .\setup-ghidra.ps1
#
# No setup da REA, marque Claude Code, GitHub Copilot CLI e VS Code (NAO marque Claude Desktop).

$ErrorActionPreference = 'Stop'
$projeto = $PSScriptRoot
Set-Location $projeto

$ghidra = Join-Path $projeto 'tools\ghidra_12.2_PUBLIC'
$jdk    = Join-Path $projeto 'tools\jdk-25.0.5+8'

if (-not (Test-Path (Join-Path $ghidra 'ghidraRun.bat'))) { throw "Ghidra nao encontrado em $ghidra" }
if (-not (Test-Path (Join-Path $jdk 'bin\java.exe')))      { throw "JDK 25 nao encontrado em $jdk" }

Write-Host "==> Java do Ghidra:" -ForegroundColor Cyan
& (Join-Path $jdk 'bin\java.exe') -version

setx GHIDRA_INSTALL_DIR "$ghidra" | Out-Null
$env:GHIDRA_INSTALL_DIR = $ghidra
$env:JAVA_HOME = $jdk
Write-Host "==> GHIDRA_INSTALL_DIR = $ghidra" -ForegroundColor Green

Write-Host "==> npx rea-agents setup  (marque Claude Code, GitHub Copilot CLI e VS Code; NAO marque Claude Desktop)" -ForegroundColor Cyan
npx -y rea-agents@latest setup

Write-Host "==> npx rea-agents doctor" -ForegroundColor Cyan
npx -y rea-agents@latest doctor
