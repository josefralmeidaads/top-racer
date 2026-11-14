Status: done
Type: feature
Blocked by: 04
Spec: ../spec.md

# 05 — Combustivel e pane seca

## O que construir
Consumo por velocidade (sem gasto parado), tanque de 43.007 un, carro para em ~4 s ao zerar. Evento `fuel_empty`.

## Critérios de aceite
- Teste: o consumo a 200 km/h é maior que a 100 km/h; parado é 0.
- Teste: tanque vazio → velocidade de cruzeiro a 0 em 4 ±0,5 s.
- Teste: o carro de referência acima de 150 km/h esvazia em ~205 s ±10%.

## Comments

### 2026-11-14 — done (Claude)
- `CarState.fuel` (começa em `TuningData.fuel_tank_units` = 43.007), `RaceSimulator.fuel_empty(car_index)` (uma vez), `TuningData.fuel_per_s(spec, v)`.
- Consumo **proporcional à velocidade**, só acelerando (sem freio): `fuel_per_s_fast × v / fuel_ref_kmh`. A telemetria do original (32 corridas, `referencia/original/telemetria`) mostra o gasto quase linear com a velocidade acima de ~100 km/h (~205 un/s a 170 km/h, ~233 a 190, ~260 a 210; média 188 km/h nos trechos acima de 150). `fuel_ref_kmh = 220` (cruzeiro do vermelho): no nosso piloto automático em Las Vegas o vermelho fica a ~220 acima de 150 e esvazia em ~205 s.
- `CarSpec.fuel_per_s_fast`: valor e unidade estavam certos nos `.tres` (210/144/187/164 un/s = 43.007 / tempo medido); só o padrão do script (180) era provisório → 210.
- Pane seca: `fuel_empty_decel_kmh_s = 56` (220 → 0 em ~3,9 s), acelerar não tira do lugar, o freio continua, o nitro não acende e apaga se estiver queimando.
- Cena: `--fuel=<un>` / `start_fuel` (prévias e testes) e `COMB nn%` na linha de depuração (arredonda para cima: 0% só com o tanque vazio). Medidor F/E de verdade fica no ticket 10 (HUD).
- Testes: 9 no simulador + 1 de cena (149 no total). Prévia: `pane_seca.mp4` (`--autopilot --fuel=2300`).
- Observação: a volta de Las Vegas de hoje tem ~23 s no piloto automático; 3 voltas gastam ~13 mil un (30% do tanque). O original leva ~45 s por volta; quando o traçado tiver a distância do original (ADR-0002, nota), o combustível passa a pesar como lá.
