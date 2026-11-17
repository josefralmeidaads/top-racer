# Análise do Top Gear (SNES, EUA) — referência para o TOP_RACER

> Uso **privado e educacional**. Este documento registra **fatos medidos** (números, regras, comportamentos) e **descrições** do jogo original.
> **Nenhum gráfico, som, música, texto ou código da ROM entra no TOP_RACER.** As capturas ficam só como referência local em `referencia/original/` (fora do git).

## 1. Como foi medido

| Fonte | O que deu | Confiança |
|---|---|---|
| **REA** (`inspect_byte_entropy`) sobre `Top_Gear_(USA).sfc` | SHA-256, entropia por bloco de 16 KiB, região de alta entropia | observado |
| Cabeçalho SNES (leitura direta) | mapeamento, tamanho, região, checksum | observado |
| Varredura de texto ASCII na ROM | menus, 32 pistas, créditos, mensagens | observado |
| Emulação (snes9x via stable-retro), 32 corridas completas + menus | vídeo, áudio, RAM quadro a quadro | observado |
| Piloto automático por visão (nosso) | dirigiu o carro do jogador; o **rival COMPUTER** é a IA do próprio jogo | observado |
| Inferências marcadas como *(inferido)* | conclusões a partir dos dados | inferido |

**Limites:** a REA não descompila 65816 (CPU do SNES) — o Ghidra não traz esse processador de fábrica. Por isso a lógica foi medida **por comportamento e RAM**, não por código. Dificuldade (Amateur/Professional/Championship), modo 2 jogadores, controles B–D e câmbio manual em corrida longa **não** foram medidos.

## 2. Identidade do arquivo

- Arquivo: `Top_Gear_(USA).sfc` — 524.288 bytes (512 KiB), sem cabeçalho de copiadora; o `.zip` anexado contém o mesmo arquivo.
- SHA-256 (REA): `ca9889f17f184b3d99a2eaaa82af73e366f03ed00313fdd369e5e023b208e788`
- Cabeçalho interno: título `TOP GEAR`, **LoROM** (modo `$20`), ROM 512 KiB, **sem SRAM** (sem save — progresso por senha), região EUA, licenciado `$7F` (Kemco), checksum válido (`$C15C`).
- Créditos na ROM: © 1991 Gremlin Graphics, © 1992 Kemco; programação Ritchie Brannan, Ashley Bennett, Simon Blake; gráficos "Greggz"; música Barry Leitch; Hiroyuki Masuno.
- Entropia (REA): média 6,39 bits/byte; bloco mais baixo 3,32 em `0x64000`; **faixa de alta entropia contínua `0x6C000–0x73FFF` (32 KiB, ≥7,2)** — provável dado comprimido (gráficos ou amostras de áudio) *(inferido)*.
- Textos em ASCII simples no banco `0x7A600–0x7B4FF`: menus, nomes das 32 pistas, mensagens de classificação e uma tabela de 21 palavras de 8 letras perto de `0x6C50B` — compatível com **senhas** (7 regiões × 3 níveis) *(inferido)*.

## 3. Fluxo de telas

1. Logo da Kemco → título com "PRESS START".
2. **OPTIONS**: `1 PLAYER`/`2 PLAYERS` (esq./dir. alterna), `SKILL LEVEL`, `COUNTRY`, `SPEED KPH`/`MPH`, `PLAY GAME`.
3. Em `1 PLAYER`: **ENTER NAME** (grade A–Z, ←, →, END) → **GEAR SELECT** (MANUAL/AUTO) → **CONTROL METHOD** (tipos A, B, C, D) → **CAR TYPE** (4 carros com ficha) → volta a OPTIONS.
4. `SKILL LEVEL`: AMATEUR, PROFESSIONAL, CHAMPIONSHIP.
5. `COUNTRY`: 8 regiões; só EUA é livre, as outras pedem **PASSWORD** (mesma grade de letras).
6. `PLAY GAME` → tela **LOCATION/TRACK/STATISTICS** (cidade, país, mapa da pista, distância por volta, recorde, nº de voltas) → **sobrevoo de câmera** pela pista → grid → contagem **3… GO!**
7. Corrida → **RESULTS** (10 primeiros com tempo e pontos) → **WORLD RANKING** (20 pilotos) → mensagem: "YOU QUALIFIED…" ou "SORRY, YOU FAILED TO QUALIFY FOR THE NEXT RACE" → fim de jogo leva a **PLAYER SETUP** (Player 1 / Player 2 / Exit).
8. Mensagens finais existentes na ROM: "CONGRATULATIONS ON COMPLETING TOP GEAR — BUT CAN YOU WIN ON PROFESSIONAL / CHAMPIONSHIP LEVEL".

Detalhe: o primeiro botão depois de uma transição costuma ser ignorado; `B` volta nos menus.

## 4. Controles (tipo A, medido)

| Ação | Botão SNES |
|---|---|
| Acelerar | X |
| Frear | Y |
| Nitro | A |
| Marcha acima / abaixo (manual) | R / L |
| Direção | ← → |

Os tipos B, C e D remapeiam os mesmos comandos (diagramas na tela; não medidos).

## 5. Carros (ficha do jogo + medição)

A ficha mostra 4 eixos: velocidade máxima, 0–100 km/h, aderência, consumo. Medido com câmbio AUTO e o mesmo piloto automático, saindo do grid de Las Vegas.

| Carro (cor) | Vel. máx. (ficha) | 0–100 (ficha) | Aderência | Consumo | 0–100 medido | Consumo medido acima de 150 km/h |
|---|---|---|---|---|---|---|
| Vermelho | 235 km/h | 6,1 s | baixa | alto | 2,98 s | 210 un/s |
| Branco | 210 km/h | 3,6 s | alta | baixo | 2,03 s | 144 un/s |
| Roxo | 220 km/h | 5,2 s | baixa | médio | 2,72 s | 187 un/s |
| Azul | 220 km/h | 4,5 s | média | médio | 2,17 s | 164 un/s |

- A **ordem** dos tempos de 0–100 e do consumo bate com a ficha; os valores absolutos da ficha são "de catálogo", não os do jogo.
- Tanque cheio = **43.007 unidades** em todos os carros. Acima de 150 km/h o vermelho esvazia em ~205 s e o branco em ~300 s.
- **Câmbio**: 5 marchas. Trocas automáticas em ≈ **40 / 77 / 96 / 130 km/h** (iguais nos 4 carros).
- A maior velocidade observada sem nitro ficou em ~215–220 km/h; o rival chegou a ~265 km/h com nitro.

### 5.1 Pneu em movimento (medido em 2026-11-14, emulador, carro vermelho, só comportamento)

A banda de rodagem do carro do jogador alterna entre 2 estados (faixa clara visível ou não) num ritmo proporcional à velocidade: ~9 trocas/s a 37 km/h, ~17/s a 63 km/h, ~29/s a 104 km/h, ~38/s a 137 km/h, ~43/s a 152 km/h, ~45/s a 162 km/h — cerca de **0,28 troca por segundo a cada km/h**. Parado, não troca. No TOP_RACER: 3 fases com linhas que descem (dá direção ao giro), mesmo ritmo, teto de 50/s.

**Proporção do pneu visto de trás** (emulador, 2026-11-14, só composição): o carro do jogador tem ~48 × 30 px e o pneu aparece só numa faixa de ~4 px sob a carroceria (~13% da altura). No TOP_RACER o pneu à mostra caiu de 25–28% para 19–21% (`car_model.gd`, `sill_y`; teste `test_car_art.gd`), mantendo a banda de rodagem animada visível.

## 6. Física e regras de corrida (medidas)

- **Velocidade interna**: valor de 16 bits ≈ **42 unidades por km/h** (correlação 0,9999 com o painel).
- **Nitro**: 3 por corrida (`N×3` no HUD). Do mesmo ponto (68 km/h), com nitro o carro chega a **215 km/h em ~2,3 s**; sem nitro, a 120 km/h. O rival também usa nitro.
- **Fora da pista** (areia, grama, neve): velocidade limitada a **~66 km/h**; o carro não "trava", só fica lento.
- **Curvas**: a pista se desloca lateralmente sob o carro; sem esterçar, o carro sai pela tangente (não há derrapagem aparente).
- **Colisão com carro**: perda forte de velocidade (ex.: 157 → 66 km/h) e **empurrão lateral** que se desfaz em ~40 quadros (~0,7 s). Placas, cactos e outros objetos de beira de pista também empurram.
- **Combustível**: só gasta acelerando (parado não gasta); o consumo cresce com a velocidade. Curva medida na telemetria (2026-11-14): acima de ~100 km/h o gasto é quase proporcional à velocidade (~1,2 un/s por km/h: ~205 un/s a 170, ~260 a 210); abaixo disso varia com a rotação de cada marcha (150–220 un/s). **Sem combustível** o carro desacelera de ~226 a 0 km/h em ~4 s e para de vez.
- **Pit stop**: entrada por uma faixa lateral (placa "PITS" com bandeira quadriculada, separada por pilhas de pneus). A câmera **corta para uma vista de cima**: asfalto com "STOP" pintado, setas ">>>", pneus, galão e ferramentas no chão e faixa zebrada amarelo-preta. O carro desliza até parar e reabastece a **~64 un/quadro (~3.840 un/s) → tanque cheio em ~11 s**; dá para sair antes com o tanque parcial. Telemetria (2026-11-14): com o acelerador segurado o carro freia sozinho (~185 → 0 em ~1,5 s), enche o tanque e sai sozinho, acelerando até ~151 km/h em ~2,5–3 s; dentro do pit não gasta combustível. Uma volta com pit custou **+10 a +16 s** ao rival.
- **Grid e corrida**: 20 carros, 3 voltas no início; as provas mais adiante têm 3 a 8 voltas. O jogador largou em **20º** na 1ª corrida e em 17º na 2ª (o grid parece depender da classificação).
- **Fim da corrida**: termina quando o jogador completa as voltas; se ele não completa, a corrida também acaba depois que o rival COMPUTER termina.
- **Pontos**: 20, 15, 12, 10, 8, 6, 4, 3, 2, 1 (do 1º ao 10º). WORLD RANKING com 20 pilotos (nomes da equipe de desenvolvimento).
- **Classificação**: 3º e 5º lugares avançaram; 8º e 20º foram eliminados ("FAILED TO QUALIFY"). O corte provável é o **5º lugar** *(inferido; 6º e 7º não testados)*.
- **Rival COMPUTER**: um segundo "jogador" controlado pela IA, sempre na metade de baixo da tela. Ele usa câmbio manual (GEAR), escolhe um carro diferente do seu, usa nitro, faz pit stop e pontua no ranking.

## 7. HUD e apresentação

- **Tela sempre dividida** (jogador em cima, rival embaixo), mesmo no modo 1 jogador. Resolução nativa 256×224.
- Em cada metade: mini-mapa (canto superior esquerdo, com pontos dos carros), barra curva de rotação (verde → vermelho), velocidade digital vermelha + `km/h`, cronômetro `00'00"00`, medidor vertical de combustível `F`/`E` (verde → vermelho), `N×3`, marcha (`AUTO:n` ou `GEAR:n`), posição (`20TH`).
- Avisos no meio da tela: posição ao ultrapassar ("11TH"), "2 LAPS LEFT", "GO!".
- Placas de curva com chevrons (`<<` / `>>`) antecipam o sentido da curva.

## 8. Visual (descrição, para inspiração — não copiar)

- **Pista pseudo-3D** desenhada linha a linha: faixas de asfalto em dois tons alternados (sensação de velocidade), zebras vermelho/branco nas bordas, faixas brancas centrais tracejadas, horizonte com **fundo em parallax** que desliza nas curvas.
- **Objetos de beira de pista** como sprites escalados: cactos, árvores, pinheiros, placas de curva, postes, prédios e outdoors.
- **Paletas por região**: deserto, verde, noite com prédios iluminados, céu vermelho, terra laranja, **neve** (Escandinávia).
- **Obstáculos na pista** em algumas cidades (Tóquio: blocos amarelo-pretos).
- **Carros** vistos de trás, em vários tamanhos conforme a distância; fumaça de pneus nas batidas.

- **Largada e pelotão** (emulador, 2026-11-14, só composição): grid denso em 2 colunas escalonadas, filas quase encostadas (~1,5 carro), o pelotão enche a pista até o horizonte; o jogador larga em 20º à esquerda e o rival em 19º ao lado, à direita. Os pilotos IA "falam" em balões ("OUTTA MY WAY!", "MOVE THE WRECK!") quando passam perto do jogador.
- **Roteiro da largada à chegada** (emulador, 2026-11-14, só comportamento): tela LOCATION ~10 s → escurece → sobrevoo de ~2 s (a câmera vem pela pista e para atrás do carro; os carros aparecem no fim) → grid parado ~5 s com 3, 2, 1 no meio de cada metade → GO!. Avisos de volta no meio da tela ("2 LAPS LEFT", "FINAL LAP"). Depois da chegada a câmera segue ~4 s e entra a tela RESULTS.
- **Ordem de desenho** (emulador, 2026-11-14): carros e objetos de beira se cobrem pela distância, numa camada só. Quadro 780: o carro mais perto cobre a placa de curva atrás dele; quadro 940: um cacto mais perto cobre a traseira de um carro; quadro 960: a placa mais perto cobre a lateral de um carro mais longe. No TOP_RACER: `RoadsideRenderer.cut_last` recorta o pelotão pelos objetos mais perto (vídeo `original_ordem_de_desenho.mp4`, local).

## 9. Áudio (descrição)

- Há **música durante toda a corrida**; o espectrograma mostra a melodia na faixa de 400–1.300 Hz.
- **Motor**: zumbido grave em ~100–220 Hz que sobe com a rotação e cai a cada troca de marcha.
- Efeitos identificados nos vídeos: largada (contagem), batida/colisão, nitro e pit stop. Os tempos exatos de cada efeito não foram isolados.
- **No TOP_RACER, tudo será original**: efeitos sintetizados (rfxgen + síntese de motor) e trilha própria.

## 10. As 32 pistas (dados lidos da tela LOCATION + medidos do rival)

"Volta típica do rival" é a média das 2 voltas mais limpas, sem largada e sem pit. "Recorde exibido" vem rotulado LAP RECORD no jogo, mas o valor corresponde ao **tempo da corrida inteira** *(inferido pela proporção recorde ÷ volta ≈ nº de voltas)*.

| # | Região | Pista (país) | Volta (km) | Recorde exibido | Voltas | Volta típica do rival (s) | Média do rival (km/h) | Pit do rival? | Tema visual |
|---|---|---|---|---|---|---|---|---|---|
| 0 | EUA | Las Vegas (EUA) | 1.20 | 1'03"45 | 3 | 23.0 | 188 | não observado | deserto, cactos e dunas |
| 1 | EUA | Los Angeles (EUA) | 2.40 | 1'51"50 | 3 | 50.9 | 170 | não observado | colinas verdes com letreiro, árvores |
| 2 | EUA | New York (EUA) | 2.46 | 1'54"45 | 3 | 53.1 | 167 | não observado | noite, arranha-céus iluminados |
| 3 | EUA | San Francisco (EUA) | 2.05 | 3'24"90 | 6 | 42.7 | 173 | sim | gramado, árvores, baía ao fundo |
| 4 | América do Sul | Rio (Brasil) | 2.46 | 4'19"40 | 6 | 51.9 | 171 | sim | morros verdes, cidade ao fundo |
| 5 | América do Sul | Machu Picchu (Peru) | 1.07 | 1'53"66 | 4 | 34.2 | 112 | não observado | montanhas verdes |
| 6 | América do Sul | Chichen Itza (México) | 1.99 | 3'18"71 | 6 | 41.0 | 175 | não observado | terra/areia laranja, pedras |
| 7 | América do Sul | Rain Forest (Brasil) | 2.63 | 2'20"55 | 3 | 56.5 | 168 | não observado | floresta, chão de terra |
| 8 | Japão | Tokyo (Japão) | 2.20 | 4'44"35 | 7 | 41.0 | 193 | sim | cidade diurna; barreiras amarelo-pretas na pista |
| 9 | Japão | Hiroshima (Japão) | 2.34 | 3'24"55 | 5 | 50.1 | 168 | sim | noite com céu vermelho |
| 10 | Japão | Yokohama (Japão) | 2.22 | 1'52"25 | 3 | 47.1 | 170 | não observado | porto, ponte estaiada, outdoors |
| 11 | Japão | Kyoto (Japão) | 2.57 | 4'33"95 | 6 | 54.4 | 170 | sim | árvores, construções baixas |
| 12 | Alemanha | Munich (Alemanha) | 2.20 | 4'44"30 | 7 | 49.8 | 159 | não observado | colinas, casario |
| 13 | Alemanha | Cologne (Alemanha) | 2.46 | 2'15"55 | 3 | 51.2 | 173 | não observado | rio e cidade ao fundo |
| 14 | Alemanha | Black Forest (Alemanha) | 2.40 | 4'09"36 | 6 | 46.9 | 184 | não observado | pinheiros |
| 15 | Alemanha | Frankfurt (Alemanha) | 1.99 | 4'43"96 | 8 | 42.3 | 169 | não observado | cidade, postes |
| 16 | Escandinávia | Stockholm (Suécia) | 2.22 | 1'50"30 | 3 | 44.8 | 178 | não observado | neve, água |
| 17 | Escandinávia | Copenhagen (Dinamarca) | 2.46 | 1'56"86 | 3 | 52.1 | 170 | não observado | neve, porto, árvores |
| 18 | Escandinávia | Helsinki (Finlândia) | 2.22 | 1'38"95 | 3 | 44.9 | 178 | não observado | neve, pinheiros |
| 19 | Escandinávia | Oslo (Noruega) | 2.34 | 1'56"56 | 3 | 49.5 | 170 | não observado | neve, montanhas |
| 20 | França | Paris (França) | 2.51 | 2'12"35 | 3 | 53.1 | 170 | não observado | árvores, campo |
| 21 | França | Nice (França) | 2.05 | 4'08"96 | 7 | 43.7 | 169 | não observado | colinas, casas |
| 22 | França | Bordeaux (França) | 2.22 | 4'17"70 | 6 | 46.0 | 174 | não observado | montanhas, arbustos |
| 23 | França | Monaco (Mônaco) | 2.69 | 2'09"65 | 3 | 55.1 | 176 | não observado | verde, curvas fechadas |
| 24 | Itália | Pisa (Itália) | 2.69 | 2'10"30 | 3 | 49.1 | 197 | não observado | cidade e colinas |
| 25 | Itália | Rome (Itália) | 2.46 | 3'50"75 | 6 | 37.7 | 235 | sim | cidade |
| 26 | Itália | Sicily (Itália) | 2.51 | 2'04"31 | 3 | 52.6 | 172 | não observado | campo verde, pedras |
| 27 | Itália | Florence (Itália) | 2.40 | 2'01"25 | 3 | 50.1 | 172 | não observado | noite, cidade |
| 28 | Reino Unido | London (Inglaterra) | 2.46 | 5'32"05 | 8 | 44.5 | 199 | não observado | cidade e campo |
| 29 | Reino Unido | Sheffield (Inglaterra) | 2.16 | 1'42"30 | 3 | 42.0 | 185 | não observado | prédios, colinas |
| 30 | Reino Unido | Loch Ness (Escócia) | 2.40 | 1'57"05 | 3 | 47.6 | 181 | não observado | colinas, lago |
| 31 | Reino Unido | Stonehenge (Inglaterra) | 2.34 | 2'04"05 | 4 | 40.3 | 209 | não observado | campo aberto |

## 11. Mapa de RAM usado (WRAM `$7E:xxxx`)

| Endereço | Conteúdo |
|---|---|
| `$1E5A` (16 bits) | velocidade do jogador (≈42 un = 1 km/h) |
| `$1E5C` (16 bits) | velocidade do rival |
| `$1E62` / `$1E64` (16 bits) | combustível do jogador / do rival (cheio = 43.007) |
| `$1E72` / `$1E74` | marcha do jogador / do rival (0 = 1ª) |
| `$1E7A` / `$1E7C` | posição do jogador / do rival (0 = 1º) |
| `$1E7E` (16 bits, com sinal) | empurrão lateral do jogador após batida (volta a 0) |
| `$011E` / `$0130` | voltas completadas do jogador / do rival |
| `$0CC6` / `$0D1A` | candidatos ao contador de nitro |
| `$1F06` | índice da corrida (0–31), usado para catalogar todas as pistas |

### Análise estática (Ghidra, 2026-11-14)

- A **REA** abre binário cru só de 6502/x86/ARM/m68k; o 65816 do SNES tem instruções de tamanho variável (flags M e X), então a REA não serve para o código da ROM.
- O **Ghidra 12.2 com a extensão `ghidra-snes-1.3.0`** (na pasta `tools/ghidra_12.2_PUBLIC/Ghidra/Extensions` do usuário) carrega a ROM como LoROM, linguagem `65816:LE:24:snes`. A análise automática não desmonta nada sozinha: é preciso semear o reset (`80:8000`, modo emulação, `ctx_MF=ctx_XF=ctx_EF=1`) e o NMI real. O vetor de NMI aponta para `$00:0000` (RAM), onde o jogo escreve `JML $0F:8000` (lido no emulador). Semeado assim: ~7.500 instruções, 47 funções; DMA de VRAM/CGRAM em `FUN_80c230`, `FUN_80b631`, `FUN_8fa21a`.
- A escrita na OAM (tabela de sprites) não aparece por busca direta (`STA $2104`, DMA com destino `$04`): o código de vídeo é alcançado por saltos indiretos (tabelas de ponteiros) que a análise automática não segue. Rastrear à mão fica para quando for preciso; o comportamento (ordem de desenho) foi verificado no emulador.
- Como repetir (nuvem): Ghidra 12.2 do GitHub da NSA + JDK 25 (`apt install openjdk-25-jdk-headless`) + a extensão copiada da pasta do usuário; `analyzeHeadless <proj> tg -import <rom> -preScript Seed2.java` (scripts de semeadura descritos no HANDOFF).
- Como repetir (local, WSL, 2026-11-17): scripts recriados e versionados em `tools/analise-original/ghidra/` (`SeedTopGear.java` + `ReportTopGear.java`; comando no README de lá). Mesmo resultado: 7.473 instruções, 47 funções. Escrita em `$420B` (DMA) em `FUN_80c230`, `FUN_80c5b2`, `FUN_80c722`, `FUN_80e20d`, `FUN_8fa21a` e no próprio NMI; `$420C` (HDMA) em `FUN_80b631`; `$2118` (VRAM) em 7 funções; nenhuma escrita direta em `$2104` (OAM) nem `$2122` (CGRAM), o que confirma o item acima. O Ghidra não cria referência para `STA !$xxxx` (o banco vem do DBR); o relatório lê o operando.

## 12. Arquivos de referência (locais, fora do git)

- `referencia/original/videos/t00.mp4` … `t31.mp4`: as 32 corridas com áudio, tela dividida e resolução nativa.
- `referencia/original/telemetria/tNN.csv`: velocidade, combustível, marcha, posição e voltas a cada 0,1 s.
- `referencia/original/imagens/`: menus, carros, grid, colisão, fora da pista, resultados, ranking, pit stop, as 32 pistas, mapas, fichas e espectrograma.
- `referencia/original/resumo_corridas.json`: resumo por pista.
