Status: ready-for-agent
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
  `arido`, `chuva`, `gelo` (chuva: decidir com o usuário se acende — hoje não).
- `car_lights` (lanternas) verdadeiro em `noite`, `escuro`, `chuva`, `tempestade`.
- Túnel: segmento com `SegmentData.Surface.TUNNEL` (ou flag) → `race.gd` liga faróis e
  lanternas e o reflexo do nitro aparece, em qualquer clima.
- Clipes conferidos de perto: 4 carros × (escuro, noite, tempestade, chuva, dia) + túnel,
  freando e com nitro.

## Comments
