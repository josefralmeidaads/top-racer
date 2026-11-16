# Polimento final (épico, depois do conteúdo) — backlog, sem tickets ainda

Pedido do usuário (2026-11-16): depois de feito quase todo o jogo (todas as pistas, carros, pit stops, túneis e afins), um **polimento final de tudo** com pixel art em nível "absurdo" de realismo, detalhe e cores, **sem fugir da nostalgia** do pixel art, podendo **sair dos 16 bits** (5 bits por canal, ADR-0006) para cores atuais. Pode ser feito item a item, se for o recomendado na hora.

Quando começar: `grill-me` próprio → `to-spec` → `to-tickets`; `find-skills` para procurar skills melhores de pixel art de alta fidelidade; `tdd`, `code-review`, `pixel-art-reviewer`, vídeos antes/depois para aprovação; commit + push + HANDOFF + bundle a cada passo aprovado.

Perguntas para o grill-me de lá (anotadas agora, decididas depois):
- Profundidade de cor: manter paleta indexada maior (ex.: 256 cores, 8 bits por canal) ou cor livre? Como fica a troca de paleta dos climas (shader por tabela) e os testes de "cores únicas"?
- Resolução interna: continua 256×224 (2 × 256×112) ou sobe (o usuário já aceitou 1024×896 na branch experimental)?
- Ordem: carros → pistas → pit → HUD → efeitos, ou por pista inteira?
- Ferramentas novas (skills/libs) e o pipeline: continuam os painters GDScript determinísticos (ADR-0006)?

Enquanto isso, cada peça nova sai no melhor nível possível dentro das regras atuais (ver `docs/grill-me/sessao-02-pistas-novas.md`, Q9).
