# Novas pistas — pedidos do usuário (backlog, ainda sem tickets)

Estado: **grill-me concluído** (`docs/grill-me/sessao-02-pistas-novas.md`); spec em `spec.md` e tickets em `issues/` (01–08, começando pela base de várias pistas e o Rio). As pistas novas são as fases **2 (Região EUA, 4 pistas)** e **3 (Conteúdo, mais 7 regiões / 28 pistas)** do `docs/PLANO_MESTRE.md` §6. A fatia vertical (`.scratch/fatia-vertical/`, tickets 01–14) só tem Las Vegas. Antes de implementar: `grill-me` → `to-spec` → `to-tickets` desta pasta (uma spec por região ou por pista).

Lista oficial das 32 pistas (cidade, país, distância e voltas iguais ao original, traçado nosso): `docs/referencia/analise-top-gear.md` §10 (ADR-0002, nota).

## Pedidos do usuário (2026-11-16)

1. **Sprites compartilhados + adendos por pista.** Cada pista pode reaproveitar sprites de outras (placas, postes, barreiras, carros), mas **cada uma tem adendos próprios** da sua localidade (vegetação, prédios, monumentos, fundo do parallax). Mesmo pipeline: painters GDScript, paleta única, `generate.sh --verify` (ADR-0006).
2. **Mesmas variações de clima/luz da pista atual**, adaptadas ao ambiente de cada pista:
   - dia; **tarde** (variação nova, ainda não existe em Las Vegas); noite com iluminação; pista escura com iluminação;
   - chuva com efeitos e **impacto das gotas** (respingos no chão/na pista); tempestade como a atual (raios, clarão);
   - neve e gelo (os mesmos aspectos da atual: pista branca, cravos, marcas).
   As regras de luz acordadas (faróis, lanternas, postes, nitro) valem em todas as pistas.
3. **Para cada pista, perguntar ao usuário quais climas ela terá**, conforme a localidade (ex.: neve faz sentido na Escandinávia, não no Rio). Registrar a resposta na spec da pista.
4. **Rio de Janeiro (Brasil)** — já está na lista do original (§10, nº 4: América do Sul, volta 2,46 km, 6 voltas). Fundo em parallax com o **Cristo Redentor** no alto do morro, no horizonte, e o **Pão de Açúcar**, do jeito que Las Vegas tem as serras e os prédios. Desenho nosso (monumentos públicos, sem copiar arte do original).

## Próximo passo

Quando a fatia vertical terminar (tickets 11–14), rodar `grill-me` sobre as pistas: ordem (EUA primeiro, depois Rio?), climas de cada uma, adendos de sprites, e se a "tarde" entra também em Las Vegas.
