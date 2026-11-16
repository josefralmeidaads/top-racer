# Sessão grill-me 02 — pistas novas (2026-11-16)

Pedido do usuário: novas pistas com adendos de sprites por localidade, as mesmas variações de clima/luz da pista atual adaptadas a cada ambiente, perguntando os climas de cada pista; Rio de Janeiro com Cristo Redentor e Pão de Açúcar no parallax. Backlog: `.scratch/pistas/backlog.md`.

## Rodada 1 (respondida)

| # | Decisão | Resposta |
|---|---|---|
| Q1 | Ordem | **Rio primeiro** (pista 4 do original: 2,46 km, 6 voltas), depois Los Angeles, Nova York e São Francisco |
| Q2 | Base comum | Ticket 1 = **base de várias pistas** (tema, fundo, objetos compartilhados + adendos, lista de climas por pista), com Las Vegas convertida sem mudar nada; depois o Rio |
| Q3 | Clima "tarde" | Novo (céu alaranjado/rosado, sol baixo, sombras longas, luzes apagadas); **em todas as pistas, inclusive Las Vegas** |
| Q4 | Chuva com impacto | **Respingos** em anel no asfalto e no chão + **spray** dos pneus, em chuva e tempestade de todas as pistas; sem gotas na "lente" |
| Q5 | Climas do Rio | **dia, tarde, noite iluminada, escuro iluminado, chuva, tempestade** (sem neve/gelo) |
| Q6 | Cenário do Rio | Parallax: céu → **Cristo Redentor** no Corcovado (pequeno e nítido, iluminado à noite) → **Pão de Açúcar** com bondinho → morros verdes → prédios da orla → mar. Beira: coqueiros, calçadão de ondas pretas e brancas, quiosques, postes, placas/outdoors próprios, mureta, trechos de areia e mar |
| Q7 | Túnel no Rio | **Sim**, um túnel curto no meio da volta |
| Q8 | Escolher a pista | `--track=rio` na linha de comando e **F3** (prévia) troca de pista, como o F2 troca o clima (menus na fase 2) |
| Q9 | Paleta | **Mudou de rumo** (ver abaixo) |

## Q9 — paleta e o "polimento absurdo" (decisão do usuário + recomendação aceita como padrão)

O usuário quer, **depois de feito quase todo o jogo** (todas as pistas, carros, pit stops, túneis), um polimento final de tudo com qualidade de pixel art "absurda" (realismo, detalhe e cores), podendo **sair do limite de 16 bits** para cores atuais, sem perder a nostalgia; com novas skills (find-skills), TDD, revisão e vídeos.

Decisão (recomendada e registrada):
- **Durante o conteúdo** (pistas, carros, pits, túneis): a paleta continua **única**, em 5 bits por canal (ADR-0006), e **cresce só acrescentando cores no fim** quando um lugar novo pedir (mar, morros verdes, granito, pôr do sol), como foi com o HUD. Cada peça nova já sai no melhor nível possível dentro dessas regras (pixel-art-studio + revisor + quality_check).
- **No fim**: épico separado **"polimento final"** (`.scratch/polimento-final/backlog.md`), com o seu próprio `grill-me` → `to-spec` → `to-tickets`. Lá se decide sair dos 16 bits (mais cores, talvez mais resolução/detalhe), num passe global de uma vez só.
- Por quê: a troca de paleta dos climas, as fontes, o HUD e os testes dependem da paleta única de índices. Mudar a profundidade de cor no meio do conteúdo obrigaria a refazer cada pista duas vezes; no fim, é um passe só sobre tudo pronto.

## Rodada 2 (respondida: "sim a todas")

| # | Decisão | Resposta |
|---|---|---|
| Q10 | Traçado do Rio | Nosso, **2,46 km**/volta: reta longa da orla com o mar ao lado, chicane, curvas contornando um morro, túnel no meio da volta, reta dos boxes |
| Q11 | Monumentos no fundo | Na reta da orla o mar fica à esquerda e o **Pão de Açúcar** à frente; no trecho dos morros, o **Cristo** no alto (o fundo gira com as curvas) |
| Q12 | Chão da beira | Orla: **calçadão de ondas pretas e brancas** + areia; outros trechos: grama e encosta verde |
| Q13 | Objetos | Reaproveitados: placas de curva, postes de luz, passarela, estrutura dos outdoors (arte nova). Só de Las Vegas: cactos, barris, rochas, palha. Novos do Rio: coqueiros (alto e baixo), quiosque, guarda-sol, posto de salva-vidas, banca de jornal, mureta da orla, placa de rua azul |
| Q14 | Noite no Rio | Janelas acesas, Cristo iluminado, luzes nos morros, reflexo no mar; "escuro" = "noite" |
| Q15 | Combustível | 6 voltas; tanque para ~4 voltas (pit obrigatório) |
| Q16 | Pit do Rio | Mesma cena de pit, chão no clima do Rio + guarda-sol e coqueiro no box |
| Q17 | Ordem | 1 base de várias pistas (`--track`, F3) → 2 tarde → 3 chuva com respingos → 4 Rio traçado → 5 Rio fundo → 6 Rio objetos → 7 Rio noite → 8 Rio pit e túnel |
| Q18 | Fatia vertical 11–14 | Depois das pistas |

Pedido junto (2026-11-16): **todo HANDOFF** sai no padrão, com o **prompt de retomada impresso na resposta** (bloco de copiar e colar) e com commit + push.

Sessão encerrada: spec em `.scratch/pistas/spec.md`, tickets em `.scratch/pistas/issues/`.
