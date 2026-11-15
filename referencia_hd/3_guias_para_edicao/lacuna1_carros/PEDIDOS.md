# Lacuna 1 — carros na corrida (folha A): pedidos ao editor (ChatGPT, edição com seleção)

> **Atualizado (16h40):** siga `../PASSO_A_PASSO.md`. Os pedidos 1 e 2 (pneus na folha inteira)
> foram substituídos pelas grades ampliadas `pneus_4x/` (a 1ª tentativa não moveu os sulcos).

Gerado por `tools/ref_hd/make_guides_cars.py` a partir de
`referencia_hd/1_originais/carros_sprite_sheet_alta_qualidade.png` (conferir o SHA256 antes).
Método aprovado pelo usuário em 2026-11-15 (16h20).

## Como fazer cada geração

0. Use **a mesma conversa do ChatGPT em que ele gerou a folha de carros** (pedido do usuário,
   16h21): ele já tem a referência original e o estilo. Se não der, numa conversa nova envie
   também `carros_sprite_sheet_alta_qualidade.png` antes, dizendo "esta é a referência original
   que você gerou; não redesenhe nada fora da seleção".
1. No ChatGPT, envie o arquivo **`..._original.png`** da guia (não o rosa).
2. Abra a edição com seleção e pinte **só** a área que está rosa no `..._guia_<tipo>.png`
   correspondente (pode passar um pouco da borda; eu uso só a minha máscara).
3. Cole o pedido do tipo, **exatamente** como está abaixo.
4. Baixe o resultado **sem recortar nem redimensionar** e anexe aqui com o nome sugerido.

Do resultado eu aproveito **só** a área da máscara (`..._mascara_<tipo>.png`); todo o resto
continua bit a bit da folha original, com prova "0 pixels diferentes fora da máscara". Antes de
usar qualquer resultado no jogo, pergunto em seleção.

Guias: `lacuna1_vermelho_branco_*` e `lacuna1_roxo_azul_*` (2 carros em cada, as 4 fileiras
NORMAL, FREANDO, FARÓIS, NITRO × 5 ângulos, 1:1, num quadro branco 1536×1024).

## Pedidos (14 gerações: 7 por guia)

| # | Tipo / guia rosa | Nome do arquivo para anexar |
|---|---|---|
| 1 | pneus — fase 2 | `lacuna1_<guia>_pneus_fase2.png` |
| 2 | pneus — fase 3 | `lacuna1_<guia>_pneus_fase3.png` |
| 3 | sujo — grama | `lacuna1_<guia>_sujo_grama.png` |
| 4 | sujo — areia | `lacuna1_<guia>_sujo_areia.png` |
| 5 | faróis (freando e nitro) | `lacuna1_<guia>_farois.png` |
| 6 | inclinação — subida | `lacuna1_<guia>_subida.png` |
| 7 | inclinação — descida | `lacuna1_<guia>_descida.png` |

### 1. Pneus — fase 2 (guia `pneus`)
```
Edite SOMENTE a área selecionada. Ela cobre os pneus traseiros (e, nos carros de lado, as
rodas laterais) de todos os carros da imagem. Mantenha exatamente o mesmo desenho em pixel art:
mesmo tamanho, mesma forma, mesmo contorno preto, mesmas cores e mesma roda/aro de cada pneu.
A única mudança: as linhas e sulcos da banda de rodagem ficam deslocados PARA BAIXO em um terço
da distância entre duas linhas, como se cada pneu tivesse girado um pouco para a frente.
Não altere nada fora da seleção. Não mude o tamanho da imagem, o enquadramento, o fundo branco,
a lataria, as lanternas, as chamas nem o brilho dos faróis. Não acrescente texto.
```

### 2. Pneus — fase 3 (guia `pneus`)
O mesmo texto do item 1, trocando "um terço" por **"dois terços"**.

### 3. Sujo — grama (guia `sujo`)
```
Edite SOMENTE a área selecionada: a parte de baixo da lataria de todos os carros. Acrescente
respingos e manchas de terra escura e de grama verde por cima da pintura, como um carro que
passou pela grama, no mesmo estilo pixel art do desenho (pixels nítidos, sem desfoque, contorno
preto). Mantenha a forma, o contorno, a cor da pintura entre as manchas, a placa, o para-choque,
o difusor e os escapes exatamente como estão; só aparecem as manchas por cima.
Não altere nada fora da seleção. Não mude o tamanho da imagem, o enquadramento nem o fundo
branco. Não acrescente texto.
```

### 4. Sujo — areia (guia `sujo`)
O mesmo texto do item 3, trocando "terra escura e de grama verde" por **"poeira e areia
bege/ocre"** e "pela grama" por **"pela areia do deserto"**.

### 5. Faróis acesos na freada e no nitro (guia `farois`)
```
Edite SOMENTE a área selecionada: o fundo branco em volta dos carros das fileiras FREANDO
(2ª fileira de cada carro) e NITRO (4ª fileira). Desenhe ali o brilho amarelo-claro dos faróis
acesos exatamente como ele aparece na fileira FARÓIS (3ª fileira) do mesmo carro e do mesmo
ângulo: mesmo formato, mesmo tamanho, mesma cor, mesma intensidade, sumindo no branco.
Não toque nos carros, nas lanternas nem nas chamas do nitro. Não altere nada fora da seleção.
Não mude o tamanho da imagem, o enquadramento nem o fundo branco. Não acrescente texto.
```

### 6. Inclinação — subida (guia `inclinacao`)
```
Edite a área selecionada, que cobre todos os carros. Redesenhe cada carro EXATAMENTE como ele
está (mesmo modelo, mesma pintura, mesmas cores, mesmas lanternas, mesmos escapes, mesmo estado:
normal, freando, faróis ou nitro, mesmo ângulo de direção, mesmo tamanho e mesmo traço pixel art
com contorno preto), mudando só a perspectiva: o carro está SUBINDO uma ladeira, então vemos a
traseira um pouco mais de baixo — o teto e a tampa do motor aparecem menos, o para-choque, o
difusor e os pneus aparecem um pouco mais, e o carro inclina levemente para trás. Cada carro
continua na mesma posição, com o pé (base dos pneus) na mesma linha.
Não altere nada fora da seleção. Não mude o tamanho da imagem, o enquadramento nem o fundo
branco. Não acrescente texto, logotipos nem nomes.
```

### 7. Inclinação — descida (guia `inclinacao`)
O mesmo texto do item 6, trocando a frase da perspectiva por: **"o carro está DESCENDO uma
ladeira, então vemos a traseira um pouco mais de cima — o teto, o vidro traseiro e a tampa do
motor aparecem mais, o para-choque e os pneus aparecem um pouco menos, e o carro inclina
levemente para a frente."**

## O que já sei que pode faltar (relatar depois)

- Os quadros inclinados ficam com o pneu do próprio desenho (sem as fases 2 e 3), sem sujo e sem
  o halo combinado, porque as máscaras das outras gerações foram medidas no carro reto.
- Na folha original, a fileira FARÓIS do roxo e do azul nos ângulos 0 e 4 já tem chama de nitro
  desenhada; a fileira FREANDO do azul tem brilho no escape. É do painel; fica como está.
- O sujo cobre a placa, o difusor e os escapes (o editor pode redesenhá-los); conto e mostro os
  pixels que mudarem dentro da máscara.
