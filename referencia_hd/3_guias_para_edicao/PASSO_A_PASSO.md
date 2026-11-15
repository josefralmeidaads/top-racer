# Lacunas — passo a passo guiado para o GPT (uma etapa por vez)

Pedido do usuário (2026-11-15, 16h40; renumerado às 17h12: pneus = etapas 1–20): parar o pit e focar nas lacunas; cada etapa com o
arquivo, a seleção, o prompt exato e o que o Claude confere. Substitui as etapas de pneus do
`lacuna1_carros/PEDIDOS.md` (a 1ª tentativa de pneus, na folha inteira, não serviu: os sulcos de
~20 px não andaram).

## Regras de cada etapa

1. Use **a mesma conversa do GPT** que gerou os painéis (ele tem as referências).
2. Envie **só** o arquivo da etapa. Onde diz "seleção: imagem inteira", não precisa pintar.
   Onde diz "seleção rosa", pinte com o pincel só onde está rosa na guia (pode passar um pouco).
3. Cole o prompt **exatamente** (começa com `ETAPA N`). Se o GPT pedir confirmação, responda:
   `Sim, siga exatamente o prompt da ETAPA N, sem mudar nada fora do que foi pedido.`
4. Baixe sem recortar e me mande com o nome indicado. **Uma etapa por vez**: eu confiro e digo
   "OK, próxima" ou "refazer" (com o motivo e um prompt corrigido).
5. Do resultado eu uso **só** a área pedida; o resto continua bit a bit do painel original.

O que eu confiro em toda etapa: tamanho 1536×1024, alinhamento com a guia (deslocamento ≤ 6 px),
e se a mudança pedida aconteceu **dentro** da área (medida, não só no olho).

---

## Lacuna 1 — carros na corrida (folha A)

### ETAPAS 1 a 20 — pneus girando (o GPT faz as 3 fases, uma por geração)

Histórico: (16h47) pedir para "descer" os sulcos do painel não muda nada (vistos de trás são
riscos verticais); (17h04) em trios, o GPT desenhou sulcos horizontais bons mas repetiu a mesma
altura nas 3 fases; (17h06) fases 2/3 por deslocamento no código deixaram ruído — **reprovado
pelo usuário (17h09)**: o GPT faz cada fase numa geração, guiado por **marquinhas rosa** na altura
exata de cada sulco. As marcas ficam fora do pneu e são descartadas.

Por carro, 5 etapas (A–E):
- **A — traseiros fase 1:** guia em trios `pneus_3fases/lacuna1_pneus3_<carro>_traseiros.png`,
  prompt T (só a coluna FASE 1 vale).
- **B — traseiros fase 2** e **C — traseiros fase 3:** guias `pneus_fases_gpt/lacuna1_pneus_<carro>_fase2_guia.png`
  e `..._fase3_guia.png` (os pneus da fase 1 aprovada + marcas rosa). **São geradas por mim
  depois que a A do carro é aprovada.** Prompt M.
- **D — rodas de lado fase 2:** `pneus_fases_gpt/lacuna1_rodas_lado_<carro>_guia.png`, prompt L2.
- **E — rodas de lado fase 3:** sem anexo (em cima do resultado da D), prompt L3.

| Etapas | Carro |
|---|---|
| 1 (A, aprovada 17h06) · 2 (B) · 3 (C) · 4 (D) · 5 (E) | vermelho |
| 6 · 7 · 8 · 9 · 10 | branco |
| 11 · 12 · 13 · 14 · 15 | roxo |
| 16 · 17 · 18 · 19 · 20 | azul |

Seleção: imagem inteira (sem pincel) em todas.

**Prompt T — fase 1 (A):**
```
ETAPA N. Esta imagem mostra os pneus de um carro em pixel art 16-bit, vistos de trás e
ampliados. Cada pneu aparece 3 vezes lado a lado, nas colunas FASE 1, FASE 2 e FASE 3. Em TODOS
os ladrilhos, desenhe na borracha preta do pneu (a parte escura de baixo) sulcos HORIZONTAIS:
3 linhas finas, escuras e retas que atravessam a borracha de um lado ao outro, igualmente
espaçadas, com o mesmo espaçamento nas 3 fases. FASE 1: a primeira linha logo no alto da
borracha. FASE 2: todas as linhas um terço do espaçamento MAIS PARA BAIXO que na FASE 1.
FASE 3: dois terços do espaçamento mais para baixo que na FASE 1. Assim, passando FASE 1, 2, 3
e de novo 1, as linhas descem como num pneu girando. Fora isso, mantenha cada ladrilho
exatamente igual ao original: mesma forma e contorno do pneu, mesma lataria, mesmo fundo
branco, mesmas posições e tamanhos dos ladrilhos e as mesmas faixas brancas entre eles, imagem
em 1536×1024. Não mude os rótulos FASE e não acrescente outro texto.
```
**Prompt M — fases 2 e 3 com marcas (B e C):**
```
ETAPA N. Esta imagem mostra os pneus de um carro em pixel art 16-bit, vistos de trás e
ampliados, já com sulcos horizontais na borracha. Do lado esquerdo e do lado direito de cada
pneu há marquinhas cor-de-rosa. Redesenhe CADA pneu igual, mudando só os sulcos horizontais:
cada sulco deve ficar exatamente na altura de um par de marquinhas rosa (a da esquerda e a da
direita), atravessando a borracha de um lado ao outro, com a mesma espessura e a mesma cor de
agora; onde não houver marquinha, não deve haver sulco. Não mude mais nada: mesma forma e
contorno do pneu, mesma lataria, mesmo fundo branco, mesmas posições e tamanhos dos pneus,
imagem em 1536×1024. Não apague nem mova as marquinhas rosa e não acrescente texto.
```
**Prompt L2 — rodas de lado, fase 2 (D):**
```
ETAPA N. Esta imagem mostra rodas de um carro em pixel art 16-bit vistas de lado, ampliadas.
Em CADA roda, gire o aro (os raios) um terço do espaço entre dois raios, no sentido em que a
roda gira quando o carro anda para a frente. Não mude mais nada: mesmo pneu, mesmo contorno,
mesma lataria, mesmo fundo branco, mesmas posições e tamanhos das rodas, imagem em 1536×1024.
Não acrescente texto.
```
**Prompt L3 — rodas de lado, fase 3 (E), sem anexo:**
```
ETAPA N. Na imagem que você acabou de gerar (ETAPA anterior), gire o aro (os raios) de CADA
roda mais um terço do espaço entre dois raios, no mesmo sentido. Não mude mais nada: mesmo pneu,
mesmo contorno, mesma lataria, mesmo fundo branco, mesmas posições e tamanhos das rodas, imagem
em 1536×1024. Não acrescente texto.
```
Eu confiro: A = 3 linhas horizontais em cada ladrilho da FASE 1; B/C = cada linha na altura
das marcas (medido, tolerância 1 px a 1×); D/E = o aro girou em relação à fase anterior e o
pneu/contorno ficaram no lugar.

### ETAPAS 21 a 30 — sujo, faróis e inclinação (guias de 2 carros, 1:1)

Arquivos (`lacuna1_carros/`): envie o `..._original.png`; a área rosa está no `..._guia_<tipo>.png`.

| Etapa | Enviar | Seleção rosa de | Prompt | Me mande como |
|---|---|---|---|---|
| 21 | `lacuna1_vermelho_branco_original.png` | `..._guia_sujo.png` | A (grama) | `etapa21_vb_sujo_grama.png` |
| 22 | idem | `..._guia_sujo.png` | A (areia) | `etapa22_vb_sujo_areia.png` |
| 23 | idem | `..._guia_farois.png` | B | `etapa23_vb_farois.png` |
| 24 | idem | `..._guia_inclinacao.png` | C (subida) | `etapa24_vb_subida.png` |
| 25 | idem | `..._guia_inclinacao.png` | C (descida) | `etapa25_vb_descida.png` |
| 26 | `lacuna1_roxo_azul_original.png` | `..._guia_sujo.png` | A (grama) | `etapa26_ra_sujo_grama.png` |
| 27 | idem | `..._guia_sujo.png` | A (areia) | `etapa27_ra_sujo_areia.png` |
| 28 | idem | `..._guia_farois.png` | B | `etapa28_ra_farois.png` |
| 29 | idem | `..._guia_inclinacao.png` | C (subida) | `etapa29_ra_subida.png` |
| 30 | idem | `..._guia_inclinacao.png` | C (descida) | `etapa30_ra_descida.png` |

**Prompt A — sujo** (grama: "terra marrom-escura e grama verde" / "pela grama"; areia: "poeira e
areia bege/ocre" / "pela areia do deserto"):
```
ETAPA N. Edite SOMENTE a área selecionada: a parte de baixo da lataria de todos os carros.
Acrescente respingos e manchas de terra marrom-escura e grama verde por cima da pintura, como um
carro que passou pela grama, no mesmo estilo pixel art 16-bit do desenho (pixels nítidos, sem
desfoque, contorno preto). Mantenha a forma, o contorno, a cor da pintura entre as manchas, a
placa, o para-choque, o difusor e os escapes exatamente como estão; só aparecem as manchas por
cima. Não altere nada fora da seleção. Não mude o tamanho da imagem (1536×1024), o
enquadramento nem o fundo branco. Não acrescente texto.
```
**Prompt B — faróis na freada e no nitro:**
```
ETAPA N. Edite SOMENTE a área selecionada: o fundo branco em volta dos carros da 2ª fileira
(FREANDO) e da 4ª fileira (NITRO) de cada carro. Desenhe ali o brilho amarelo-claro dos faróis
acesos exatamente como ele aparece na 3ª fileira (FARÓIS) do mesmo carro e do mesmo ângulo:
mesmo formato, mesmo tamanho, mesma cor, mesma intensidade, sumindo no branco. Não toque nos
carros, nas lanternas nem nas chamas do nitro. Não altere nada fora da seleção. Não mude o
tamanho da imagem (1536×1024), o enquadramento nem o fundo branco. Não acrescente texto.
```
**Prompt C — inclinação** (subida: frase 1; descida: frase 2):
```
ETAPA N. Edite a área selecionada, que cobre todos os carros. Redesenhe cada carro EXATAMENTE
como ele está (mesmo modelo, mesma pintura, mesmas cores, mesmas lanternas, mesmos escapes,
mesmo estado — normal, freando, faróis ou nitro —, mesmo ângulo de direção, mesmo tamanho e mesmo
traço pixel art 16-bit com contorno preto), mudando só a perspectiva: [FRASE]. Cada carro continua
na mesma posição, com a base dos pneus na mesma linha. Não altere nada fora da seleção. Não mude
o tamanho da imagem (1536×1024), o enquadramento nem o fundo branco. Não acrescente texto,
logotipos nem nomes.
```
- Frase 1 (subida): `o carro está SUBINDO uma ladeira, então vemos a traseira um pouco mais de
  baixo — o teto e a tampa do motor aparecem menos, o para-choque, o difusor e os pneus aparecem
  um pouco mais, e o carro inclina levemente para trás`
- Frase 2 (descida): `o carro está DESCENDO uma ladeira, então vemos a traseira um pouco mais de
  cima — o teto, o vidro traseiro e a tampa do motor aparecem mais, o para-choque e os pneus
  aparecem um pouco menos, e o carro inclina levemente para a frente`

Eu confiro: sujo = manchas novas dentro da área e pintura igual entre elas; faróis = halo
amarelo dentro da área em todas as células de FREANDO e NITRO; inclinação = cada carro com o
mesmo modelo/estado/ângulo e o pé na mesma linha (comparo célula a célula e te mostro lado a lado).

---

## Lacuna 3 — cubo da roda sem pneu, visto de cima (ETAPA 31)

Arquivos (`lacuna3_cubos/`): envie `lacuna3_cubos_original.png`; seleção rosa como em
`lacuna3_cubos_guia.png` (os 4 cantos de cada carro). Embaixo da imagem está a tira do painel
"ESTADOS DO CARRO – TROCA DE PNEUS" como referência (fora da seleção).
```
ETAPA 31. Edite SOMENTE a área selecionada: os 4 cantos de cada um dos 4 carros vistos de cima.
Em cada canto desenhe o cubo da roda SEM o pneu, visto de cima, exatamente como na tira
"ESTADOS DO CARRO – TROCA DE PNEUS" que está embaixo da imagem (o quadradinho cinza-metálico com
parafusos que aparece no canto do carro quando o pneu é retirado), na escala de cada carro desta
imagem, no mesmo estilo pixel art 16-bit, com contorno escuro. Mantenha a lataria de cada carro
igual onde o cubo não cobre. Não altere os carros fora da seleção, nem o fundo, nem a tira de
baixo. Não mude o tamanho da imagem (1536×1024). Não acrescente texto.
```
Me mande como `etapa31_cubos.png`. Eu confiro: 16 cubos (4 por carro), cada um dentro do seu
canto, e a lataria fora dos cantos igual.

---

## Lacuna 2 — ciclos da equipe (ETAPA 32)

Arquivos (`lacuna2_equipe/`): envie `lacuna2_equipe_original.png` (as 9 poses do painel já na
escala do jogo); seleção rosa como em `lacuna2_equipe_guia.png` (as 4 faixas de baixo).
```
ETAPA 32. Edite SOMENTE a área selecionada (as 4 faixas de baixo). Desenhe nelas o MESMO
mecânico das 9 figuras do alto da imagem — mesmo macacão laranja, mesmo capacete branco com
viseira, mesmo tamanho na tela, mesmo traço pixel art 16-bit com contorno preto, sobre o mesmo
fundo azul-escuro liso, sem sombra nova. Cada faixa tem 4 quadros de um ciclo, lado a lado,
com espaço entre eles, todos virados para a DIREITA:
1ª faixa: andando (ciclo de 4 passos);
2ª faixa: correndo (ciclo de 4 passos);
3ª faixa: andando carregando um pneu igual ao "PNEU NORMAL" do painel do pit;
4ª faixa: andando carregando uma garrafa azul "N2O" igual à "NITRO CHEIO" do painel do pit.
Não altere as 9 figuras do alto nem os rótulos da esquerda. Não escreva texto. Não mude o
tamanho da imagem (1536×1024).
```
Me mande como `etapa32_equipe.png`. Eu confiro: 16 quadros, mesma altura das 9 poses (±5%),
mesmas cores do macacão/capacete (amostradas das 9 poses), virados para a direita.

---

## Lacuna 4 — estrada, céu, serras e objetos de beira HD

Fica para depois das etapas 1–32 (precisa de uma decisão sua sobre a origem de cada parte; eu
pergunto em seleção quando chegarmos nela).
