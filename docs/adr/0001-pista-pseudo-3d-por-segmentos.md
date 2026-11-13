# ADR-0001: Pista pseudo-3D por segmentos, desenhada em 256×224

**Status:** aceita (provisória até a confirmação da Q4 no grill-me)

## Contexto
O original desenha a pista linha a linha, com faixas alternadas, zebras, sprites escalados e fundo em parallax (`docs/referencia/analise-top-gear.md` §8). O projeto já roda em 256×224 com escala inteira.

## Decisão
- A pista é uma lista de **segmentos** (comprimento fixo, curva, elevação). A câmera fica numa posição Z ao longo da pista e projeta os segmentos visíveis em perspectiva, de longe para perto.
- O desenho é feito por um nó 2D próprio (`_draw` com polígonos por segmento) dentro do viewport 256×224. Sem 3D real e sem física 3D.
- Objetos de beira e carros são `Sprite2D`s escalados pela projeção do segmento em que estão.
- O fundo (céu e horizonte) é uma camada de parallax que desliza conforme a curvatura acumulada.

## Consequências
- A física do carro é **1D ao longo da pista + 1D lateral**. Os scripts de `VehicleBody3D` da skill `godot-genre-racing` **não se aplicam**: use dela só o gerenciador de corrida, as voltas, a IA e o HUD.
- Guia técnico na skill do projeto `pseudo3d-road`.
