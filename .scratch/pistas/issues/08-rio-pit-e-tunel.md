Status: ready-for-agent
Type: feature
Blocked by: 06
Spec: ../spec.md

# 08 — Rio: pit e túnel

## O que construir
Pit do Rio: a mesma cena, chão no clima do Rio, guarda-sol e coqueiro no box. Túnel do Rio com a luz de túnel (paredes no tema do Rio).

### Pedido do usuário (2026-11-16)
O print do 05 em 0'29"96 era **dentro do túnel**: hoje ele só escurece tudo e o céu e o Cristo continuam aparecendo. O túnel do Rio precisa do desenho (paredes, teto, luminárias, boca do túnel na encosta) e **esconde o fundo** lá dentro.

## Critérios de aceite
- Testes: pit e túnel do Rio montados pela ficha.
- Vídeo do pit (rival e jogador) e da passagem no túnel; aprovação.

## Comments

### 2026-11-17 — 08a: túnel do Rio desenhado (feito; o pit fica para a 08b)
- `TunnelShape` (forma em metros: seção com cantos chanfrados, faixas da parede — rodapé, azulejo com fiadas, friso verde, concreto —, luminárias no teto a cada 10 m e a boca na encosta: morro de granito com mata em bolotas, muros de arrimo com juntas e moldura de concreto) e `TunnelRenderer` (projeta com a mesma conta da pista, de longe para perto, entre a pista e os objetos). Cores pelo tema (`RoadTheme`, grupo "Túnel", geradas por `make_desert_theme`/`make_rio_theme`).
- Dentro do túnel o céu e o Cristo somem (paredes e teto cobrem a tela); objetos e carros depois de uma boca só aparecem pelo vão; a boca atrás da crista da subida aparece por cima dela (`RoadProjection.point_ahead`).
- Luminárias: feixe quente saindo da lente (largura da lente) até o chão, com a luz no piso como a dos postes e halo; ao longe viram traços de tamanho fixo. Postes intocados.
- Pela saída, o lado de fora fica com a luz do clima da pista (janela no shader da troca de paleta, `RoadView.set_weather(luz, clima_de_fora)`).
- Revisor de pixel art (pixel-art-reviewer): boca PASS 84, interior PASS 82. Prévia: `tools/preview_tunnel.gd`.
- Falta (08b): pit do Rio (chão no clima do Rio, guarda-sol e coqueiro no box) e o vídeo do pit.
