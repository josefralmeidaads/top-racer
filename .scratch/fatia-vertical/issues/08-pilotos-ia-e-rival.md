Status: done
Type: feature
Blocked by: 04
Spec: ../spec.md

# 08 — Pilotos ia e rival

## O que construir
19 pilotos IA + 1 rival no simulador: seguem uma linha lateral com ruído, desviam de quem está à frente no mesmo segmento, batem com empurrão, usam nitro em retas e vão ao pit abaixo de um limiar. O rival tem parâmetros melhores e rubber-band leve. Grid de 20 com o jogador em 20º. Nomes de pilotos inventados.

## Critérios de aceite
- Teste: em 3 voltas sem o jogador, os 20 carros terminam e a ordem muda pelo menos 5 vezes.
- Teste: com combustível baixo, a IA entra no pit.
- Clipe de largada com o pelotão.

## Godot structure

### Scene tree
    Race (Node2D, race.tscn, race.gd)                 ← dono do RaceSimulator (20 carros)
    ├── TopView/SubViewport/RoadView (road_view.tscn) ← RaceHalf do jogador
    │   └── CarLayer (troca de paleta do carro)
    │       ├── Opponents (RoadsideRenderer)          ← o pelotão, de longe para perto
    │       └── PlayerCar (player_car.tscn)
    ├── BottomView/SubViewport/RoadView               ← RaceHalf do rival
    │   └── CarLayer
    │       ├── Opponents (RoadsideRenderer)
    │       └── RivalCar (player_car.tscn)            ← mesmo nó do carro do jogador, ligado ao rival
    ├── PitScene ×0–2                                 ← criada no pit_entered do jogador ou do rival, na metade dele; sai no pit_exited
    ├── CarLabel / RivalLabel / WeatherLabel          ← placeholders até o HUD (ticket 10)

### Primitives
- Pelotão: o mesmo `RoadsideRenderer` dos objetos de beira (retângulos de pixels inteiros, 1:1), dentro da `CarLayer` para ficar depois da troca de paleta do clima com as cores do carro (o facho do farol não o pinta). Cortado pela pista da frente nos morros (`clip_y`).
- Tamanhos prontos: `CarSheet.far_sizes(virada, freando)` → `SpriteSizes` com `AtlasTexture` da folha `cars/<id>_far.png` (15 tamanhos, do 1:1 até 5%), o mesmo modelo desenhado direto em cada escala (`car_model.render(..., scale)`).
- `RaceHalf` (RefCounted): viewport, RoadView, carro grande, índice do carro, deslize, túnel e cena de pit de cada metade.

### Signals and calls
- `RaceSimulator.step()` → para cada carro, comando do jogador ou do `AiDriver`; depois `_collide_cars()`.
- `RaceSimulator.collision(i, &"car")` (os dois carros) → `Race._on_collision` sacode o carro grande da metade dele.
- `RaceSimulator.pit_entered/pit_exited(i)` → a metade do carro `i` (jogador ou rival) troca a pista pela `PitScene` e volta.
- `RoadView.set_cars(cars, sheets, own)` uma vez no `_ready`; a cada quadro `RoadView._place_cars`.

### Data
- `TuningData` grupos "Grid e batidas entre carros", "Pilotos IA e rival" e "Pilotos" (nomes inventados). `CarState.driver_name`, `CarState.pace`. `CarSheet.far_*` (gerado por `tools/art/make_car_sheet.gd`).

### Motion
| Transição | Gatilho | Primitiva | Duração |
|---|---|---|---|
| Carro do pelotão vira | `CarState.steer` | quadro de virada de longe (`RoadView.far_yaw`) | imediata |
| Lanterna de freio de longe | `CarState.braking` | quadro "freando" | imediata |
| Batida entre carros | `collision(i, &"car")` | empurrão lateral do simulador + sacudida do carro grande | ~0,7 s |
| Metade vira pit | `pit_entered(i)` | troca RoadView → PitScene | corte |

### Acceptance clips
- `ticket08_largada_pelotao.mp4`: largada com o pelotão, as duas metades. `ticket08_rival_no_pit.mp4`: o rival com pouco combustível entra no pit e volta.

## Comments

### 2026-11-14 — feito (TDD)
- **Simulador**: `RaceSimulator.new(tuning, carro, pista, field_size)`; com 20 carros o jogador larga em 20º (coluna da esquerda) e o rival em 19º ao lado (direita, 3 m à frente), grid em 2 colunas escalonadas a 6 m entre filas, atrás da linha (composição medida no emulador em 2026-11-14: filas quase encostadas, rival ao lado do jogador). `get_standings()`, `car_count()`, `is_ai()`, `set_ai()`, `drive_with_ai()` (piloto automático do jogador nos clipes). Passo único ordena os carros na pista uma vez (anel) para desvio e batidas.
- **IA** (`AiDriver`, parte do `Autopilot`): linha sorteada (±0,55) com ruído senoidal; na largada segura a coluna do grid por 6 s (sem cruzar o pelotão); desvia só de quem vai alcançar em < 1,5 s, pelo lado que cabe; tira o pé/freia se quase encostar na mesma linha; nitro só com a faixa livre e acima da velocidade dele; com < 20% de tanque mira o pit lane e não queima nitro. Ritmo de 0,90 a 0,975.
- **Rival**: ritmo 1,05 e rubber-band ±4% (cheio a 400 m do jogador); carro = ficha do jogador + 2 (com o vermelho, o roxo). O original usa câmbio MANUAL no rival; aqui ele usa AUTO (simplificação; rever se fizer diferença).
- **Batida entre carros**: ×0,42 (157 → 66, análise §6) para quem bate atrás; empurrão para os lados nos dois; sinal `collision(i, &"car")`.
- **Resultado numa corrida simulada (3 voltas, jogador no piloto)**: ~14 batidas entre carros (quase todas na largada), nenhum fora da pista, o rival sai de 19º e termina por volta de 7º–10º; ~100 mudanças de ordem.
- **Render**: pelotão nas duas metades, rival de verdade embaixo (a câmera de baixo segue o carro dele), pit do rival na metade de baixo. Folhas `cars/<id>_far.png` (folhas grandes idênticas byte a byte).
- **Testes**: 211 (16 do simulador em `test_ai_drivers.gd`, 4 de folha/virada em `test_far_cars.gd`, 3 de cena).
- **Pendente**: nomes dos pilotos ainda não aparecem (HUD, ticket 10); voltas e fim de corrida no ticket 09.

### 2026-11-14 — decisões do usuário depois da 1ª entrega
1. **Luzes do pelotão = as do carro do jogador**: halo das lanternas (fraco aceso nos climas com luz, forte freando, sempre), chama do nitro (1 ou 2 conforme os escapes), reflexo do nitro no asfalto (com luz) e o **facho do farol no chão** à frente de cada carro (até 8, os mais perto; `palette_swap.gdshader` `car_beam_*`). Efeitos de longe em tamanhos prontos (`FarCarEffects`), no tamanho 1 iguais aos do carro grande. Testes: `test_pack_lights.gd`.
2. **Câmbio do rival pela dificuldade**: `TuningData.difficulty` (fácil AUTO; normal e difícil MANUAL, como o original). O piloto IA no MANUAL sobe no limite da rotação e reduz quando fica lento para a marcha. `--difficulty=facil|normal|dificil`. O rótulo do rival mostra AUTO/MANUAL e a marcha.
3. **Ordem de desenho como no original**, verificada no emulador (quadros 780, 940 e 960: carro mais perto cobre placa; cacto e placa mais perto cobrem carro). O pelotão continua na camada do carro (cores do carro no clima, o facho do jogador não o pinta) e cada carro e luz dele é **recortado pixel a pixel** pelos objetos de beira e tumbleweeds mais perto da câmera (`RoadsideRenderer.cut_last`, `mask_image`). Numa corrida: placas de curva, cactos, pedras, postes e tumbleweeds cobrindo carros. Testes: `test_pack_painter_order.gd`. Prévia antes/depois: `tools/preview_pack.gd [--no-occlusion] [--cutters] [--snap=...]`.
- **REA e Ghidra**: a REA não decodifica 65816 (raw só 6502); o Ghidra com a extensão SNES do usuário carregou a ROM (LoROM) e, semeado no reset e no NMI real (`JML $0F:8000`, lido no emulador), desmontou ~7.500 instruções e achou as rotinas de DMA; a escrita na OAM fica atrás de saltos indiretos. A prova da ordem de desenho veio do emulador (análise §8).
- **Achado e corrigido**: o câmbio AUTO só subia marcha; depois de uma batida (157 → 66) o carro ficava na 5ª e levava 8,9 s para voltar a 150 km/h. Agora reduz com folga de 8 km/h (`auto_downshift_margin_kmh`) e volta a embalar como numa arrancada (teste).
- Testes: 229. Vídeos: `original_ordem_de_desenho.mp4` (só referência local, ADR-0002), `nosso_ordem_de_desenho_antes_depois.mp4`, `pelotao_luzes_noite_tempestade.mp4`.
