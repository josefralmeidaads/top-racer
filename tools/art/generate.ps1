# Regera toda a arte e valida: determinismo (duas gerações idênticas, com -Verify),
# paleta e emenda dos fundos.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools/art/generate.ps1 [-Verify]
param([switch]$Verify)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Push-Location $root
try {
    . (Join-Path $root "tools/godot-path.ps1")
    function Invoke-Godot([string]$script) {
        & $GodotBin --headless --path . --script $script | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "$script falhou (código $LASTEXITCODE)" }
    }
    function Get-Hashes {
        Get-ChildItem assets/sprites, assets/palette, assets/fonts -Recurse -File -Include *.png, *.hex, *.gpl, *.fnt |
            Sort-Object FullName | ForEach-Object { (Get-FileHash $_.FullName -Algorithm SHA256).Hash + "  " + $_.FullName }
    }
    & $GodotBin --headless --path . --import | Out-Null
    Invoke-Godot res://tools/art/gen_sprites.gd
    Invoke-Godot res://tools/art/make_hud_font.gd
    if ($Verify) {
        $first = Get-Hashes
        Invoke-Godot res://tools/art/gen_sprites.gd
        Invoke-Godot res://tools/art/make_hud_font.gd
        $diff = Compare-Object $first (Get-Hashes)
        if ($diff) { $diff | Out-Host; throw "Determinismo FALHOU: os arquivos mudaram entre duas gerações." }
        Write-Host "Determinismo ok: $($first.Count) arquivos idênticos em duas gerações."
    }
    & $GodotBin --headless --path . --import | Out-Null
    Invoke-Godot res://tools/art/make_desert_theme.gd
    Invoke-Godot res://tools/art/make_rio_theme.gd
    Invoke-Godot res://tools/art/make_weathers.gd
    Invoke-Godot res://tools/art/make_car_sheet.gd
    Invoke-Godot res://tools/art/check_palette.gd
    Invoke-Godot res://tools/art/check_tiling.gd
} finally { Pop-Location }
