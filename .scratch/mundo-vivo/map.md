Status: needs-triage
Label: map

# Mundo vivo — luz, clima, efeitos, túneis, montanha japonesa e carros

Pedidos do usuário em 2026-11-13, depois de ver o deserto da fatia vertical. Ficam **fora da fatia vertical** (que segue até o ticket 14) e viram uma fase própria entre as fases 2 e 3 do plano mestre. Antes de codar, cada item passa por grill-me → spec → tickets.

Princípio (ADR-0002/0006): fiel ao clima nostálgico do original, com mais recursos, mas desenhos, cores, nomes e sons são nossos. Referência só de composição e de comportamento.

## Notes

- **Já feito no deserto (2026-11-13):** arte rústica em blocos 2×2, grão na areia e no asfalto desenhado linha a linha, sprites em tamanhos fixos, zebras longas, palha seca rolando, poeira com vento e tremor de calor no horizonte.
- O render linha a linha (`RoadRenderer`) é a base natural para luz: cada linha sabe a distância, então dá para escurecer/colorir por distância, faróis e trechos de túnel.
- A paleta é única (44 cores, 5 bits por canal). Hora do dia e clima provavelmente pedem **paletas por hora** (troca de cores, como no hardware de 16 bits), não filtros que misturam cores.

## Decisions so far

- **2026-11-13 — prévia visual de clima pronta** (pedido do usuário): troca de paleta da tela inteira, como nos cartuchos (`shaders/palette_swap.gdshader`, `WeatherPreset` gerado por `tools/art/make_weathers.gd`), com 6 climas em Las Vegas: árido (palha, poeira, calor), noite com faróis e postes de luz, pista escura, chuva (pingos, respingos, asfalto e areia molhados), tempestade (raios com clarão em dois pulsos e trovão sintetizado) e gelo (neve caindo, asfalto congelado). F2 troca; `-- --weather=chuva` começa num clima. **Só visual**: aderência, visibilidade e física por clima ficam para os tickets do carro (01 e 03 deste mapa continuam abertos para isso).

## Fog

- Hora do dia: 4 horas fixas por pista ou ciclo durante a corrida?
- Clima: sorteado, por pista ou escolhido no menu? Afeta a física (aderência na chuva/neve/gelo)?
- Túnel: escuro com luzes no teto, entra e sai do céu; faróis obrigatórios?
- Carros "inspirados em modelos reais": arquétipos da época (cupê esportivo japonês, superesportivo em cunha, muscle car), sem marcas, logos ou cópia de desenho registrado.
