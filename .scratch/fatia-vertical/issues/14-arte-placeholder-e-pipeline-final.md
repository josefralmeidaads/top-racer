Status: ready-for-agent
Type: feature
Blocked by: 03
Spec: ../spec.md

# 14 — Arte gerada por script e pipeline final

## O que construir
Decisão Q16 / ADR-0006. Portar e adaptar o pipeline de arte do projeto `josefralmeidaads/scanline-racer` (branch `wip/car-classes`, `tools/art/`: `pixel_canvas.gd`, painters, `check_palette.gd`, `check_anchor.gd`, `check_tiling.gd`, `generate.ps1 -Verify`) para o TOP_RACER: paleta única em `assets/palette/`; 4 carros **nossos** vistos de trás em tamanhos discretos para a metade de 112 linhas; cactos, placas de curva com chevrons, céu/dunas em parallax do deserto; cena de pit vista de cima. `assets/sprites/README.md` com nomes, tamanhos e âncoras. Retoques manuais opcionais no Pixelorama.

## Critérios de aceite
- `generate.ps1 -Verify` passa: determinismo, só cores da paleta, fundos encaixam, âncoras dos carros corretas.
- Nenhum sprite copia carro, logo, pista ou HUD do original ou de marcas reais.
- O jogo usa os sprites gerados no lugar dos placeholders sem mudar código (nomes estáveis).

## Godot structure

### Scene tree
    (sem cena nova: tools/art/*.gd rodam com `--script`; os sprites entram no SpritePool e na PitScene existentes)

## Comments
