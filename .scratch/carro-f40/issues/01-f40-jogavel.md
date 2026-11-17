Status: done (retirada do jogo pelo usuário em 2026-11-17; arquivos mantidos)
Type: feature
Blocked by: —

# 01 — F40 (teste do Pixel Engine) jogável e compatível

## Pedido do usuário (2026-11-17)
"Pegue o carro vermelho que temos e crie ele compatível com nosso projeto porém bem mais bonito e
detalhado usando o Pixel Engine: uma Ferrari F40 (4 escapes), sprite sheet de todos os ângulos que
temos, estilo SNES [...] crie todos os estados e animações para esse sprite se tornar compatível,
totalmente jogável no jogo atual."

## Decisões
- É um **teste** da ferramenta: entra como um **5º carro** (`f40`, mesma ficha do vermelho), escolhido
  pelo F5 ou `--car=f40`. O vermelho do modelo 3D continua igual (nada some se o teste for recusado).
- ADR-0006 (arte gerada por script): a fonte da F40 é a imagem gerada pelo Pixel Engine (guardada em
  `tools/art/source/`), e **todo o resto é script GDScript determinístico** (`tools/art/f40_art.gd`):
  mapeamento para a nossa paleta, quadros 88×44, espelho das viradas da esquerda, fases do pneu,
  freio, pneu sujo, tamanhos de longe, vista de cima com os 16 estados de pneus e pontos de referência.
  Se o usuário aprovar, registrar a exceção num ADR novo.
- Créditos: 100 por mês. Traseira: `nb_pro` (36). Vista de cima: `nb_flash_2_1` (12).

## Critérios de aceite
- Folha traseira 1320×528 (5 viradas × 3 fases, 3 inclinações × 4 variantes), só cores da paleta
  (a troca de paleta dos climas funciona: noite, túnel, chuva).
- Variante de freio acende as lanternas (`BRAKE_LIGHT`); pneu sujo com terra; as linhas do pneu andam
  nas 3 fases; as viradas da esquerda espelham as da direita.
- Folha de longe nos 15 tamanhos (`FAR_SCALES`), 5 viradas × (normal, freio).
- Vista de cima 16 quadros (pneus tirados pela equipe) + sombra; rodas onde a equipe trabalha.
- `resources/cars/f40.tres` com escapes (4, em pares), lanternas, pneus e frente de cada quadro.
- Ficha `f40` no tuning; F5 passa por ela; a corrida inteira roda com ela (jogador e adversário).
- Testes GUT; `quality_check` + `pixel-art-reviewer`; vídeos antes/depois (vermelho × F40) de dia, à
  noite, no túnel, na chuva, freando, com nitro e no pit.

## Comments

### 2026-11-17 — feito
- Pixel Engine (créditos: 100 → 34): traseira 3×3 com `nb_pro` (36), vista de cima com `nb_flash_2_1`
  (12); duas tentativas de vista de cima no tamanho do jogo não serviram (`nb_flash_2_1` 12: redesenhou
  em 243×172 ignorando o tamanho; `pe_image_v1` 6: 60×40 certo, mas em 3/4). O usuário também tentou
  pelo site com pixels 4×4: veio 219×219 com pixels finos (o Pixel Engine não respeita o tamanho pedido
  nos modelos que aceitam imagem).
- `tools/art/f40_art.gd` (determinístico, no `gen_sprites.gd` e no `make_car_sheet.gd`): paleta só com
  as cores dos carros do jogo, limpeza de pixel solto (skill pixel-art-studio), quadros alinhados ao pé
  do vermelho, espelho, lanternas (laranja de fora + vermelha de dentro) → TAIL_LIGHT/BRAKE_LIGHT, pneu
  com TREAD_LINE nas 3 fases e terra no sujo, escapes (cinza do centro, 2 pares), pneus de trás e frente
  do modelo; 15 tamanhos de longe por `PixelCanvas.reduced`; vista de cima reduzida a 56 px com pneus
  redesenhados nítidos e o cubo no lugar do pneu tirado.
- Ficha `f40` (igual à do vermelho) no fim de `tuning.cars`: entra no F5, no `--car=f40` e no pelotão.
- Testes: `tests/unit/test_f40.gd` (11). `generate.sh --verify`: determinismo ok (506 arquivos).
- Limite conhecido: na vista de cima (pit, 60×40) a F40 perde detalhe (a arte gerada tem ~200 px).
  Para manter a qualidade seria preciso um carro maior no pit (decisão do usuário).

## Decisão do usuário (2026-11-17): retirada do jogo, arquivos mantidos
"A Ferrari F40 retire do jogo mas deixe os arquivos [...] vamos utilizar os carros originais."
- Saiu só da lista de carros (`resources/tuning_padrao.tres`): o jogo volta aos 4 originais
  (vermelho, branco, roxo, azul); o F5 não passa por ela, o pelotão não a usa e `--car=f40` cai
  no vermelho (testes em `tests/unit/test_f40.gd`).
- Ficam no repositório e continuam gerados: `tools/art/f40_art.gd`, as fontes em
  `tools/art/source/`, `resources/cars/f40.tres` e as folhas em `assets/sprites/` (traseira, longe,
  vista de cima e sombra). Para voltar, basta pôr de novo a ficha `car_f40` na lista.
- Como a F40 não fica no jogo, a exceção ao ADR-0006 **não** é registrada.
- Prova: `previas\carro-f40\f5_sem_f40_4_originais.mp4` e `f5_quadros.png`.
