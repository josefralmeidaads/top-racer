# Sprites

Toda a arte é **gerada por script** (ADR-0006), no modelo do pipeline do `scanline-racer`: `PixelCanvas` indexado (só índices da paleta, nada é misturado), dithering Bayer no lugar de degradê, contorno em `ink` nos objetos, sementes fixas. Traço em 1× com detalhe (contorno fino, 3–4 tons por material), no nível dos sprites do `scanline-racer`; a pedra e a rocha grande usam o pintor de rocha dele (facetas, rachaduras, estratos). 

**Tamanhos prontos (sem distorção).** Como nos cartuchos, cada objeto de beira e cada quadro da palha seca existe em vários tamanhos pré-desenhados: `roadside/<tipo>/100.png` (original), `088`, `075`, `063`, `050`, `044`, `038`, `031`, `025`, `019`, `013` (percentual). Cada redução tira o contorno, reduz o corpo pela cor mais frequente de cada bloco e refaz o contorno de 1 px (`PixelCanvas.reduced`); se sair em mais pedaços que o original, refaz engrossando os traços finos, e um tamanho que ainda assim se parta não é publicado. `tests/unit/test_sprite_art.gd` garante que todo tamanho é uma peça só com contorno inteiro. No jogo, `SpriteSizes.pick` escolhe o maior tamanho que cabe e o `RoadsideRenderer` desenha em 1:1, num retângulo de pixels inteiros; perto da câmera, só amplia o original por múltiplos inteiros. Assim os contornos nunca se desencontram. Cada objeto ganha uma sombra elíptica sob o pé (cor `sand_shadow`), para a direita (a luz vem do alto à esquerda), que o crava no chão.

> Testado e descartado em 2026-11-13: arte em meia resolução ampliada 2× e grão na areia/asfalto deixaram tudo pixelado demais na comparação lado a lado com a referência gravada; o original usa chão e asfalto lisos com listras de dois tons.

**Não edite os PNGs à mão**: mude o painter e gere de novo. Nomes e tamanhos são estáveis; arte nova pode substituir um arquivo sem mexer em código, desde que mantenha tamanho e âncora.

## Gerar e validar

```powershell
# Windows: gera tudo, verifica determinismo (duas gerações idênticas), paleta e emenda
powershell -NoProfile -ExecutionPolicy Bypass -File tools/art/generate.ps1 -Verify
```
```bash
# Linux
GODOT=/caminho/godot tools/art/generate.sh --verify
```

| Script | Papel |
|---|---|
| `scripts/art/top_racer_palette.gd` | `TopRacerPalette`: a paleta única (44 cores, 5 bits por canal como no SNES) |
| `scripts/art/pixel_canvas.gd` | `PixelCanvas`: canvas indexado, dithering Bayer 4×4, faixas com dithering, contorno, espelho |
| `scripts/art/pixel_font.gd` | `PixelFont`: nossas letras em pixel (`SMALL` 3×5, `SIGN`, `HUD` 5×7) |
| `tools/art/gen_sprites.gd` | Entrada: escreve todos os sprites, exporta a paleta e a prévia `assets/preview/desert_sheet.png` |
| `tools/art/desert_background.gd` | Céu com sol, nuvens, cidade e serra ao longe, mesas e dunas (512 px, emendam sem costura) |
| `tools/art/desert_props.gd` | Cactos (3), pedra e rocha grande, arbusto, poste, placas de curva e do pit, outdoors, palha seca (4 quadros) |
| `tools/art/make_desert_theme.gd` | Gera `resources/themes/desert.tres` (cores do chão da paleta, camadas, alturas dos objetos) |
| `tools/art/car_art.gd` | Carro do jogador visto de trás (placeholder do ticket 04) e a baforada `puff` das partículas dos pneus |
| `tools/art/check_palette.gd` | Verificador: todo pixel é transparente ou uma cor da paleta |
| `tools/art/check_tiling.gd` | Verificador: cada camada pintada em x e x + 512 bate pixel a pixel |

Regras de todo sprite: pixels duros, sem anti-aliasing, blur, degradê suave ou sombra suave; fundo transparente (menos `desert_sky.png`, a camada de trás, opaca); só cores da paleta; luz do alto à esquerda.

## Composição (referência de Las Vegas, gravada no emulador)

Medida nos quadros gravados em 2026-11-13, só proporções, nunca pixels ou cores: em cada metade de 112 linhas o horizonte fica na linha ~30 (27%), a faixa de céu tem ~12 linhas, e a pista mede ~108 px na linha 60, ~180 px na 80 e a tela inteira no pé. Por isso `RoadViewSettings.horizon_ratio` = 0,27 e `camera_height_m` = 2,8 m (meia largura 5 m), e as camadas de fundo cabem em ~30 linhas.

## Fundo (`background/`)

Pé de cada camada encostado no horizonte; repetem na horizontal a cada 512 px.

| Arquivo | Tamanho | Desliza nas curvas | Uso |
|---|---|---|---|
| `desert_sky.png` | 512×64 | 0,15 | céu em faixas com dithering e sol (opaco; as 32 linhas de cima só aparecem em tela cheia) |
| `desert_clouds.png` | 512×28 | 0,3 + vento 2 px/s | nuvens achatadas, 8 px acima do horizonte |
| `desert_far.png` | 512×32 | 0,5 | serra azulada pela névoa e cidade com torres (desenho nosso) |
| `desert_near.png` | 512×22 | 1,0 | mesas de rocha vermelha e dunas |

## Chão

Sem textura: o `RoadRenderer` desenha a pista linha a linha com cores lisas da paleta e alterna os dois tons (chão, asfalto e zebra) a cada `stripe_length_m` = 2,5 m no mundo, como na referência gravada. Zebra com 8% da meia largura da pista e faixas centrais com 3%.

## Efeitos (`effects/`)

| Arquivo | Tamanho | Uso |
|---|---|---|
| `tumbleweed_0/` … `tumbleweed_3/` | 16×16 (original) | palha seca rolando pela pista (0,9 m), quadros da rotação, cada um com seus tamanhos |

A poeira (`CPUParticles2D` na `RoadView`, cor `sand_light`) e o tremor de calor (`shaders/heat_haze.gdshader`, desloca linhas inteiras de pixels perto do horizonte) não têm sprite. O calor é desenhado depois da pista e do fundo e **antes** dos objetos: só o asfalto e as serras tremem; os sprites ficam intactos.

## Partículas (`particles/`)

| Arquivo | Tamanho | Uso |
|---|---|---|
| `raindrop.png` | 1×4 | pingo de chuva (diagonal) |
| `splash.png` | 3×2 | respingo no asfalto |
| `snowflake.png` | 2×2 | floco de neve |
| `puff.png` | 4×4 | baforada branca (máscara): a partícula tinge com uma cor da paleta (fumaça do pneu, areia, água) |

## Carro do jogador (`cars/player_rear.png`)

Placeholder do ticket 04 (os 4 carros finais são do ticket 14): cupê esportivo em cunha visto de trás, desenho nosso, sem marca nem modelo real. Folha de 6×4 quadros de 52×30, pé do carro na base do quadro, desenhado em 1:1 a `RoadViewSettings.car_distance_m` (3,8 m) da câmera.

- Coluna = (inclinação + 1) × 2 + fase do pneu: inclinação −1/0/+1 vira a carroceria e mostra a lateral; o **pneu é largo e baixo** sob o para-choque, com a banda de rodagem em 2 fases que alternam conforme a velocidade (até 18 Hz), como a composição observada no original (só comportamento, ADR-0002).
- Linha 0 normal, 1 freando (luz de freio e 3ª luz), 2 pneu sujo de grama, 3 sujo e freando.
- Cores próprias: `car_red_light` (brilho), `tail_light` (lanterna: apagada de dia, acesa à noite e na chuva pela troca de paleta) e `brake_light` (sempre acesa).

Partículas dos pneus (`scenes/player_car.tscn`, cores só da paleta, sorteadas por gradiente constante): fumaça branca com pneu cantando (arrancada, curva com G forte, freada forte; nitro no ticket 06), areia/grama/neve fora da pista (`RoadTheme.ground` e `ground_debris`; no gelo é sempre neve), água no asfalto molhado, pó no asfalto congelado e faíscas na batida. A grama suja o pneu, que limpa depois de alguns segundos no asfalto.

## Climas (troca de paleta)

A cena é sempre desenhada com as cores do dia; no fim de cada metade, `shaders/palette_swap.gdshader` troca cada cor da paleta pela do clima (`resources/weather/*.tres`, gerados por `tools/art/make_weathers.gd`). Nada de arte duplicada: um cacto é o mesmo PNG de dia, à noite, na chuva e na neve. A lâmpada do poste de luz usa a cor `lamp`, que o clima deixa apagada de dia e acesa à noite. A paleta tem 73 cores (23 existem para os climas e as 3 últimas para o carro).

## Objetos de beira (`roadside/<tipo>/<percentual>.png`)

Âncora: base no centro do pé da imagem. Altura no mundo em `tools/art/make_desert_theme.gd`. Tamanhos da tabela = o original (`100.png`).

| Arquivo | Tamanho | Altura no mundo | Tipo (`RoadsideObject`) |
|---|---|---|---|
| `cactus.png` | 24×48 | 6 m | `cactus` |
| `cactus_small.png` | 16×28 | 3 m | `cactus_small` |
| `cactus_barrel.png` | 16×14 | 1,1 m | `cactus_barrel` |
| `rock.png` | 32×22 | 1,8 m | `rock` |
| `butte.png` | 96×64 | 16 m | `butte` (formação de rocha vermelha, bem longe da pista) |
| `bush.png` | 24×16 | 1,2 m | `bush` |
| `pole.png` | 16×64 | 9 m | `pole` |
| `street_lamp.png` | 24×64 | 8 m | `street_lamp` (poste de luz; a lâmpada acende à noite) |
| `sign_curve_left.png` / `sign_curve_right.png` | 32×40 | 3 m | `curve_sign_left` / `curve_sign_right` |
| `sign_pits.png` | 48×44 | 3,5 m | `pit_sign` |
| `billboard_cola.png` / `billboard_casino.png` / `billboard_motel.png` | 64×48 | 7,5 m | outdoors com marcas inventadas |

## Paleta — 73 cores

Fonte da verdade: `scripts/art/top_racer_palette.gd`. Exportada para `assets/palette/` (`.gpl` para GIMP/Aseprite/Pixelorama, `.hex`, `.png` 44×1). Ordem estável: novas cores entram no fim. Grupos: ink; céu (5); nuvens e sol (4); névoa da distância (3); mesas (4); areia (4); asfalto (3); zebra e faixa (3); cactos (4); madeira (3); metal (3); placa amarela (2); letreiros (3); arbusto seco (2).
