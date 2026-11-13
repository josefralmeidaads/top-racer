---
name: pseudo3d-road
description: Pista pseudo-3D estilo corrida de 16 bits no Godot 4 (2D): segmentos, projeção, curvas, elevação, sprites escalados, parallax, pit lane e tela dividida. Use ao implementar ou depurar o render da pista, a câmera, objetos de beira ou a posição do carro na pista no TOP_RACER.
---

# Pista pseudo-3D (TOP_RACER)

Decisão de arquitetura: `docs/adr/0001-pista-pseudo-3d-por-segmentos.md`. Referência do visual a alcançar: `docs/referencia/analise-top-gear.md` §8. Nada de 3D real, `VehicleBody3D` ou física 3D.

## Modelo de dados

- `TrackData` (`Resource`): `segments: Array[SegmentData]`, `laps`, `theme`, `pit_entry_segment`, `pit_exit_segment`, `lap_length_km`.
- `SegmentData` (`Resource` ou struct compacta): `curve` (deslocamento lateral por segmento, + = direita), `hill` (variação de altura), `sprites` (lista de objetos de beira: tipo + offset lateral), `surface` (asfalto/pit) e `lane_count`.
- O comprimento de segmento é fixo (`SEGMENT_LENGTH`, ex.: 200 unidades de mundo). O tamanho da pista é `segments.size() * SEGMENT_LENGTH`, e a posição Z dá a volta no final.
- Construa pistas por **trechos** (`add_straight(n)`, `add_curve(n, força)`, `add_hill(n, altura)`), com entrada e saída suavizadas (ease-in/out) para não ter "quinas".

## Projeção (por segmento)

Câmera: altura `camera_height`, profundidade `camera_depth = 1 / tan(fov/2)`, posição `(player_x * road_width, camera_height + altura_do_chão, position_z)`.

Para cada ponto do mundo `(wx, wy, wz)`:
```
cx = wx - cam.x ; cy = wy - cam.y ; cz = wz - cam.z      # cz > 0
scale = camera_depth / cz
sx = round(W/2 + scale * cx * W/2)
sy = round(H/2 - scale * cy * H/2)
sw = round(scale * road_width * W/2)                      # meia largura da pista na tela
```
`W, H` = 256 e altura da área de jogo (224 em tela cheia, 112 por jogador em tela dividida).

## Curvas e elevação (truque clássico)

- Desenhe de perto para longe acumulando: `x += dx; dx += segment.curve`. Cada segmento seguinte é deslocado pelo `x` acumulado. Isso cria a curva sem trigonometria.
- Desenhe também de **perto para longe** controlando `max_y` (o menor y desenhado até agora): pule segmentos cujo topo projetado fique abaixo de `max_y`. Isso é o *clipping* de morros.
- Depois, sprites e carros de **longe para perto** (algoritmo do pintor).

## Como desenhar cada segmento

Trapézio entre a borda de baixo (perto) e a de cima (longe), em 3 camadas:
1. **Grama/terreno**: faixa da largura da tela inteira, com 2 tons alternando a cada `rumble_length` segmentos.
2. **Zebra**: trapézio um pouco mais largo que a pista, vermelho/branco alternado.
3. **Asfalto**: 2 tons alternados (dá a sensação de velocidade), mais as **faixas centrais** tracejadas nos segmentos claros.

No Godot: um único nó `Node2D` com `_draw()` usando `draw_colored_polygon` (4 pontos) por camada e segmento, com `queue_redraw()` a cada frame. Para ~200 segmentos visíveis é leve. Se precisar, troque por um `MeshInstance2D` com `ArrayMesh` reconstruído por frame.

## Sprites de beira e carros

- Escala do sprite = `scale` do segmento × fator do tipo. Posição: `sx + scale * sprite.offset * road_width * W/2`.
- Corte o sprite pelo `clip_y` do segmento que o cobre (morros na frente).
- Use `Sprite2D` em pool (crie uma vez e reutilize), `texture_filter = NEAREST` e escala em passos discretos para manter o pixel art nítido.

## Física acoplada ao render (ver `docs/adr/0004-…`)

- `player_x` é a posição lateral em larguras de pista (−1 = borda esquerda, +1 = borda direita).
- Força centrífuga: `player_x -= dx_do_segmento_atual * velocidade_normalizada * CENTRIFUGAL`. É o que tira o carro da pista quando ele não esterça (comportamento medido no original).
- Fora da pista (`abs(player_x) > 1`): teto de velocidade (≈66 km/h no original) e desaceleração.
- Colisão com sprite de beira ou carro: compare a sobreposição lateral no **mesmo segmento** e aplique perda de velocidade + empurrão lateral que decai em ~0,7 s.

## Parallax do fundo

Duas ou três camadas de céu/horizonte (`Parallax2D` ou `TextureRect` com `region_rect`). Desloque o `offset.x` proporcionalmente a `dx` do segmento do jogador × velocidade, e o `offset.y` com a altura da câmera.

## Pit lane

Segmentos com `surface = PIT` no lado direito, entre `pit_entry_segment` e `pit_exit_segment`. Se `player_x` passar de um limiar nesse trecho, troque para a **cena de pit vista de cima** (cena separada), reabasteça e devolva o carro na saída do pit.

## Tela dividida

Dois `SubViewport` (256×112) com a mesma `TrackData`. Cada um tem a sua câmera (`position_z` e `player_x` do respectivo jogador), e o HUD fica dentro de cada `SubViewport`.

## Testes (GUT, headless)

- Projeção: um ponto no centro da pista e à frente da câmera cai em `sx = W/2`; a escala cai com a distância.
- Curva acumulada: uma reta mantém `x = 0`; uma curva à direita desloca segmentos distantes para a direita.
- Centrífuga: numa curva, sem esterçar e em alta velocidade, `abs(player_x)` cresce até sair da pista.
- Volta: `position_z` passa do comprimento da pista → `lap += 1` e Z dá a volta.
