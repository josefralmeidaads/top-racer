Status: done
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

### 2026-11-13 — implementado (Claude)
- `RoadProjection` (funções puras, `scripts/render/`): projeção com pixel quadrado, curva por `dx` acumulado, clipping de morro por `max_y`, corte no plano próximo (sem buraco no pé da tela) e volta da pista. `RoadStrip` reaproveitados entre quadros.
- `RoadRenderer` (`_draw`): chão em 2 tons, zebra, asfalto em 2 tons, faixas tracejadas e pit lane à direita. Desenha todo o chão e depois todo o asfalto, de longe para perto, com `draw_primitive` (sem triangular, sem frestas).
- `RoadView` (`scenes/road_view.tscn`): `Sky` e `Horizon` (`Parallax2D`), `Road` e `SpritePool` (160 `Sprite2D` criados no `_ready`, escala em passos de 1/8, cortados pelo morro da frente). **Desvio da árvore do ticket:** Sky/Road/SpritePool ficam numa cena própria instanciada em cada `SubViewport`, em vez de soltos dentro dele.
- `race.tscn`: `TopView` e `BottomView`, cada um com `SubViewport` 256×112 e uma `RoadView`; câmeras a 180 km/h em Las Vegas (a de baixo 30 m à frente, deslocada para a esquerda). `main.tscn` instancia a corrida.
- Parâmetros visuais em `RoadViewSettings` (`resources/road_view_padrao.tres`); cores e arte do tema em `RoadTheme` (`resources/themes/desert.tres`). Arte placeholder por `tools/art/gen_placeholders.gd`.
- Aceite: 14 testes novos (12 de projeção + 2 de cena), 35 no total; clipe `--write-movie` de 10 s (600 quadros) revisado quadro a quadro, sem artefatos; ~100 FPS em renderização por software (llvmpipe, 2 núcleos, janela 1024×896); `smell_check` sem achados.
