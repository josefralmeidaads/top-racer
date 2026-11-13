Status: ready-for-agent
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

## Comments
