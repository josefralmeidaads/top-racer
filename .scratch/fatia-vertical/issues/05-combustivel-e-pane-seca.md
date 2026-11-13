Status: ready-for-agent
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
