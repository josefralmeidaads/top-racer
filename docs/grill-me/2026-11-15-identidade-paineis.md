# Grill-me 2026-11-15 — identidade dos painéis em alta fidelidade (branch experimental)

Contexto: na primeira fatia HD a arte foi **reinterpretada** pelo gerador de script e perdeu os
detalhes dos painéis. O usuário quer os **próprios painéis** (arte de referência anexada) como
sprites, 100% fiéis, e o jogo se adaptando a eles. Só na branch
`experiment/high-fidelity-pixel-art`; as regras de Top Gear, paleta de 92 cores e arte por
script (ADR-0006) **não valem** nesta branch.

## Decisões

| # | Decisão |
|---|---|
| Q1 | Jogo inteiro renderiza em **1024×896** (metades 1024×448). Sprites dos painéis em 1:1. |
| Q2 | Primeiro uma **demo no Godot + vídeo**; integrar no jogo depois da aprovação. |
| Q3 | Quadros que não existem (rotação do pneu, inclinações, sujo, freio+faróis, nitro+faróis): **aceitar e listar**. Estado por prioridade freio > nitro > faróis > normal; pneu parado; sem inclinação; adversários ao longe reduzidos com filtro de qualidade. Lista de quadros a gerar entregue depois. |
| Q4 | Pit refeito 100% com os painéis, um visual por clima vindo dos painéis de clima, com **todas** as funções atuais: medidor de combustível, mangueira que estufa só com fluxo, equipe andando e trocando a garrafa vazia pela cheia da mesa (estoque real), pneus de cravos no gelo, marcas tracejadas dos cravos, gotas com impacto, rastro de água na chuva, iluminação de pista escura/noite/tarde/tempestade. Nada do pit atual. |
| Q4b | (mensagem 13h34) **O que a equipe pega some do lugar** no box: pneus das pilhas, garrafas da mesa, bico/mangueira da bomba — e reaparece conforme a coreografia/estoque. |
| Q5 | Fundo do pit = **painel do clima ampliado 2× por duplicação de pixel** (sem perda), sem rótulo/carro/equipe pintados (só o chão escondido é reconstruído); peças vivas recortadas **1:1** dos painéis grandes (mesma escala). Largura que faltar é estendida com o asfalto/calçada do próprio painel. |
| Q6 | Equipe: agora só os 9 quadros originais (deslocamento + alternar pose/espelho); ciclos completos gerados depois no mesmo estilo. |
| Q7 | Novo clima **tarde (pôr do sol)**, luzes como o dia. |
| Q8 | Estrada pseudo-3D desenhada nítida em 1024; céu, serras e objetos de beira atuais ampliados 4× até serem refeitos em HD. |
| Q9 | Carro na corrida em **1:1** (~160 px). |
| Q10 | Partículas = nuvens pintadas dos painéis (fumaça, grama, poeira, spray, neve, água). |
| Q11 | Medidor de combustível do painel (bateria de barras), pelo valor real do simulador. |
| Q12 | Pneu tirado: recortar cada pneu do carro grande de cima como peça separada; embaixo, o cubo desenhado no mesmo estilo. |
| Q13 | Mangueira dinâmica desenhada com as cores do painel; bico e bomba recortados 1:1. |
| Q14 | Ficam no fundo: armário, monitor, caixote, poste, marcações. Peças vivas: carro, equipe, garrafas N2O, bomba com visor, bico, pneus (e as pilhas de pneus, pela Q4b). |
| Q15 | Chuva/neve pintadas ficam no fundo + camada animada por cima (gotas, flocos, impactos, rastros, marcas dos cravos). |
| Q16 | Resumo confirmado; começar pela extração 1:1 e pela demo. |
| Q18 | (15h40, depois da demo A × B) Carro na corrida = **só A** (folha de sprites, 5 ângulos × normal/freando/faróis/nitro). O misto daria um pulo de traço e de largura a cada curva/nitro. |
| Q19 | Recortes **B** (traseiras grandes, luz aditiva) **guardados como referência** em `assets/sprites/ref_hd/cars_b/`; nada no jogo usa. |
| Q20 | Pasta local do usuário trocada para a branch experimental. |
| Q21 | Próxima etapa: **pit com os painéis** (estrada nítida em 1024 fica para depois). Perguntas sempre em seleção **com a opção recomendada marcada**. |
| Q22 | Fundo do pit na metade 1024×448: **recorte 1:1** de `pit_bg_<clima>.png` em x 68–1092, y 35–483 (sai só asfalto/calçada à esquerda e um pouco de céu; box, colchete, número, poste e equipamentos inteiros). |
| Q23 | Equipe e itens a **1,5× por vizinho mais próximo** (proporção dos prints; sem cor nova). Carros de cima 1:1. |
| Q24 | Carros de cima: os pixels de contorno escondidos pelo logotipo da marca e pela moldura da célula são **completados copiando o contorno vizinho do próprio carro** (contagem exata relatada). Logotipos e nomes de marca nunca entram. |
| Q25 | **Luz do clima** nas peças vivas aplicada só na hora de desenhar, com fator **medido no próprio painel de climas**; arquivos intactos. |
| Q26 | Pilhas de pneus e mesa das garrafas (painel do box): recortadas 1:1 e **só as áreas escondidas completadas com pixels da própria peça** (topo do pneu de baixo, tampo da mesa), para pilhas 4→0 e mesa vazia + garrafas pelo estoque. |
| Q28 | Pneus das pilhas: **enquanto o carro entra no pit**, cada um dos 4 mecânicos tira um pneu da pilha (ele some da pilha nessa hora) e o deixa ao lado do box; a troca segue a coreografia atual, com o mesmo tempo de pit do simulador. |
| Q27 | Bomba **sem as mangueiras pintadas** (lateral coberta completada com a própria lateral); a mangueira dinâmica sai do bocal, nas cores do painel. |

## Fontes

- `carros_sprite_sheet_CONCEITO_ALTA_QUALIDADE.png` (1199×1312, fundo branco): 4 carros × 4 estados (normal, freando, faróis, nitro) × 5 ângulos — fonte dos carros na corrida.
- `pit_stop_conceito_referencia.png`: carros vistos de cima, box 704×112 de referência, 9 poses da equipe, itens (pneu, pneu com pino, N2O cheio/vazio, bico, medidor, lâmpada), sequência, estados de pneu, efeitos.
- `climas_pit_stop_referencia.png`: 8 climas do pit (dia, tarde, noite, pista escura, chuva, tempestade, gelo dia, gelo noite).
- `carros_quatro_modelos_referencia.png`, `carros_e_climas_referencia.png`: direção (traseiras grandes, reflexos do fogo por clima, partículas).
