# Spec — Pistas novas (começando pelo Rio de Janeiro)

Status: ready-for-agent
Decisões: `docs/grill-me/sessao-02-pistas-novas.md` (rodadas 1 e 2). Backlog e pedidos: `backlog.md`.

## Problema

O jogo só conhece Las Vegas: o traçado, o tema (`resources/themes/desert.tres`), o fundo, os objetos de beira e os climas estão ligados direto no código e nas cenas. O usuário quer as 32 pistas do original (cidade, distância e voltas iguais; traçado e arte nossos), cada uma com adendos de sprites da sua localidade, as mesmas variações de clima e luz adaptadas ao ambiente e os climas escolhidos por ele, começando pelo **Rio de Janeiro** com o Cristo Redentor e o Pão de Açúcar no fundo.

## Solução

1. **Base de várias pistas**: uma ficha por pista (`TrackDef`/Resource) que reúne o construtor do traçado, o tema (cores do chão e da pista), as camadas do fundo, os tipos de objeto (compartilhados + adendos) e a **lista de climas** dela. `race.gd` monta tudo a partir da ficha. Las Vegas vira a primeira ficha, **sem mudar nenhum pixel** (vídeo de revisão idêntico). Escolha: `--track=<id>` e **F3** (prévia) troca de pista, como o F2 troca o clima (menus na fase 2).
2. **Clima "tarde"** em todas as pistas (Las Vegas incluída): céu alaranjado/rosado, sol baixo, sombras mais longas, faróis e postes apagados (regras de luz acordadas).
3. **Chuva com impacto**: respingos em anel no asfalto e no chão e spray dos pneus, em chuva e tempestade de todas as pistas; sem gotas na "lente".
4. **Rio de Janeiro** (pista 4 do original: 2,46 km, 6 voltas; climas: dia, tarde, noite, escuro, chuva, tempestade):
   - traçado nosso: reta longa da orla com o mar à esquerda, chicane, curvas contornando um morro, túnel curto no meio da volta, reta dos boxes; tanque para ~4 voltas (pit obrigatório);
   - fundo em parallax: céu → Cristo Redentor no Corcovado (pequeno e nítido, iluminado à noite) → Pão de Açúcar com o bondinho → morros verdes → prédios da orla → mar; Pão de Açúcar à frente na reta da orla, Cristo no trecho dos morros;
   - chão: calçadão de ondas pretas e brancas + areia na orla; grama e encosta verde no resto;
   - objetos: reaproveita placas de curva, postes, passarela e estrutura de outdoor (arte nova); novos: coqueiros (alto e baixo), quiosque, guarda-sol, posto de salva-vidas, banca de jornal, mureta da orla, placa de rua azul;
   - noite/escuro: janelas acesas, Cristo iluminado, luzes nos morros, reflexo no mar;
   - pit: a mesma cena, chão no clima do Rio, guarda-sol e coqueiro no box; túnel com a luz de túnel.

## Regras que continuam valendo

- Paleta única em 5 bits por canal, crescendo só no fim da lista (ADR-0006); o salto de cores é o épico `.scratch/polimento-final/`.
- Arte por painters GDScript determinísticos, alta fidelidade com `pixel-art-studio` + `pixel-art-reviewer` + `quality_check`; `generate.sh --verify`.
- Lógica só no simulador puro (ADR-0004); tela dividida (ADR-0005); conteúdo nosso (ADR-0002: o original só como referência de composição).
- Regras de luz acordadas (HANDOFF) em todas as pistas.

## Fora do escopo

Menus de escolha (fase 2), música por região (ticket 13 da fatia), Los Angeles/Nova York/São Francisco (próxima spec, mesma base), polimento acima de 16 bits.

## Critérios gerais

TDD em cada ticket; testes GUT verdes; `smell_check` 0; vídeo antes/depois para aprovação; code-review; ticket `done`; commit + push + HANDOFF (com o prompt de retomada impresso na resposta) + pasta local pelo bundle.

## Tickets

| # | Ticket | Bloqueado por |
|---|---|---|
| 01 | Base de várias pistas (`TrackDef`, `--track`, F3), Las Vegas sem mudar nada | — |
| 02 | Clima "tarde" em todas as pistas | 01 |
| 03 | Chuva com respingos e spray | 01 |
| 04 | Rio: traçado e dados | 01 |
| 05 | Rio: fundo em parallax | 04 |
| 06 | Rio: chão e objetos da beira | 04 |
| 07 | Rio: noite e iluminação | 05, 06 |
| 08 | Rio: pit e túnel | 06 |
| 09 | Revisão completa das duas pistas (pedido do usuário) | 06, 07, 08 |
| 10 | Menu da pista: mês do refletor do Cristo (automático/manual) | menus da fase 2 |
