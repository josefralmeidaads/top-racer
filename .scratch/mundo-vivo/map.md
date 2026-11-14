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

- **2026-11-13 — prévia visual de clima pronta** (pedido do usuário): troca de paleta da tela inteira, como nos cartuchos (`shaders/palette_swap.gdshader`, `WeatherPreset` gerado por `tools/art/make_weathers.gd`), com 6 climas em Las Vegas: árido (palha, poeira, calor), noite com faróis e postes de luz, pista escura, chuva (pingos, respingos, asfalto e areia molhados), tempestade (raios com clarão em dois pulsos e trovão sintetizado) e gelo (neve caindo, asfalto congelado). F2 troca; `-- --weather=chuva` começa num clima.
- **2026-11-13 — climas v2** (retorno do usuário): palha e tufo de neve nascem calculados para cruzar o asfalto à frente da câmera; janelas da cidade acendem à noite (cores próprias na paleta); luz dos postes só de postes visíveis, saindo da luminária em facho até um círculo no chão, com tons próprios (`lamp_map`); chuva com rajadas, impacto em coroa (4 quadros, perto e longe) e reflexos cintilando no asfalto molhado; raios a cada 2–5 s; neve com impacto e neve soprada rente ao chão. Troca de paleta por tabela de consulta (2 leituras de textura por pixel) e material por metade de tela. **Só visual**: aderência, visibilidade e física por clima ficam para os tickets do carro (01 e 03 deste mapa continuam abertos para isso).

- **2026-11-14 — luzes do carro** (retorno do usuário): farol nasce no carro e vira com ele; lanternas com halo aceso à noite/chuva/escuro e mais forte na freada (aprovado); nitro ilumina o asfalto. Pendente: reflexo por chama, farol em escuro/tempestade/túnel (`issues/08`). Túnel liga farol e lanterna sozinho (`issues/05`).

## Fog

- Hora do dia: 4 horas fixas por pista ou ciclo durante a corrida?
- Clima: sorteado, por pista ou escolhido no menu? Afeta a física (aderência na chuva/neve/gelo)?
- Túnel: escuro com luzes no teto, entra e sai do céu; faróis obrigatórios?
- Carros "inspirados em modelos reais": arquétipos da época (cupê esportivo japonês, superesportivo em cunha, muscle car), sem marcas, logos ou cópia de desenho registrado.
