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

### 2026-11-13 — parte antecipada (Claude, pedido do usuário)
- Pipeline portado do `scanline-racer`: `PixelCanvas`, `PixelFont`, paleta própria `TopRacerPalette` (44 cores, 5 bits por canal), verificadores de paleta, emenda e determinismo (`tools/art/generate.ps1 -Verify` / `generate.sh --verify`).
- Deserto pronto: céu com sol, nuvens, cidade e serra, mesas e dunas em 4 camadas; 3 cactos, pedra, arbusto, poste, placas de curva e do pit, 3 outdoors. Tema gerado por `tools/art/make_desert_theme.gd`.
- **Falta neste ticket:** os 4 carros vistos de trás (vários tamanhos e quadros de curva), a cena de pit vista de cima e a fonte do HUD.

### 2026-11-14 — carros feitos (Claude)
- Os 4 carros vistos de trás estão prontos (`tools/art/car_model.gd` + `car_art.gd`, folhas `cars/<id>_rear.png` e `resources/cars/<id>.tres`), com quadros de curva, subida/descida, pneu, freio e sujeira; README dos sprites atualizado.
- **Falta neste ticket:** tamanhos menores dos carros para os rivais ao longe, checagem de âncora dos carros no `--verify`, a cena de pit vista de cima e a fonte do HUD.
