Status: ready-for-agent
Type: feature
Blocked by: 02
Spec: ../spec.md

# 03 — Render pseudo 3d da pista

## O que construir
Implementar o render da skill `pseudo3d-road`: segmentos projetados, asfalto com 2 tons, zebras, faixa central, grama alternada, curvas por `dx` acumulado, morros com clipping e céu/horizonte em parallax. A câmera percorre a pista em velocidade fixa (sem carro ainda). **Tela sempre dividida (ADR-0005)**: duas metades 256×112, cada uma um `SubViewport` com a sua câmera; o renderer recebe a altura útil como parâmetro.

## Critérios de aceite
- Teste GUT da projeção: um ponto central à frente cai em x=128; a escala cai com a distância.
- Clipe `--write-movie` de 10 s percorrendo a pista sem artefatos.
- Pelo menos 60 FPS em 256×224.

## Godot structure

### Scene tree
    Race (Node2D, race.tscn, race.gd)
    ├── TopView (SubViewportContainer > SubViewport 256×112)   ← jogador 1
    ├── BottomView (SubViewportContainer > SubViewport 256×112) ← rival / jogador 2
    └── (dentro de cada SubViewport:)
    ├── Sky (Parallax2D)            ← 2–3 camadas, offset.x segue a curvatura
    ├── Road (Node2D, road_renderer.gd)   ← _draw() por segmento
    └── SpritePool (Node2D)         ← Sprite2D reutilizados, criados 1x no _ready

(Complete Primitives / Signals and calls / Data / Motion conforme `.agents/skills/godot/references/ticket-section.md` ao pegar o ticket.)

## Comments
