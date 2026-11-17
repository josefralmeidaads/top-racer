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

### 2026-11-17 — 08a aprovada pelo usuário; luminária da skill no jogo
- O usuário aprovou o túnel do Rio (08a), a correção da luz (sem pisca-pisca, halo forte, túnel
  seco) e as correções de batida/spray/nitro/F5, e escolheu a **luminária desenhada pela skill**
  `pixel-art-studio` (nota 79 × 68 do script).
- No jogo: luminária de contrafluxo com a face virada para o carro, pendurada no teto (deitada no
  teto a perspectiva deixava a lente com 1–2 px): caixa INK (moldura de 0,12 m ≈ 1 px), lente de
  0,5 m em até 4 faixas × 3 colunas (`RoadTheme.tunnel_lens`, gerada em `make_desert_theme.gd`;
  luz de cima à esquerda: difusor, branco → creme → lâmpada, amarelo, dourado), com menos faixas
  ao longe (`TunnelRenderer.LENS_ROW_PICK`). Só cores que a luz do túnel não troca (o SUN do
  desenho vira INK lá dentro → creme `CAR_WHITE_HI`).
- A face é um retângulo reto na tela, desenhado em pixels inteiros, centrado e simétrico
  (`TunnelRenderer._lens_face`). Shader: o halo da luminária contorna a caixa (`lamp_lens`): anel
  claro cheio + borda pontilhada na cor da lâmpada, como o desenho, com o mesmo alcance de antes
  (2,5–4 px), medido da caixa; nenhuma luz pinta sobre uma lente; o feixe nasce embaixo da caixa. Postes sem mudança (240
  quadros de Las Vegas à noite idênticos antes/depois).
- Vídeos: `previas\pistas\luminaria_skill_tunel_<clima>_antes_depois.mp4` (6 climas),
  `luminaria_skill_tunel_6_climas.png`, `luminaria_skill_tunel_antes_depois_zoom.png`.
- Revisão: quality_check 100/90/90 (avisos = pontilhado do halo); pixel-art-reviewer HOLD 76 → **PASS 85** depois de centralizar a lente, fechar a moldura e usar 3 colunas a partir de 5 px. Code-review (padrões + spec) aplicado: códigos do halo com nome, `has_box`, nenhuma luz sobre a lente, alcance do halo mantido, teste dos postes sem caixa.
- Falta a **08b** (pit do Rio) para fechar o ticket.
