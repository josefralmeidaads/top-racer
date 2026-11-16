# TOP_RACER — Plano mestre e briefing

Atualizado em 2026-11-13. Versão online (com diagramas): https://claude.ai/artifact/ViisXs9VoFM4gzAAXLh6fB

## 1. Visão

TOP_RACER é uma corrida arcade 2D pseudo-3D em pixel art, feita em **Godot 4.7.2**. São 8 regiões e 32 pistas, com 20 carros por corrida, combustível, pit stop, nitro e um rival principal. As regras e a sensação vêm do Top Gear (SNES), medidas por emulação e pela REA, mas **todo o conteúdo é nosso** (ADR-0002). O projeto é privado, educacional e sem venda.

Pilares:
1. **Velocidade legível**: 256×224 com escala inteira e uma pista que exige esterçar nas curvas.
2. **Gestão de corrida**: combustível que acaba, pit stop que custa ~11 s e 3 nitros por prova, com recarga no pit limitada às garrafas da corrida (decisão do usuário, 2026-11-14).
3. **Rival pessoal**: tela sempre dividida, com o rival na metade de baixo.
4. **Campeonato curto e tenso**: pontos 20 → 1, corte no 5º lugar e regiões de 4 pistas.

## 2. Números-chave do original (alvos de tuning — ADR-0003)

| Sistema | Medido | Alvo |
|---|---|---|
| Câmbio | 5 marchas; AUTO troca em 40/77/96/130 km/h | ±5 km/h |
| 0–100 km/h (4 carros) | 2,0 / 2,2 / 2,7 / 3,0 s | ±15% |
| Combustível | tanque 43.007 un; 144–210 un/s acima de 150 km/h; parado não gasta | igual |
| Pane seca | 226 → 0 km/h em ~4 s | 4 ±0,5 s |
| Pit stop | faixa "PITS" + cena vista de cima; cheio em ~11 s | 11 ±1 s |
| Nitro | 3 por corrida; 68 → 215 km/h em ~2,3 s; nosso: recarga no pit, 2 garrafas por corrida | ≥200 em ≤2,5 s |
| Fora da pista | teto ~66 km/h | 66 ±5 |
| Colisão | 157 → 66 km/h + empurrão lateral de ~0,7 s | igual |
| Corrida | 20 carros, 3 a 8 voltas, voltas de 1,07 a 2,69 km | igual |
| Campeonato | 20-15-12-10-8-6-4-3-2-1; corte provável no 5º | ≤5º, ajustável |

Os detalhes, as 32 pistas e o mapa de RAM estão em `docs/referencia/analise-top-gear.md`.

## 3. Decisões (grill-me fechado em 2026-11-13)

| # | Decisão | ADR |
|---|---|---|
| Q4 | Pista pseudo-3D por segmentos | 0001 |
| Q2 | Conteúdo 100% próprio; o original só fornece números | 0002 |
| Q19 | Mesmas 32 cidades/países, distâncias e voltas do original; traçados recriados por nós | 0002 (nota) |
| Q21 | Tuning calibrado pela telemetria de referência | 0003 |
| Q20 | Simulador de corrida puro, testável com GUT headless | 0004 |
| **Q5** | **Tela sempre dividida, como o original** | 0005 |
| **Q16** | **Arte gerada por script GDScript** (modelo `scanline-racer/tools/art`), com retoque no Pixelorama | 0006 |
| **Q15** | **Música no Furnace** → OGG em loop; placeholders por script até lá | 0007 |
| Demais | 4 carros próprios, AUTO/MANUAL, 19 IA + rival, save automático, 3 dificuldades nossas, neve e noite como adendos | sessão grill-me |

## 4. Skills e o papel de cada uma

| Skill | Uso |
|---|---|
| grill-me / grilling | decidir antes de cada fase |
| to-spec / to-tickets | spec e tickets em `.scratch/<feature>/` |
| implement | executa um ticket chamando `tdd` e, no fim, `code-review` |
| tdd + godot-testing | GUT headless, teste primeiro |
| code-review | revisa o diff contra os padrões e a spec (exige git) |
| codebase-design | vocabulário de módulos e seams |
| handoff | passar o trabalho a outra sessão ou conta |
| godot | árvore de cenas antes do código; seção "Godot structure" nos tickets |
| pseudo3d-road (do projeto) | guia do render da pista |
| godot-genre-racing | voltas, IA/rubber-band, HUD; **ignorar VehicleBody3D** |
| rfxgen | efeitos sonoros retrô próprios |
| layer-pixel-art | só as regras de pixel art (sem o serviço pago) |
| reverse-engineer-anything (REA) | análise feita; volta na fase 5 para auditar o nosso build |
| find-skills | buscar skills quando surgir lacuna |

## 5. Arquitetura

Entrada (InputMap) → **simulador de corrida puro** a 60 Hz (20 carros, combustível, nitro, pit, colisão, IA, pontos) ← configurado por Resources (`TuningData`, `CarData`, `TrackData`/`SegmentData`). As cenas só leem o estado e os eventos do simulador: pista pseudo-3D em 2 `SubViewport`s 256×112, sprites, HUD por metade, cena de pit, menus e áudio. Os testes GUT rodam headless contra o simulador e a projeção.

## 6. Roadmap

| Fase | Entrega | Portão para a próxima |
|---|---|---|
| 0 Preparação ✅ | análise, skills, Godot, Ghidra, plano | recorte dos tickets aprovado ✅ |
| **1 Fatia vertical (agora)** | Las Vegas jogável: 1 carro, rival + 19 IA, combustível, nitro, pit, HUD, resultados | corrida completa, testes verdes, alvos de tuning batidos |
| 2 Região EUA | 4 pistas, 4 carros, menus, pontos, ranking, save | região jogável de ponta a ponta |
| 2b Mundo vivo | hora do dia e luz, faróis, clima (chuva, neve, gelo, tempestade), partículas do carro, túneis, tema montanha japonesa, carros inspirados em arquétipos reais (`.scratch/mundo-vivo/`) | grill-me de cada item; efeitos do carro entram com os tickets 04–06 |
| 3 Conteúdo | mais 7 regiões (28 pistas), temas, música por região; cada pista com adendos de sprites da localidade e os climas escolhidos pelo usuário (pedidos em `.scratch/pistas/backlog.md`, inclusive o Rio com Cristo Redentor e Pão de Açúcar no parallax) | 32 pistas |
| 4 Modos e adendos | 2 jogadores humanos, dificuldades, neve, noite | todos os modos jogáveis |
| 5 Qualidade e build | balanceamento por telemetria, desempenho, export Windows, auditoria REA | — |

## 7. Fatia vertical — 14 tickets (`.scratch/fatia-vertical/`)

| # | Ticket | Bloqueado por |
|---|---|---|
| 01 | Simulador de corrida + TuningData + GUT | — |
| 02 | Dados de pista + Las Vegas | — |
| 03 | Render pseudo-3D em tela dividida | 02 |
| 04 | Carro dirigível, centrífuga, fora da pista | 01, 03 |
| 05 | Combustível e pane seca | 04 |
| 06 | Nitro | 04 |
| 07 | Pit lane + cena de pit | 05 |
| 08 | 19 pilotos IA + rival | 04 |
| 09 | Voltas, posições, fim; tela de local e sobrevoo | 08 |
| 10 | HUD por metade de tela | 05, 06, 09 |
| 11 | Resultados, pontos, classificação | 09 |
| 12 | Áudio próprio v1 (motor + rfxgen) | 04 |
| 13 | Música por região (placeholder + Furnace) | 12 |
| 14 | Arte gerada por script | 03 |

Todos estão `ready-for-agent`. Comece pelos tickets 01 e 02, que podem rodar em paralelo.

## 8. Riscos e limites

- O maior risco é a **sensação de direção**: centrífuga, colisão e IA. Por isso os tickets 03–04 vêm cedo e com alvos numéricos.
- A análise não leu o código do original (o SNES usa o processador 65816, que a REA e o Ghidra padrão não descompilam). Não foram medidos: o efeito das dificuldades, o modo 2 jogadores, os controles B–D, a aderência na neve e os sons por evento.
- O corte no 5º lugar e "LAP RECORD = tempo da corrida" são **inferidos**.
