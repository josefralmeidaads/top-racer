Status: ready-for-agent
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
