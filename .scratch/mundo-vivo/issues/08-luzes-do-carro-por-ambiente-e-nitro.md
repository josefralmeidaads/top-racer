Status: done
Type: task
Blocked by: —
Pedido do usuário: 2026-11-14 (prints do vídeo `previa_carros_farol_nitro.mp4`)

# 08 — Luzes do carro por ambiente, reflexo do nitro por escape e túnel

Fazer **test-first (TDD)**, simular e testar em **todos os carros** (vermelho, branco,
roxo, azul), **todos os climas**, **com 1 e 2 (ou mais) escapes** e **dentro do túnel**.

## O que está certo e não muda
- Halo das lanternas (aceso à noite/chuva/escuro, maior na freada; de dia só na freada).
- Reflexo do nitro do carro de **1 escape** (azul): a luz fica embaixo do fogo. É o modelo.

## Ajustes
1. **Reflexo do nitro embaixo de cada fogo.** Hoje, com 2 escapes, sai **um** reflexo no
   meio dos dois fogos (print 2). Deve ser **um reflexo embaixo de cada chama**, igual ao
   carro de 1 escape. Vale para o vermelho (pares), branco (um em cada ponta) e roxo (4
   no meio: um reflexo por chama mostrada).
2. **Faróis acesos em pista escura, noite e tempestade.** Hoje só `noite` liga
   (`WeatherPreset.headlights`); o print 1 (azul, pista escura) não tem farol. Acordado:
   farol aceso em **escuro, noite, tempestade** e **túnel**.
3. **Lanternas acesas com os mesmos efeitos** em escuro, noite, tempestade (e chuva, como
   já está) e **túnel**.
4. **Túnel** (ticket 05 deste mapa): quando a pista tiver túnel, o carro **liga farol e
   lanterna** sozinho lá dentro e o **nitro ilumina o asfalto** dentro do túnel (ambiente
   sem luz), com as mesmas regras do escuro.

## Critérios de aceite (testes)
- `PlayerCarView`: com nitro e luzes do ambiente, há **um reflexo por chama visível**, cada
  um embaixo do seu escape (x do reflexo = x do escape), para os 4 carros.
- `WeatherPreset`: `headlights` verdadeiro em `noite`, `escuro`, `tempestade`; falso em
  `arido`, `chuva`, `gelo` (chuva: o usuário confirmou farol apagado, 2026-11-14).
- `car_lights` (lanternas) verdadeiro em `noite`, `escuro`, `chuva`, `tempestade`.
- Túnel: segmento com `SegmentData.Surface.TUNNEL` (ou flag) → `race.gd` liga faróis e
  lanternas e o reflexo do nitro aparece, em qualquer clima.
- Clipes conferidos de perto: 4 carros × (escuro, noite, tempestade, chuva, dia) + túnel,
  freando e com nitro.

## Comments

### 2026-11-14 — done (Claude), TDD
- **Reflexo por chama:** `PlayerCarView` tem `NitroGlowLeft`/`NitroGlowRight`, cada um no x do seu escape e na linha do chão (`nitro_glow_y`); carro de um escape mostra um só. Testado nos 4 carros, reto e virando.
- **Farol:** `headlights` em `noite`, `escuro` e `tempestade` (com `lit_map` próprio: na tempestade o chão molhado clareia um tom, `STORM_LIT`); apagado em `arido`, `chuva` e `gelo`.
- **Lanternas:** sem mudança nos climas (escuro, noite, chuva, tempestade) e acesas no túnel.
- **Túnel:** `SegmentData.tunnel` (flag) + `TrackData.mark_tunnel`/`is_tunnel_at` + `TrackBuilder.mark_tunnel`. `race.gd` troca a luz da metade cuja câmera está num túnel para `resources/weather/tunel.tres` (escuro, farol, lanternas, nitro iluminando o asfalto; sem chuva/neve lá dentro), em qualquer clima; o asfalto do simulador continua o do clima. Prévia: `-- --tunnel=110:150`. O desenho do túnel (teto, paredes, boca, luzes do teto) continua no ticket 05.
- Clipes conferidos: 4 carros × (dia, noite, escuro, chuva, tempestade) + túnel (dia e chuva), freando e com nitro.
- Observação: no vermelho (2 pares) e no roxo (4 no meio) a chama sai do escape mais à esquerda e do mais à direita; um reflexo por chama mostrada.

### 2026-11-14 — ajustes pedidos depois da prévia (TDD)
- `escuro` e `noite` continuam iguais (decisão do usuário: tudo ligado nas duas).
- O **nitro não acende mais o halo** das lanternas: só a freada (de dia) e as luzes do ambiente (escuro, noite, chuva, tempestade, túnel), mais forte na freada. O quadro da luz de freio do carro continua aceso no nitro (ticket 06).
- **4 escapes** (vermelho, roxo; `CarSheet.paired_exhausts`): uma chama maior no meio de cada par (`nitro_flame_wide`, 16×14: o fogo se mistura) e reflexo um pouco maior (`nitro_glow_wide`, 32×9), 2 reflexos. Branco (2) e azul (1) como estavam.

### 2026-11-14 — postes acesos com o farol (pedido do usuário, TDD)
- Poste sempre aceso (lâmpada e círculo de luz no chão) onde farol e lanternas acendem: noite, pista escura, **tempestade** (antes apagado: agora `LAMP_ON` e `lamp_map` = chão molhado clareado) e **túnel** (antes eu tinha apagado as lâmpadas). Teste `test_postes_acesos_onde_o_farol_acende`.
- **Poste apagando com o carro andando** (era a causa principal do "poste perdeu a luz"): o poste só acendia se aparecesse 100% inteiro; a pista da frente cobria o pé dele por 1 px de arredondamento e a luz piscava/sumia. Agora tolera `lamp_hidden_px` (3 px) e, se houver mais postes que vagas (`MAX_POOLS`), sai o mais longe. Testes em `tests/integration/test_lamp_pools.gd`.
- Na tempestade o círculo de luz do poste deixa a areia com a cor seca e o asfalto mais claro (`STORM_LAMP`), para aparecer na chuva.
- O nitro não acende as lanternas em nenhum momento (lente e halo); freada = luz de freio + halo forte, com ou sem as luzes do ambiente.
