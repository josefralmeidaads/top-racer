Status: done
Type: task
Blocked by: —
Spec: ../spec.md

# 02 — Dados de pista deserto 1

## O que construir
Criar `TrackData`/`SegmentData` (Resource) e um construtor por trechos (reta, curva, morro, com suavização). Montar **Las Vegas (EUA)**, tema deserto: 1,20 km por volta, 3 voltas, traçado recriado por nós a partir da forma do mapa (Q19), com curvas para os dois lados, um morro, trecho de pit à direita na reta principal e objetos de beira (cactos, placas de curva).

## Critérios de aceite
- Teste: o comprimento total bate com o número de segmentos × tamanho do segmento.
- Teste: a pista fecha (a volta retorna ao segmento 0).
- Teste: há trecho de pit marcado entre a entrada e a saída.

## Comments

### 2026-11-13 — implementado (Claude)
- `TrackData`, `SegmentData` e `RoadsideObject` (Resources) em `scripts/track/`; `TrackBuilder` monta por trechos (reta, curva, morro) com entrada e saída em ease-in-out.
- `LasVegasTrack.build()`: 240 segmentos × 5 m = 1,20 km, 3 voltas, curvas para os dois lados, morro de 15 m, pit à direita do segmento 4 ao 34, placas de curva, placa PITS e cactos com semente fixa.
- GUT headless (Godot 4.7.2 Linux): 21 testes, 1290 asserts, todos passando; `--headless --quit` sem erros nem avisos.
- Revisão: código iniciado na sessão do VS Code e revisado aqui; sem tuning fora do `TuningData` (ADR-0003) e sem lógica fora do simulador (ADR-0004).
