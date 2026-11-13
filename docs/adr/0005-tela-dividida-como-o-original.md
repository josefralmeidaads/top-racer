# ADR-0005: Tela sempre dividida, como no original

**Status:** aceita (Q5, 2026-11-13)

## Decisão
- A corrida sempre mostra **duas metades de 256×112**: em cima o jogador 1, embaixo o rival (IA). No modo 2 jogadores, embaixo fica o jogador 2.
- Cada metade é um `SubViewport` com a sua câmera, o seu render da pista e o seu HUD completo (mini-mapa, rotação, velocidade, tempo, combustível, nitros, marcha e posição).
- O simulador é um só: as duas metades leem o mesmo estado (ADR-0004).

## Consequências
- O render pseudo-3D (ticket 03) recebe a altura útil como parâmetro e não pode assumir 224 linhas.
- Os sprites de carro precisam ficar legíveis em 112 linhas de altura.
- O HUD (ticket 10) é desenhado para meia tela.
