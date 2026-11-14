Status: done
Type: feature
Blocked by: 01, 03
Spec: ../spec.md

# 04 — Carro dirigivel centrifuga fora da pista

## O que construir
Ligar o simulador ao render: o carro do jogador (sprite placeholder visto de trás) acelera, freia, esterça; a pista o empurra para fora nas curvas; fora da pista o teto é ~66 km/h; os cactos e as placas empurram. Ações de entrada já mapeadas, mais `gear_up`/`gear_down`. Câmbio AUTO e MANUAL.

## Critérios de aceite
- Teste: em curva, sem esterçar e a >150 km/h, |x| passa de 1 (sai da pista).
- Teste: fora da pista, a velocidade converge para 66 ±5 km/h.
- Teste: colisão com objeto gera empurrão lateral que zera em ~0,7 s.
- Jogável: completa uma volta com teclado.

## Godot structure

### Scene tree
    Race (Node2D, race.tscn, race.gd)              ← dono do RaceSimulator; lê o Input Map
    ├── TopView/SubViewport/RoadView (road_view.tscn)
    │   ├── Road / Roadside …                      ← como no ticket 03
    │   └── CarLayer (Node2D)                      ← depois dos objetos, antes da chuva e da troca de paleta
    │       └── PlayerCar (Node2D, player_car.tscn, player_car_view.gd)  ← persiste a corrida toda; só lê o CarState
    │           ├── Body (Sprite2D, folha 6×4: esterço E/C/D × 2 fases do pneu; linhas: normal, freio, pneu sujo de grama, sujo + freio)
    │           ├── TireSmoke (CPUParticles2D)     ← pneu cantando (esterço forte, freada forte)
    │           ├── Dirt (CPUParticles2D)          ← fora da pista: areia, lama (molhado) ou neve (gelo)
    │           ├── Spray (CPUParticles2D)         ← asfalto molhado
    │           └── Sparks (CPUParticles2D)        ← batida (rajada única)
    ├── BottomView/SubViewport/RoadView            ← rival: câmera em velocidade fixa até o ticket 08
    └── CarLabel (Label)                           ← velocidade e marcha provisórias até o HUD (ticket 10)

### Primitives
- Lógica toda no `RaceSimulator` puro (ADR-0004): direção, freio, centrífuga, teto fora da pista, colisão com objetos de beira, câmbio AUTO/MANUAL, aderência por condição da pista. Números no `TuningData` (ADR-0003).
- Carro: `Sprite2D` com `hframes`/`vframes`, desenhado 1:1 a `RoadViewSettings.car_distance_m` à frente da câmera; a câmera da metade de cima segue o carro (z − distância, x do carro).
- Partículas: `CPUParticles2D` com cores da paleta (a troca de paleta do clima continua valendo).
- Faróis: o facho do shader sai da frente do carro (linha de cima do sprite) e vira com o esterço.

### Signals and calls
- `Race._process` → `RaceSimulator.step(delta, CarInput)` (ações `accelerate`, `brake`, `steer_left`/`steer_right`, `gear_up`/`gear_down`), depois põe a câmera de cima no carro.
- `RaceSimulator.collision(car_index, kind)` → `Race` → `PlayerCar.on_collision()` (faíscas e tremida).
- `Race` → `PlayerCar.bind(car_state)` uma vez, e `set_ground`/`set_condition` (tema e clima); o `PlayerCar` lê o estado em `_process`. `Race` põe o `PlayerCar` na linha do chão a `car_distance_m` a cada quadro (a câmera mede a altura do chão sob o carro: nos morros ele fica sobre o asfalto).
- `Race` → `RaceSimulator.set_condition(weather.condition)` ao trocar o clima (F2).

### Data
- `TuningData`: freio, desaceleração sem acelerar, esterço, centrífuga, teto fora da pista, colisão (fator de velocidade, empurrão, 0,7 s), largura sólida por tipo de objeto, marchas do MANUAL, aderência por condição.
- `WeatherPreset.condition` (gerado por `make_weathers.gd`): seco, molhado ou gelo.
- Arte: `assets/sprites/cars/player_rear.png` e `particles/puff.png`, gerados por `tools/art/car_art.gd`.

### Motion
| Transition | Trigger | Primitive | Duration |
|---|---|---|---|
| Carro vira o sprite | esterço ≠ 0 | quadro da folha | imediato |
| Pneu girando | velocidade | troca de fase do pneu | ∝ velocidade |
| Trepidação fora da pista | `CarState.offroad` | deslocamento de 1 px no `Body` | por quadro |
| Tremida na batida | `collision` | `Tween` no `Body.position` | ~0,3 s |
| Empurrão lateral | `collision` | simulador (decai a zero) | ~0,7 s |

### Acceptance clips
- Volta em piloto automático (`-- --autopilot`), um clipe de dia e um à noite (faróis).
- Saída de pista sem esterçar na curva; batida num cacto.

## Comments

### 2026-11-14 — implementado (Claude)

- **Simulador** (`RaceSimulator`, ADR-0004): volante, freio, desaceleração sem acelerar, centrífuga ∝ curva × v², teto de 66 km/h fora da pista (a faixa do pit não conta), batida em objeto de beira sólido (`TuningData.solid_objects`: cactos, pedra, postes, placas, outdoors; arbusto e rocha ao longe não) com perda de velocidade e empurrão linear que zera em 0,7 s, sinal `collision`, câmbio AUTO e MANUAL (troca só na borda do botão; freio-motor ao reduzir; `rpm`), aderência por condição do asfalto (`set_condition`; seco 1,0, molhado 0,8, gelo 0,55) e `tire_squeal` (arrancada, curva com G forte, freada forte).
- **Números** todos no `TuningData` (ADR-0003). Medidos: 66 km/h, 0,7 s, trocas do AUTO. **Não medidos** (marcados no arquivo): freio, desaceleração, freio-motor, limites do MANUAL, queda fora da pista e o fator da batida em objeto (0,6; o ×0,42 da análise é de carro com carro, ticket 08).
- **Cena**: `player_car.tscn` (`PlayerCarView`) na `CarLayer` da metade de cima; câmera segue o carro; faróis saem de cima do teto e viram com o volante; `--autopilot[=x]` e `--gearbox=manual` para revisão. Rótulo provisório com km/h, câmbio, marcha e rotação até o HUD (ticket 10).
- **Pedido do usuário** (2026-11-14): pneu como no original (largo e baixo, banda de rodagem em 2 fases; observado no emulador, só comportamento, ADR-0002) e efeitos dos pneus: areia, grama (suja o pneu), neve/pó de gelo, água no molhado, fumaça branca (arrancada, curva com G forte, batida) e faíscas. **Fumaça com o nitro fica para o ticket 06** (somar "nitro ativo" a `_squeals`).
- **Testes**: 101 GUT (eram 70): critérios de aceite (centrífuga |x| > 1 acima de 150 km/h, 66 ± 5 km/h fora da pista, empurrão que zera em ~0,7 s), MANUAL, gelo/molhado, pneu cantando, volta completa de Las Vegas em piloto automático sem sair da pista, carro nos morros (seam 2), cena com 600 quadros em piloto automático e as partículas por estado (seam 3).
- **"Jogável: completa uma volta com teclado"**: coberto pelo teste de volta em piloto automático e pelos clipes; falta o usuário confirmar no teclado (setas/WASD, E/Q para marchas, F2 clima).
- Clipes conferidos quadro a quadro: dia, areia com batidas, chuva, gelo, noite (morro e faróis).

### 2026-11-14 09h — refeito a pedido do usuário (falta code-review desta rodada)
- Quadros reais de curva (leve/forte, lateral do lado da curva, roda dianteira esterçada) e de subida/descida, renderizados por `tools/art/car_model.gd`; ritmo de troca observado no original (emulador). Carro desliza na tela para o lado em que anda.
- Farol nasce na frente do carro, abre com ponta arredondada e vira com ele. O carro tem cores próprias por clima (não fica cinza) e halo nas lanternas.
- 4 modelos (ticket 14 antecipado) e ficha por carro. Pendências do usuário: `mundo-vivo/issues/08`.

### 2026-11-14 — done (Claude)
- Code-review em dois eixos (standards e spec) sobre `baefba8..` feito. Corrigido: `--car` desconhecido derrubava a cena (agora usa o carro de referência, com ficha e desenho do mesmo carro); o que sai dos pneus usava as cores do dia à noite (o `car_map` agora parte das cores do clima e só as rampas do carro e a placa ficam com tom próprio). README dos sprites atualizado.

### 2026-11-14 — pneu em movimento (pedido do usuário, TDD)
- Comparado com o original no emulador (a REA/Ghidra não leem o 65816): o original troca a banda de rodagem ~0,28 vez/s por km/h. O nosso trocava 0,09 (teto 18/s) e as 2 fases diferiam em 8 pixels: não se via o pneu girar.
- Agora: 3 fases (`CarSheet.phase_count`) com linhas claras (`tread_line`, cor nova da paleta, 92) a cada 3 px que descem 1 px por fase; `PlayerCarView.tread_rate` = 0,28 × km/h, teto 50/s, no máximo uma fase por quadro (nunca gira para trás). Testes em `tests/unit/test_car_tread.gd`.
