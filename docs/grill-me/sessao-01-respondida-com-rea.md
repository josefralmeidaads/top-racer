# Sessão grill-me nº 1 — TOP_RACER (respondida com dados da REA e da emulação)

Formato da skill `grilling`: árvore de decisões em rodadas. Cada pergunta traz a **evidência** (seção de `docs/referencia/analise-top-gear.md`) e a **resposta recomendada**.

Legenda de status:
- ✅ **Fato**: respondido pela medição do original. Não precisa de decisão.
- 🟡 **Recomendação adotada provisoriamente**: decisão de design sua; o plano já segue a recomendação até você confirmar ou trocar.
- 🔴 **Decisão aberta**: o plano não avança nesse ramo sem a sua resposta.

---

## Rodada 1 — Fundação

❓ **Q1 – Gênero e visão**: o TOP_RACER é uma corrida arcade 2D pseudo-3D, com campeonato por regiões, rival principal, combustível, pit stop e nitro, para 1 ou 2 jogadores locais?
Evidência: §3, §6, §7.
➡️ Sim. 🟡

❓ **Q2 – Fidelidade**: "inspirado" significa reproduzir as **regras e a sensação** medidas, mas com **conteúdo 100% próprio** (traçados, carros, nomes de pilotos, arte, sons, música) e nada extraído da ROM?
Evidência: §2 e o aviso no topo da análise. Projeto privado, educacional e sem venda.
➡️ Sim, registrado na ADR-0002. 🟡 Fortemente recomendado.

❓ **Q3 – Resolução e estética**: imagem interna de 256×224, escala inteira, pixels nítidos e paleta limitada por região?
Evidência: §7 (resolução nativa) e §8 (paletas). O projeto Godot já está configurado assim.
➡️ Sim. ✅

❓ **Q4 – Técnica de desenho da pista**: pseudo-3D clássico (pista como lista de segmentos projetados linha a linha, sprites escalados, parallax), em vez de 3D real?
Evidência: §8 (pista desenhada por linhas, faixas alternadas, horizonte em parallax).
➡️ Sim, registrado na ADR-0001. Guia na skill do projeto `pseudo3d-road`. ✅

❓ **Q5 – Tela dividida**: o original divide a tela **sempre**, mesmo com 1 jogador (você em cima, rival COMPUTER embaixo). No TOP_RACER: tela cheia no modo 1 jogador e dividida só com 2 jogadores locais, com o rival marcado no mini-mapa e uma seta "rival" na tela?
Evidência: §7.
➡️ Tela cheia em 1P e dividida em 2P (adendo nosso). 🔴 **Decisão sua**: muda o enquadramento de toda a arte e do HUD.

❓ **Q6 – Plataforma e controles**: Windows desktop, com teclado (setas/WASD) e controle?
Evidência: §4 (esquema do original).
➡️ Sim, com as ações `accelerate`, `brake`, `steer_left`, `steer_right`, `nitro`, `pause`, além de `gear_up`/`gear_down` no câmbio manual. 🟡

---

## Rodada 2 — Núcleo de jogo (depende de Q1–Q4)

❓ **Q7 – Carros**: 4 carros **desenhados por nós**, com os mesmos 4 eixos da ficha (velocidade máxima, 0–100, aderência, consumo) e os mesmos trade-offs do original?
Evidência: §5. Os alvos iniciais de tuning são:
- 0–100 km/h: 2,0 / 2,2 / 2,7 / 3,0 s.
- Consumo acima de 150 km/h: 144 / 164 / 187 / 210 un/s, com tanque de 43.007 un.
➡️ Sim. Nomes e visuais próprios. 🟡

❓ **Q8 – Câmbio**: AUTO e MANUAL, 5 marchas, com trocas automáticas em ≈ 40/77/96/130 km/h?
Evidência: §5.
➡️ Sim. ✅

❓ **Q9 – Combustível e pit stop**: o consumo cresce com a velocidade, não há gasto parado, e sem combustível o carro para em ~4 s. O pit lane é uma faixa lateral com placa "PITS", e corta para uma **cena vista de cima** com reabastecimento de ~11 s para o tanque cheio, permitindo sair antes?
Evidência: §6.
➡️ Sim. Adendo nosso: o mini-mapa marca a entrada do pit, e o medidor pisca abaixo de 25%. 🟡

❓ **Q10 – Nitro**: 3 por corrida, levando de ~68 a ~215 km/h em ~2,3 s, sem recarga no pit?
Evidência: §6.
➡️ Sim. ✅ (A recarga no pit seria um adendo; recomendo não ter.)

❓ **Q11 – Colisões e fora da pista**: batida em carro = perda forte de velocidade + empurrão lateral de ~0,7 s; objetos de beira de pista empurram; fora da pista, teto de ~66 km/h; nas curvas, a pista desloca o carro para fora se ele não esterçar?
Evidência: §6.
➡️ Sim. ✅

❓ **Q12 – Adversários**: 19 pilotos de IA mais 1 **rival principal** com IA melhor, que usa nitro e pit e pontua no ranking?
Evidência: §6 (rival COMPUTER, 20 carros).
➡️ Sim. Adendo: um "rubber-band" leve, que varia com a dificuldade. 🟡

❓ **Q13 – Campanha e progresso**: 8 regiões × 4 pistas (3 a 8 voltas), pontos 20-15-12-10-8-6-4-3-2-1, ranking de 20 pilotos e corte no **5º lugar**. Sem senhas: **salvamento automático** por região?
Evidência: §3 (senhas, sem SRAM) e §6 (pontos e corte).
➡️ Sim para a estrutura. Save automático é adendo nosso. 🟡 (O corte no 5º lugar é *inferido* e pode ser ajustado.)

❓ **Q14 – Dificuldade**: 3 níveis (Amador, Profissional, Campeonato) que mudam a velocidade da IA (+0/+5/+10%), a agressividade e o corte de classificação?
Evidência: §3 (os níveis existem). O efeito no original **não foi medido**.
➡️ Sim, como definição nossa. 🟡

❓ **Q15 – Áudio**: efeitos próprios, com o motor sintetizado pela rotação (procedural) e batida, nitro, pit, largada e menus gerados com `rfxgen`. Música própria por região. **Quem compõe a música** e em qual ferramenta (tracker estilo chiptune, como o Furnace, ou outra)?
Evidência: §9.
➡️ Efeitos: procedural + rfxgen 🟡. Música: 🔴 **decisão sua** (autor e ferramenta). Até lá, sem música ou com um placeholder silencioso.

❓ **Q16 – Pipeline de arte**: a skill `layer-pixel-art` depende de uma **conta paga no Layer.ai**. As opções são:
- (a) usar o Layer;
- (b) desenhar à mão (Aseprite/LibreSprite);
- (c) começar com placeholders gerados por código e trocar depois.
➡️ (c) para a fatia vertical, depois (a) ou (b). 🔴 **Decisão sua**: envolve custo e/ou o seu tempo.

---

## Rodada 3 — Conteúdo e produção (depende das rodadas 1–2)

❓ **Q17 – Primeira entrega (fatia vertical)**: uma pista completa e jogável (tema deserto, 3 voltas), 1 carro, rival + 19 IA, combustível, nitro, pit, HUD completo, resultados e pontos, tudo com arte placeholder e efeitos próprios?
➡️ Sim. É a spec em `.scratch/fatia-vertical/spec.md`. 🟡

❓ **Q18 – Formato das pistas**: cada pista é um `Resource` do Godot (`.tres`) com a lista de segmentos (comprimento, curva, elevação, objetos de beira, zona de pit), as voltas e o tema. Editor visual só mais tarde?
➡️ Sim. 🟡

❓ **Q19 – Nomes e lugares**: pistas em cidades reais (nomes de lugar são fatos), com **traçados próprios**, sem marca "Top Gear" e pilotos de IA com nomes inventados?
➡️ Sim. 🔴 **Confirme se quer cidades reais** ou um mundo fictício.

❓ **Q20 – Testes (skills tdd + godot-testing)**: GUT para a lógica pura (física, combustível, nitro, voltas, pontos e corte) rodando headless, e smoke test de cena para o render?
➡️ Sim, registrado na ADR-0004. 🟡

❓ **Q21 – Calibração**: usar a telemetria do original (`referencia/original/telemetria/*.csv`) como **alvos numéricos com tolerância** nos testes de tuning (ex.: 0–100 km/h, trocas de marcha, teto fora da pista, tempo de reabastecimento)?
➡️ Sim, registrado na ADR-0003. 🟡

❓ **Q22 – Adendos de clima**: neve com 15% menos aderência e noite com faróis? Chuva fica para depois da campanha?
➡️ Neve e noite sim; chuva depois. 🟡

---

## Fronteira atual

Faltam 4 decisões suas: **Q5** (tela dividida), **Q15** (música), **Q16** (arte) e **Q19** (cidades reais ou mundo fictício). Os tickets que dependem delas estão com `Status: needs-info`. O resto do plano segue as recomendações acima até você confirmar.

---

## Respostas do usuário — 2026-11-13 (fronteira fechada)

| Pergunta | Decisão | Registro |
|---|---|---|
| **Q5 – Tela dividida** | **Igual ao original: sempre dividida**, inclusive com 1 jogador. Jogador em cima, rival embaixo, HUD completo em cada metade. | ADR-0005 |
| **Q15 – Música** | Compor no **Furnace** (tracker gratuito, GPL, com o chip do SNES), exportar loops em OGG. Alternativa leve: BeepBox/JummBox (web). Até a trilha final existir, usar **placeholders gerados por script**. | ADR-0007 |
| **Q16 – Arte** | **Gerada por script GDScript, headless e determinística**, no modelo do pipeline do projeto `scanline-racer` (paleta única, `PixelCanvas`, "painters", verificadores de paleta, âncora e encaixe). Retoques manuais no **Pixelorama** (gratuito, MIT). `layer-pixel-art` só como regras (grade, paleta, sem anti-aliasing), sem o serviço pago. | ADR-0006 |
| **Q19 – Lugares** | **Igual ao original**: as mesmas 8 regiões e 32 cidades/países, com as mesmas distâncias por volta e número de voltas (análise §10). Traçados recriados por nós a partir da forma do mapa, sem dados extraídos da ROM. | ADR-0002 (nota) |
| **Recorte dos 14 tickets** | **Aprovado** como recomendado. Os tickets 13 e 14 deixam de esperar e ficam `ready-for-agent`. | `.scratch/fatia-vertical/` |

Todas as recomendações 🟡 da sessão ficam confirmadas. A fronteira está vazia, e a fase 1 pode começar.
