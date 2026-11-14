Status: done
Type: feature
Blocked by: 08
Spec: ../spec.md

# 09 — Voltas posicoes e fim de corrida

## O que construir
Contagem de voltas, cronômetro, posições em tempo real, aviso de voltas restantes e fim de corrida quando o jogador completa as voltas. Inclui a tela de local (dados da pista), o sobrevoo e a contagem 3-2-1-GO.

## Critérios de aceite
- Teste: `lap_completed` dispara 3× e depois `race_finished`.
- Teste: as posições batem com a distância total percorrida.
- Clipe: tela de local → sobrevoo → GO!

## Godot structure

### Scene tree
    Main (main.tscn) → Race (race.tscn, race.gd, intro = true)
    ├── LocationScreen (CanvasLayer, location_screen.tscn, location_screen.gd)   ← criada no _ready com `intro`; sai quando o roteiro deixa a fase LOCATION
    │   ├── Sky / Far / Near / Ground (fundo do tema)
    │   ├── MapFrame/Map (TrackMapView: mapa da pista desenhado uma vez)
    │   └── City, Country, Distance, Record, Laps, Hint (Labels; Hint pisca com o Timer Blink)
    ├── TopView / BottomView (RaceHalf de cada metade)
    ├── TopBanner / BottomBanner (Label)   ← 3, 2, 1, GO!, voltas restantes, chegada, fim
    └── CarLabel / RivalLabel / WeatherLabel (placeholders até o HUD, ticket 10)

### Primitives
- `RaceFlow` (RefCounted, puro): fases LOCATION → FLYOVER → GRID → COUNTDOWN → RACING → FINISHED → OVER; `advance(dt)`, `skip()`, `finish()`, `flyover_progress()`, `banner()`, `clock()`.
- `TrackMap` (puro): pontos do mapa a partir das curvas (laço fechado, ajustado ao retângulo), `point_at()` para o mini-mapa do HUD.
- Sobrevoo: a câmera de cada metade vem `flyover_back_m` atrás até o carro (`flyover_progress`, desacelerando); o carro da metade aparece com o pelotão (`RoadView.set_own_car(-1)`) e vira o carro grande no grid, no mesmo tamanho.

### Signals and calls
- `RaceFlow.started` → `RaceSimulator.go()` (antes: `hold()`, ninguém anda, o cronômetro parado).
- `RaceSimulator.lap_completed(i, volta, tempo)` → aviso na metade do carro ("2 VOLTAS RESTANTES", "ÚLTIMA VOLTA", "CHEGADA Nº").
- `RaceSimulator.car_finished(i, lugar, tempo)`; `RaceSimulator.race_finished` → `RaceFlow.finish()`, o carro do jogador segue com o piloto da IA.
- `RaceFlow.over` → `Race.race_over` (resultado: ticket 11) e "FIM DE CORRIDA".

### Data
- `TrackData.laps`, `display_name`, `country`; `CarState.laps_done`, `lap_start_s`, `best_lap_s`, `finished`, `place`, `finish_time_s`.

### Motion
| Transição | Gatilho | Primitiva | Duração |
|---|---|---|---|
| Tela de local | início (`intro`) | CanvasLayer por cima | 5 s ou acelerar |
| Sobrevoo | fim da tela de local | câmera das metades, desacelerando | 2,5 s |
| Grid parado | fim do sobrevoo | — | 1 s |
| 3, 2, 1 | fase COUNTDOWN | Label nas duas metades | 1 s cada |
| GO! | `RaceFlow.started` | Label | 1 s |
| Aviso de volta | `lap_completed` | Label da metade | 2 s (chegada fica) |
| Chegada → fim | `race_finished` | câmera segue | 4 s |

### Acceptance clips
- `ticket09_local_sobrevoo_go.mp4`, `ticket09_ultima_volta_chegada_fim.mp4` (comparar com `original_local_sobrevoo_go.mp4`, só referência local).

## Comments

### 2026-11-14 — feito (TDD)
- **Original no emulador** (só comportamento): tela de local ~10 s, sobrevoo ~2 s, grid parado com 3-2-1 de ~1 s cada, GO!; avisos "2 LAPS LEFT"/"FINAL LAP"; depois da chegada a câmera segue ~4 s e entra o resultado. Aqui a tela de local tem 5 s e se pula acelerando.
- **Simulador**: voltas (a passagem pela linha na largada não conta: o grid fica atrás dela), cronômetro desde o GO, melhor volta, chegada em ordem; classificação = quem chegou (ordem de chegada) e depois quem andou mais; `hold()`/`go()`; fim quando o jogador completa as voltas ou, se ele ficou parado sem combustível, quando o rival chega (análise §6). Sinais `lap_completed`, `car_finished`, `race_finished`.
- **Cena**: `RaceFlow` (roteiro puro), tela de local com mapa (`TrackMap`, `TrackMapView`), sobrevoo, contagem e avisos nas duas metades; chegada → o carro segue com o piloto da IA → "FIM DE CORRIDA" e `race_over`. `main.tscn` liga o roteiro; `--intro` liga em qualquer prévia.
- **Testes**: 250 (7 do simulador em `test_race_laps.gd`, 7 do roteiro em `test_race_flow.gd`, 3 do mapa, 4 de cena em `test_race_intro.gd`).
- Pendente: recorde de verdade (precisa do save, fora da fatia; a tela mostra -'--"--); transição com fade na tela de local; HUD de verdade (ticket 10).
