# Define $GodotBin com o executavel do Godot 4.7.x desta maquina.
# Uso (na raiz do projeto):
#   . .\tools\godot-path.ps1
#   & $GodotBin --path .                      # abre o jogo
#   & $GodotBin --path . --editor             # abre o editor
#   & $GodotBin --headless --path . --quit    # checa/importa o projeto sem janela
#
# Ordem de busca: variavel GODOT_BIN, depois Godot_v4.7*_win64*.exe em pastas
# comuns (preferindo a versao _console), depois o PATH.
# Para fixar o caminho:  setx GODOT_BIN "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"

$GodotBin = $null

if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) {
    $GodotBin = $env:GODOT_BIN
}

if (-not $GodotBin) {
    $roots = @(
        "$env:USERPROFILE\tools",
        "$env:USERPROFILE\Desktop",
        "$env:USERPROFILE\Downloads",
        "$env:USERPROFILE\Documents",
        "$env:LOCALAPPDATA\Programs",
        "$env:LOCALAPPDATA\Microsoft\WinGet",
        "$env:USERPROFILE\scoop\apps",
        "C:\Program Files",
        "C:\tools",
        "C:\Godot"
    ) | Where-Object { Test-Path $_ }

    $found = foreach ($r in $roots) {
        Get-ChildItem -Path $r -Filter 'Godot_v4.7*_win64*.exe' -Recurse -Depth 4 -File -ErrorAction SilentlyContinue
    }
    $found = $found | Sort-Object @{ Expression = { $_.Name -like '*_console.exe' }; Descending = $true }, @{ Expression = { $_.Name }; Descending = $true }
    if ($found) { $GodotBin = ($found | Select-Object -First 1).FullName }
}

if (-not $GodotBin) {
    $cmd = Get-Command godot*, Godot* -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $GodotBin = $cmd.Source }
}

if ($GodotBin) {
    Write-Host "Godot: $GodotBin"
} else {
    Write-Warning "Godot 4.7 nao encontrado. Defina GODOT_BIN com o caminho do executavel."
}
