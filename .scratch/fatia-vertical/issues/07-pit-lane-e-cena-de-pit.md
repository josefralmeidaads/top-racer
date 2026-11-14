Status: done
Type: feature
Blocked by: 05
Spec: ../spec.md

# 07 — Pit lane e cena de pit

## O que construir
Entrada pelo trecho de pit da `TrackData`; troca para a **cena de pit vista de cima** (asfalto, 'STOP', setas, pneus, galão, faixa zebrada — tudo placeholder nosso). O carro desliza até parar, reabastece a ~3.840 un/s e sai ao soltar/acelerar ou com o tanque cheio. Volta à pista na saída do pit.

## Critérios de aceite
- Teste: tanque vazio → cheio em 11 ±1 s.
- Teste: sair antes mantém o tanque parcial.
- Clipe: entrar, parar, reabastecer e sair.

## Godot structure

### Scene tree
    Race (Node2D, race.tscn, race.gd)                      ← persiste
    ├── TopView/SubViewport
    │   ├── RoadView (road_view.tscn)                      ← escondida enquanto o jogador está no pit
    │   └── PitScene (Node2D, pit_scene.tscn, pit_scene.gd) ← criada no `pit_entered`, liberada no `pit_exited`
    │       ├── World (Node2D)                             ← rola para seguir o carro na saída
    │       │   ├── Ground (Sprite2D, pit/pit_ground.png: asfalto, STOP, zebra, galão, prateleira de nitro)
    │       │   ├── UnderCar/BottleNew, BottleOld (Sprite2D)   ← garrafas passam por baixo do carro
    │       │   ├── Shadow (Sprite2D)                          ← segue o carro
    │       │   ├── Car (Sprite2D, pit/car_top_<id>.png, 4 quadros: com/sem pneus de baixo)
    │       │   └── Crew (Node2D)
    │       │       ├── Hose (Line2D, galão → bico) e FuelPulse (Sprite2D, combustível correndo)
    │       │       ├── RearCrew, FrontCrew, Fueler, NitroCrew (Sprite2D, pit/crew.png, 9 poses)
    │       │       └── Nozzle, TireNew/OldRear, TireNew/OldFront (Sprite2D)
    │       └── FuelGauge (TextureProgressBar, de baixo para cima)
    └── BottomView/SubViewport/RoadView                    ← continua normal

### Primitives
- Movimento do carro: posição lida do `CarState` (sem Tween): `PitScene.car_offset_m` = distância que falta para parar (entrando) ou já andada (saindo), × `px_per_m`.
- Medidor: `TextureProgressBar` com `texture_progress_offset`; troca a textura de enchimento (verde/vermelho) abaixo de 25%.

### Signals and calls
- `RaceSimulator.pit_entered(i)` → `Race` instancia a `PitScene` na metade de cima, chama `bind(car, tuning, car_id)` e esconde a `RoadView` de cima.
- `RaceSimulator.pit_exited(i)` → `Race` libera a `PitScene` e mostra a `RoadView`.

### Data
- `TuningData` (grupo Pit stop): `pit_entry_x`, `pit_lane_x`, `pit_return_x`, `pit_stop_decel_kmh_s`, `pit_refuel_per_s`, `pit_exit_kmh`, `pit_exit_accel_kmh_s`. Arte gerada por `tools/art/pit_art.gd` (via `gen_sprites.gd`).

### Motion
| Transição | Gatilho | Primitiva | Duração |
|---|---|---|---|
| Corte para a vista de cima | `pit_entered` | troca de nó | 1 quadro |
| Carro desliza até o STOP | fase ENTERING | posição pela velocidade | ~1,5–1,8 s |
| Medidor enche | fase REFUELING | `value` | até 11 s |
| Carro sai, câmera acompanha | fase LEAVING | posição + rolagem do `World` | ~2,5 s |
| Volta para a pista | `pit_exited` | troca de nó | 1 quadro |

### Acceptance clips
- `pit_stop.mp4`: entrar, parar, reabastecer até encher e sair; e sair antes com o tanque parcial (`tools/preview_pit.gd [--early]`).

## Comments

### 2026-11-14 — done (Claude)
- Comportamento medido na telemetria do original (t04, t06, t12): com o acelerador segurado o carro entra, freia sozinho (~185 → 0 em ~1,5 s), reabastece a ~3.810–3.840 un/s até **encher** e **sai sozinho**, acelerando até ~151 km/h (~2,5–3 s) antes de voltar à pista. No pit não gasta combustível; o cronômetro corre.
- Simulador: `CarState.pit` (NONE, ENTERING, REFUELING, LEAVING), sinais `pit_entered`/`pit_exited`. Entra quando o carro está na faixa do pit lane (x > `pit_entry_x` num segmento PIT). Sair antes = **soltar e apertar** o acelerador de novo (segurar direto fica até encher, como no original). Volante, freio e nitro não agem lá dentro (nitro queimando apaga); no MANUAL, os botões de marcha sim. Volta à pista no fim do pit lane, na faixa da direita do asfalto (`pit_return_x`).
- Custo de um pit em Las Vegas (piloto automático): tanque na reserva ~14,6 s, meio tanque ~9,5 s (original: +10 a +16 s numa volta com pit; teste).
- Cena: metade de cima vira a vista de cima (a de baixo continua). Arte placeholder nossa gerada por script: asfalto, setas, caixa e "STOP" pintados, zebra amarela e preta, pneus empilhados, galão, caixa de ferramentas, carro de cada cor visto de cima, medidor F/E.
- Testes: 9 no simulador + 3 da cena de pit + 1 da corrida (162 no total). Prévia `pit_stop.mp4`.
- Pendências (não bloqueiam): a cena de pit não muda com o clima (noite/chuva) nem tem som; a entrada do pit lane ainda não tem a parede de pneus separando da pista; o rival e a IA vão ao pit no ticket 08.

### 2026-11-14 — polimento pedido pelo usuário (Claude)
- Equipe de boxes nossa (macacão laranja, capacete branco), gerada por script: dois mecânicos trocam os pneus de baixo (parafusadeira → recuam segurando o pneu → põem o novo → apertam), um abastece com a mangueira da bomba e um troca a garrafa de nitro atrás do carro. Só trabalham com o carro parado; na entrada e na saída ficam afastados. Linha do tempo pura e testada (`PitScene.tire_pull_px`, `tire_pose`, `bottle_pull_px`).
- Sombra sob o carro. A garrafa de nitro é **só visual**: a recarga no pit foi recusada no grill-me (Q10); confirmar com o usuário se ele quer mudar isso.

### 2026-11-14 — pit mais realista (pedido do usuário)
- O carro passava por cima de quem esperava no box, a troca de pneus repetia em loop, faltava o abastecimento e a garrafa de nitro surgia do nada. Agora a coreografia é `PitCrew` (pura, testada em `tests/unit/test_pit_crew.gd`), uma vez por parada e sincronizada com ela:
  - chegando: a equipe espera na calçada (ninguém na faixa); saindo: todos voltam levando o que tiraram, ninguém na frente do carro;
  - pneus: chega com o novo e deixa no chão, solta, tira o velho (o carro fica sem o pneu), larga, pega o novo, monta e aperta;
  - combustível: o frentista sai do galão com o bico, encaixa no bocal, o combustível corre pela mangueira enquanto enche; na saída tira o bico;
  - nitro: sai da prateleira com a garrafa cheia, deixa no chão, puxa a vazia de baixo da traseira, encaixa a cheia e leva a vazia de volta para a prateleira (só visual: o nitro não recarrega, Q10).
- Itens nunca aparecem/somem fora do carro e não saltam (testes). Se o jogador sair antes do fim do trabalho, a equipe parte do estado "pronto" (corte).
