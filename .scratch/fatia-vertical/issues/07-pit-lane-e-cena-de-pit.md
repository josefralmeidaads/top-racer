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
    │       ├── World (Node2D, rola)                       ← chão: passa pela troca de paleta do clima
    │       │   ├── Ground, Table (mesa do nitro), LampA/LampB (postes do box, no muro do lado da pista)
    │       │   ├── Tracks (PitTracks)                     ← marcas de pneu na neve
    │       │   └── Shadow (silhueta do carro, da CarSheet)
    │       ├── WeatherCopy (BackBufferCopy) + WeatherRect (pit_weather.gdshader: clima, postes, farol, reflexos, raio)
    │       ├── CarLayer (Node2D, rola; palette_swap_sprite: cores do carro no clima)
    │       │   ├── TableBottles (garrafas cheias/vazias da mesa, uma por `nitro_refills`)
    │       │   ├── UnderCar/BottleNew, BottleOld          ← passam por baixo do carro
    │       │   ├── Car (CarSheet.top_texture, 16 quadros: rodas com/sem pneu)
    │       │   ├── FuelRig (tanque do box) com Level (visor que baixa: Sprite2D com região)
    │       │   ├── Hose, HoseBody, HoseShine (Line2D em curva; largura por `width_curve`: estufa em pulsos)
    │       │   ├── Crew: RearLeft, RearRight, FrontLeft, FrontRight, Fueler, NitroCrew (9 poses)
    │       │   └── Items: Nozzle, TireNew/Old × 4 rodas
    │       ├── Precipitation (PitPrecipitation: Rain, Splash, Snow em CPUParticles2D)
    │       └── FuelGauge (TextureProgressBar)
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

### 2026-11-14 — carro do jogador, 4 pneus, nitro e clima no pit (pedido do usuário)
- **Carro visto de cima = o mesmo modelo 3D** de cada carro (`car_model.gd` `render_top`, câmera de cima): o azul aberto (targa) com bancos e arco, o roxo largo com aerofólio e para-lamas, etc. Folha de 16 quadros (cada roda com/sem pneu, com o cubo à mostra), sombra pela silhueta, pontos das rodas na `CarSheet` (`top_*`). As folhas de trás saíram idênticas byte a byte depois do refatoramento do renderizador.
- **4 pneus**: um mecânico por roda, dos dois lados do carro (esperam ao lado do box, fora da faixa).
- **Mangueira** em curva (bezier) com contorno e núcleo, combustível correndo.
- **Nitro recarrega** (ticket 06): mesa com uma garrafa por recarga da corrida; cheia = azul-escuro com rótulo "N2O", vazia = cinza com rótulo apagado e lacre vermelho. O mecânico leva a última cheia, troca pela traseira e devolve a vazia no mesmo lugar; sem recarga (nitro cheio ou sem garrafas) ele fica na mesa. A troca visual termina antes da recarga do simulador (teste).
- **Clima no pit**: o chão usa a troca de paleta do clima da pista (`pit_weather.gdshader`): postes do box acesos e farol do carro em noite/escuro/tempestade/túnel/gelo à noite; chuva e tempestade com gotas, respingos e reflexos; raio na tempestade; neve com flocos, marcas de pneu e pneus com cravos. Carro e equipe com as cores do carro no clima.
- **Lanternas no gelo** (pedido): gelo de dia apagadas; clima novo **gelo à noite** (`gelo_noite.tres`, também no F2) com farol, lanternas e postes acesos; tempestade continua acesa.
- Testes: 187. Prévias: `pit_stop.mp4` (7 situações), `gelo_noite.mp4`.

### 2026-11-14 — último polimento (pedido do usuário)
- **Carros de cima mais detalhados** (`car_model.gd` `_details_top`, só na vista de cima): faróis, lanternas, vinco do capô, frestas das portas, tampa do combustível do lado direito (onde o bico encaixa) e grelhas da tampa do motor nos carros com entrada de ar.
- **Tanque de combustível do box** no lugar do galão: tanque vermelho com faixa de atenção, tampa, carretel e **visor que esvazia** conforme o combustível passa para o carro (`PitScene.rig_level()`: um tanque de carro por parada).
- **Mangueira de verdade**: três linhas (contorno, corpo e brilho) em curva; parada fica mole e fina; com combustível passando **estufa em pulsos** que correm do tanque ao bico, com força proporcional ao fluxo (abre devagar, diminui quando o tanque do carro está quase cheio) — `PitScene.hose_swell()`. Bico em forma de pistola (cabo, gatilho, ponta de metal).
- Postes do box passam para o muro do lado da pista (a calçada ficou com mesa, tanque e caixa de ferramentas).
- Testes: 189. Prévia: `pit_stop.mp4` (7 climas + câmera lenta), `carros_vistos_de_cima.png`.
