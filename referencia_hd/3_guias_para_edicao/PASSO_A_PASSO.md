# Lacunas — passo a passo guiado para o GPT (uma etapa por vez)

Pedido do usuário (2026-11-15, 16h40): parar o pit e focar nas lacunas; cada etapa com o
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

### ETAPAS 1 a 8 — pneus girando (3 fases com sulcos horizontais)

Refeito às 17h (decisão do usuário): a 1ª versão pedia para "descer" os sulcos do painel, que,
vistos de trás, são riscos **verticais** — risco vertical descendo fica igual, então o GPT não
mudou nada (48 pneus com deslocamento 0–1 px). Agora cada pneu vem em **trio** (FASE 1 | FASE 2 |
FASE 3) e o GPT desenha **sulcos horizontais** nas 3 fases de uma vez. A fase 1 também passa a
ser gerada. Rodas vistas de lado (ângulos 0 e 4) têm guia à parte (raios girando).

Arquivos (`lacuna1_carros/pneus_3fases/`):

| Etapa | Enviar | Prompt | Me mande como |
|---|---|---|---|
| 1 | `lacuna1_pneus3_vermelho_traseiros.png` | T | `etapa01_vermelho_traseiros.png` |
| 2 | `lacuna1_pneus3_vermelho_laterais.png` | L | `etapa02_vermelho_laterais.png` |
| 3 | `lacuna1_pneus3_branco_traseiros.png` | T | `etapa03_branco_traseiros.png` |
| 4 | `lacuna1_pneus3_branco_laterais.png` | L | `etapa04_branco_laterais.png` |
| 5 | `lacuna1_pneus3_roxo_traseiros.png` | T | `etapa05_roxo_traseiros.png` |
| 6 | `lacuna1_pneus3_roxo_laterais.png` | L | `etapa06_roxo_laterais.png` |
| 7 | `lacuna1_pneus3_azul_traseiros.png` | T | `etapa07_azul_traseiros.png` |
| 8 | `lacuna1_pneus3_azul_laterais.png` | L | `etapa08_azul_laterais.png` |

Seleção: imagem inteira (sem pincel).

**Prompt T — pneus vistos de trás:**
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
**Prompt L — rodas vistas de lado:**
```
ETAPA N. Esta imagem mostra as rodas de um carro em pixel art 16-bit vistas de lado, ampliadas.
Cada roda aparece 3 vezes lado a lado, nas colunas FASE 1, FASE 2 e FASE 3. FASE 1: deixe a roda
igual ao original. FASE 2: gire os raios do aro (e os desenhos da borracha, se houver) um terço
do espaço entre dois raios, no sentido em que a roda gira com o carro andando para a frente.
FASE 3: dois terços do espaço entre dois raios, no mesmo sentido. Mantenha o pneu, o contorno,
a lataria, o fundo branco, as posições, os tamanhos e as faixas brancas entre os ladrilhos
exatamente iguais, imagem em 1536×1024. Não mude os rótulos FASE e não acrescente outro texto.
```
**Atualização (17h06, decisão do usuário):** do GPT só vale a coluna **FASE 1** dos traseiros
(ele desenha os sulcos horizontais bem, mas repete a mesma altura nas 3 fases). As fases 2 e 3
são a fase 1 dele com as linhas descidas 1/3 e 2/3 do espaçamento, só na borracha
(`tools/ref_hd/build_tire_phases.py`). Etapa 1 aprovada assim.

Eu confiro: nos traseiros, 3 linhas horizontais em cada ladrilho da FASE 1; o contorno do pneu no mesmo lugar. Nos
laterais, o aro girado na FASE 2 e na FASE 3 e a FASE 1 igual ao original.

### ETAPAS 9 a 18 — sujo, faróis e inclinação (guias de 2 carros, 1:1)

Arquivos (`lacuna1_carros/`): envie o `..._original.png`; a área rosa está no `..._guia_<tipo>.png`.

| Etapa | Enviar | Seleção rosa de | Prompt | Me mande como |
|---|---|---|---|---|
| 9 | `lacuna1_vermelho_branco_original.png` | `..._guia_sujo.png` | A (grama) | `etapa09_vb_sujo_grama.png` |
| 10 | idem | `..._guia_sujo.png` | A (areia) | `etapa10_vb_sujo_areia.png` |
| 11 | idem | `..._guia_farois.png` | B | `etapa11_vb_farois.png` |
| 12 | idem | `..._guia_inclinacao.png` | C (subida) | `etapa12_vb_subida.png` |
| 13 | idem | `..._guia_inclinacao.png` | C (descida) | `etapa13_vb_descida.png` |
| 14 | `lacuna1_roxo_azul_original.png` | `..._guia_sujo.png` | A (grama) | `etapa14_ra_sujo_grama.png` |
| 15 | idem | `..._guia_sujo.png` | A (areia) | `etapa15_ra_sujo_areia.png` |
| 16 | idem | `..._guia_farois.png` | B | `etapa16_ra_farois.png` |
| 17 | idem | `..._guia_inclinacao.png` | C (subida) | `etapa17_ra_subida.png` |
| 18 | idem | `..._guia_inclinacao.png` | C (descida) | `etapa18_ra_descida.png` |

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

## Lacuna 3 — cubo da roda sem pneu, visto de cima (ETAPA 19)

Arquivos (`lacuna3_cubos/`): envie `lacuna3_cubos_original.png`; seleção rosa como em
`lacuna3_cubos_guia.png` (os 4 cantos de cada carro). Embaixo da imagem está a tira do painel
"ESTADOS DO CARRO – TROCA DE PNEUS" como referência (fora da seleção).
```
ETAPA 19. Edite SOMENTE a área selecionada: os 4 cantos de cada um dos 4 carros vistos de cima.
Em cada canto desenhe o cubo da roda SEM o pneu, visto de cima, exatamente como na tira
"ESTADOS DO CARRO – TROCA DE PNEUS" que está embaixo da imagem (o quadradinho cinza-metálico com
parafusos que aparece no canto do carro quando o pneu é retirado), na escala de cada carro desta
imagem, no mesmo estilo pixel art 16-bit, com contorno escuro. Mantenha a lataria de cada carro
igual onde o cubo não cobre. Não altere os carros fora da seleção, nem o fundo, nem a tira de
baixo. Não mude o tamanho da imagem (1536×1024). Não acrescente texto.
```
Me mande como `etapa19_cubos.png`. Eu confiro: 16 cubos (4 por carro), cada um dentro do seu
canto, e a lataria fora dos cantos igual.

---

## Lacuna 2 — ciclos da equipe (ETAPA 20)

Arquivos (`lacuna2_equipe/`): envie `lacuna2_equipe_original.png` (as 9 poses do painel já na
escala do jogo); seleção rosa como em `lacuna2_equipe_guia.png` (as 4 faixas de baixo).
```
ETAPA 20. Edite SOMENTE a área selecionada (as 4 faixas de baixo). Desenhe nelas o MESMO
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
Me mande como `etapa20_equipe.png`. Eu confiro: 16 quadros, mesma altura das 9 poses (±5%),
mesmas cores do macacão/capacete (amostradas das 9 poses), virados para a direita.

---

## Lacuna 4 — estrada, céu, serras e objetos de beira HD

Fica para depois das etapas 1–20 (precisa de uma decisão sua sobre a origem de cada parte; eu
pergunto em seleção quando chegarmos nela).
