Status: ready-for-agent
Type: feature
Blocked by: 05, 06, 09
Spec: ../spec.md

# 10 — Hud completo

## O que construir
HUD da análise §7, com visual próprio, **um por metade da tela dividida (ADR-0005), desenhado para 256×112**: mini-mapa com pontos dos carros e do rival, barra de rotação, velocidade (km/h/mph), cronômetro, combustível (pisca abaixo de 25%), nitros, marcha (AUTO/MANUAL) e posição, além dos avisos centrais.

## Critérios de aceite
- Todos os elementos visíveis em 256×224 sem sobreposição.
- Snapshot test do HUD em estados-chave (largada, pane seca, último nitro).

## Godot structure

### Scene tree
    Hud (CanvasLayer, hud.tscn, hud.gd)
    ├── Minimap (Control, minimap.gd)          ← desenha o traçado 1x e os pontos por frame
    ├── RpmBar (TextureProgressBar)
    ├── Speed (Label) / Timer (Label)
    ├── Fuel (TextureProgressBar)
    ├── Nitro (HBoxContainer) / Gear (Label) / Position (Label)
    └── Banner (Label)                          ← avisos; Tween de entrada/saída

(Complete Primitives / Signals and calls / Data / Motion conforme `.agents/skills/godot/references/ticket-section.md` ao pegar o ticket.)

## Comments
