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
| `tools/art/hud_art.gd` | HUD (ticket 10): barra de rotação, tubo de combustível, garrafas de nitro e pontos do mapa → `hud/` (regras da skill pixel-art-studio) |
| `tools/art/make_hud_font.gd` | fontes do HUD (`assets/fonts/hud_*.fnt` + `.png`, contorno embutido, uma por cor) |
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
| `rio_clouds.png` | 512×28 | 0,3 + vento 2 px/s | cúmulos de tempo bom (Rio; o céu é o `desert_sky.png`) |
| `rio_far.png` | 512×32 | **panorama** | serras na névoa, Corcovado com o Cristo, Pão de Açúcar com a Urca e o bondinho |
| `rio_near.png` | 768×24 | **panorama** | morros com mata, prédios da orla e o mar |

**Panorama** (pistas/05, `BackdropLayer.panorama`, `Panorama`): a camada dá uma volta inteira por volta da pista — a coluna `largura × giro acumulado / giro da volta` fica no meio da tela —, então um marco aparece sempre no mesmo trecho. As colunas dos marcos vêm do traçado (`rio_background.gd`, `anchors()`: Pão de Açúcar em x≈100 da tela no meio da reta da orla, Cristo em x≈112 no alto do morro) e ficam no tema (`BackdropLayer.landmarks`) para os testes e a luz à noite (ticket 07). Mudou o traçado do Rio? Rode o gerador de novo.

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

## Carros (`cars/<id>_rear.png` + `resources/cars/<id>.tres`)

Os 4 carros (`vermelho` cunha, `branco` GT, `roxo` muscle, `azul` targa aberto), desenhos nossos, sem marca nem modelo real. Cada um é um modelo 3D simples (`tools/art/car_model.gd`) renderizado em pixel art por script (`tools/art/car_art.gd`): z-buffer, 5 tons por cor em faixas sólidas (sem pontilhado), filete de brilho, vinco, borda iluminada. `tools/art/make_car_sheet.gd` grava a `CarSheet` de cada carro com os pontos de referência de cada quadro, calculados pelo mesmo modelo: escapes, pneus de trás, lanternas e frente (de onde sai o farol). Não edite os PNGs nem os `.tres`: rode `tools/art/generate.*`.

- Quadro de 88×44, pé do carro (meio do eixo traseiro, no chão) em (44, 41), desenhado em 1:1 a `RoadViewSettings.car_distance_m` da câmera.
- Coluna = virada × 3 + fase do pneu (5 viradas: forte à esquerda … reto … forte à direita; 3 fases da banda de rodagem: linhas claras `tread_line` a cada 3 px que descem 1 px por fase, a borracha rolando). O ritmo vem do original (medido no emulador, só comportamento): ~0,28 troca de fase por segundo a cada km/h (~42/s a 150 km/h), com teto de 50/s e nunca mais de uma fase por quadro (não parece girar para trás). Linha = inclinação × 4 + variação (3 inclinações: descida, plano, subida; variações: normal, freando, pneu sujo, sujo e freando).
- Escapes: o vermelho tem 2 pares, o branco um em cada ponta, o roxo 4 no meio e o azul 1. Com 4 escapes (`CarSheet.paired_exhausts`), a chama sai do meio de cada par, maior (`nitro_flame_wide`: o fogo dos dois se mistura), com reflexo maior (`nitro_glow_wide`); com 2, de cada escape; com 1, uma só. Cada chama tem o seu reflexo no asfalto embaixo dela.
- O carro fica na `CarLayer`, **depois** da troca de paleta do clima, com a sua própria (`shaders/palette_swap_sprite.gdshader`, `WeatherPreset.car_map`): à noite cada cor desce um tom dentro dela mesma (o vermelho continua vermelho), o facho do farol não pinta o carro e o que sai dos pneus fica com as cores do clima.
- Cores próprias: `tail_light` (lanterna: apagada de dia; acesa em escuro, noite, chuva, tempestade e túnel), `brake_light` (sempre acesa) e as rampas `car_*`.

| Partícula do carro | Tamanho | Uso |
|---|---|---|
| `particles/nitro_flame.png` | 12×12, 4 quadros | chama do nitro em cada escape mostrado |
| `particles/nitro_flame_wide.png` | 16×14, 4 quadros | chama combinada de 2 escapes (vermelho, roxo) |
| `particles/nitro_glow_wide.png` | 32×9, 4 quadros | reflexo da chama combinada |
| `particles/nitro_glow.png` | 26×7, 4 quadros | reflexo do fogo no asfalto, um embaixo de cada chama (só com as luzes do ambiente: escuro, noite, chuva, tempestade, túnel) |
| `particles/lamp_glow.png` | 21×11, 2 quadros | halo da lanterna: aceso com as luzes do ambiente, maior na freada; de dia só na freada; o nitro não acende (nem a lente: o quadro de freio é só da freada) |

Partículas dos pneus (`scenes/player_car.tscn`, cores só da paleta, sorteadas por gradiente constante): fumaça branca com pneu cantando (arrancada, curva com G forte, freada forte; nitro no ticket 06), areia/grama/neve fora da pista (`RoadTheme.ground` e `ground_debris`; no gelo é sempre neve), água no asfalto molhado, pó no asfalto congelado e faíscas na batida. A grama suja o pneu, que limpa depois de alguns segundos no asfalto.

## Pit stop (`pit/`, ticket 07)

Gerado por `tools/art/pit_art.gd`: `pit_ground.png` (704×112, pit lane visto de cima, o carro anda da esquerda para a direita; marca de parada em x = 150, igual a `PitScene.stop_x`), `car_top_<id>.png` (72×34, carro de cada cor visto de cima, frente à direita) e o medidor `fuel_gauge.png` + `fuel_gauge_fill.png`/`fuel_gauge_reserve.png` (enchimento verde ou vermelho, revelado de baixo para cima pelo `TextureProgressBar`). Equipe de boxes: `crew.png` (9 poses de 16×16 na ordem de `PitCrew.Pose`, virada para o alto: parado, parafusadeira A/B, mangueira, carregando, andando A/B, carregando andando A/B), `loose_tire.png`, `nitro_bottle.png`, `nozzle.png`, `fuel_pulse.png` e `car_shadow.png`; `car_top_<id>.png` é o **mesmo modelo** do carro visto de cima (`car_art.top_sheet`, 16 quadros, um por combinação de rodas sem pneu) e `car_shadow_<id>.png` a silhueta dele; mesa `nitro_table.png`, garrafas `nitro_bottle.png` (cheia) e `nitro_bottle_empty.png` (vazia), poste do box `pit_lamp.png`, pneu com cravos `loose_tire_studs.png` (gelo), tanque do box `fuel_rig.png` com o líquido do visor `fuel_rig_level.png` e o bico `nozzle.png` (pistola). A vista de cima dos carros ganha detalhes só dela (`car_model._details_top`: faróis, lanternas, vincos, frestas, tampa do combustível, grelhas). Placeholder: a cena de pit definitiva é do ticket 14.

## Climas (troca de paleta)

A cena é sempre desenhada com as cores do dia; no fim de cada metade, `shaders/palette_swap.gdshader` troca cada cor da paleta pela do clima (`resources/weather/*.tres`, gerados por `tools/art/make_weathers.gd`). Nada de arte duplicada: um cacto é o mesmo PNG de dia, à noite, na chuva e na neve. A lâmpada do poste de luz usa a cor `lamp`, que o clima deixa apagada de dia e acesa à noite. A paleta tem 92 cores (23 existem para os climas e as últimas para os carros).

Farol (`WeatherPreset.headlights`, cores de `lit_map`): aceso em pista escura, noite e tempestade; apagado de dia, na chuva e no gelo. Postes (`lamp_pools`, lâmpada `lamp` acesa) acesos sempre que o farol acende: noite, pista escura, tempestade e túnel. O túnel (`resources/weather/tunel.tres`, segmentos com `SegmentData.tunnel`) não entra na troca de climas: `race.gd` põe essa luz na metade cuja câmera está dentro do túnel, com farol e lanternas acesos, seja qual for o clima lá fora.

## Objetos de beira (`roadside/<tipo>/<percentual>.png`)

**Rio de Janeiro** (pistas/06, `tools/art/rio_props.gd`, alturas em `tools/art/make_rio_theme.gd`; o tema do Rio só tem estes + poste de luz e placas): `palm_tall` 56×96 (12 m), `palm_short` 44×56 (6,5 m), `tall_grass` 22×18 (0,9 m), `shrub` 28×18 (1,6 m, hibiscos), `kiosk` 48×40 (4,4 m, lâmpadas LAMP), `parasol_red`/`parasol_yellow` 32×28 (2,5 m), `lifeguard_post` 40×56 (6,2 m, luz de dentro WINDOW_WARM), `newsstand` 40×32 (3 m), `seawall` 32×8 (0,9 m), `street_sign` 32×40 (3,4 m), `billboard_coco`/`billboard_radio` 64×48 (7,5 m). Sólidos em `TuningData.solid_objects`; capim, arbusto e guarda-sóis o carro atravessa. Chão da orla (`SegmentData.seafront`): calçadão de ondas (`Promenade`, pintado linha a linha pelo `RoadRenderer`) e areia, cores no tema (`promenade_*`, `beach_*`).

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
- **De longe (pelotão, ticket 08)**: `cars/<id>_far.png`, o mesmo modelo desenhado direto em 15 escalas (1:1 até 5%, `car_art.FAR_SCALES`), sem reamostrar: linha = tamanho, quadro = virada × 2 (normal, freando), no plano. `CarSheet.far_sizes(virada, freando)` monta os `SpriteSizes`; a `RoadView` desenha o pelotão na `CarLayer` (cores do carro no clima), de longe para perto, em 1:1.
- **Luzes do pelotão**: `cars/far_effects.png` + `resources/cars/far_effects.tres` (`FarCarEffects`): halo das lanternas (aceso e freando), chama do nitro (1 escape e 2 juntos) e reflexo do nitro, nos mesmos 15 tamanhos; no tamanho 1 iguais aos do carro grande (teste). `car_art.lamp_glow/flame/nitro_glow(scale)`.

## F40 (teste do Pixel Engine, ticket carro-f40/01)

**Fora do jogo desde 2026-11-17** (decisão do usuário): as folhas continuam geradas, mas a F40 não está na lista de carros (`resources/tuning_padrao.tres`).

`cars/f40_rear.png`, `cars/f40_far.png`, `pit/car_top_f40.png` e `pit/car_shadow_f40.png` têm o mesmo
formato dos carros do modelo (`cars/<id>_*`), mas vêm de `tools/art/f40_art.gd`: o desenho é o das
imagens geradas pelo Pixel Engine em `tools/art/source/` (ver o README de lá), levado por script à
paleta e aos estados (freio, pneu sujo, fases do pneu, tamanhos de longe, 16 estados de pneus no pit).
