Status: done
Type: task
Blocked by: —
Spec: ../spec.md

# 01 — Simulador e tuning base

## O que construir
Criar o **simulador de corrida** puro (ADR-0004) e o `TuningData` com os valores da análise §5–§6. Incluir: 1 carro do jogador numa pista reta de teste; aceleração por 5 marchas com câmbio AUTO; velocidade em km/h; passo fixo de 60 Hz. Instalar o GUT (skill `godot-testing`) e configurar a execução headless.

## Critérios de aceite
- Teste GUT: 0–100 km/h do carro de referência em 2,98 s ±15%.
- Teste GUT: trocas do AUTO em 40/77/96/130 km/h ±5.
- `& $GodotBin --headless --path . -s addons/gut/gut_cmdln.gd` roda verde.

## Comments

### 2026-11-13 — implementado (Claude)
- `RaceSimulator` (scripts/race/), passo fixo de 60 Hz, 1 carro numa reta, AUTO de 5 marchas.
- `TuningData` + `CarSpec` em `resources/tuning_padrao.tres`, com as 4 fichas calibradas pelo 0–100 medido (`accel_scale` = 2,98 / 0–100 do carro).
- GUT 9.7.1 em `addons/gut`, `.gutconfig.json`; o comando do ticket sai com código 0 (5 testes, 34 asserts).
- Medido: 0–100 do vermelho 2,88 s (alvo 2,98 ±15%); trocas 40,0/77,4/96,0/130,2 km/h nos 4 carros.
- **Decisão da revisão:** cada ticket acrescenta ao `TuningData`/`CarSpec` só o campo que passa a usar, junto com o teste de tuning dele (nada de campo morto). Os números de §5–§6 que ainda faltam (combustível, nitro, colisão, fora da pista, pontos) entram nos tickets 04–11.
- `top_speed_kmh` por carro é provisório: a análise só mediu ~215–220 km/h no geral.
