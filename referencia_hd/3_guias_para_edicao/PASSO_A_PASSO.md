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

### ETAPAS 1 a 8 — pneus girando (fase 2 e fase 3; a fase 1 é o pneu do painel)

Arquivos (`lacuna1_carros/pneus_4x/`): `lacuna1_pneus_<carro>_grade.png` — cada pneu da folha
recortado e ampliado 5× numa grade (um ladrilho por pneu, 47–48 por carro).

| Etapa | Enviar | Fase | Me mande como |
|---|---|---|---|
| 1 | `lacuna1_pneus_vermelho_grade.png` | 2 (1/3) | `etapa01_pneus_vermelho_fase2.png` |
| 2 | `lacuna1_pneus_vermelho_grade.png` | 3 (2/3) | `etapa02_pneus_vermelho_fase3.png` |
| 3 | `lacuna1_pneus_branco_grade.png` | 2 | `etapa03_pneus_branco_fase2.png` |
| 4 | `lacuna1_pneus_branco_grade.png` | 3 | `etapa04_pneus_branco_fase3.png` |
| 5 | `lacuna1_pneus_roxo_grade.png` | 2 | `etapa05_pneus_roxo_fase2.png` |
| 6 | `lacuna1_pneus_roxo_grade.png` | 3 | `etapa06_pneus_roxo_fase3.png` |
| 7 | `lacuna1_pneus_azul_grade.png` | 2 | `etapa07_pneus_azul_fase2.png` |
| 8 | `lacuna1_pneus_azul_grade.png` | 3 | `etapa08_pneus_azul_fase3.png` |

Seleção: imagem inteira. Prompt (troque N e a fração: fase 2 = "UM TERÇO", fase 3 = "DOIS TERÇOS"):
```
ETAPA N. Esta imagem é uma grade de recortes AMPLIADOS dos pneus de um carro em pixel art
16-bit (vista de trás e, em alguns, a roda vista de lado). Edite TODOS os ladrilhos. Em cada
ladrilho mantenha tudo exatamente igual — mesma posição, mesmo tamanho, mesma forma do pneu,
mesmas cores, mesmo contorno preto, mesma lataria e mesmo fundo branco — e mude SÓ a borracha:
as ranhuras/sulcos da banda de rodagem ficam deslocados PARA BAIXO em UM TERÇO do espaço entre
dois sulcos, como se o pneu tivesse girado para a frente. Nas rodas vistas de lado, gire também
os raios do aro em UM TERÇO do espaço entre dois raios, no sentido de o carro andar para a
frente. Não mova, não junte, não apague e não redimensione os ladrilhos; mantenha as faixas
brancas entre eles e a imagem em 1536×1024. Não acrescente texto.
```
Eu confiro: em cada ladrilho, o desenho da borracha andou para baixo (correlação vertical) e o
contorno do pneu ficou no mesmo lugar. Ladrilho que não mudou entra na lista de "refazer".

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
