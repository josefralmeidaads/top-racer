Status: ready-for-agent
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
