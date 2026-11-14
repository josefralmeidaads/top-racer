Status: done
Type: feature
Blocked by: 04
Spec: ../spec.md

# 06 — Nitro

## O que construir
3 nitros por corrida; ação `nitro`; boost temporário acima da velocidade máxima da marcha. Partícula/efeito placeholder.

## Critérios de aceite
- Teste: de 68 km/h chega a ≥200 em ≤2,5 s.
- Teste: o 4º acionamento não faz nada.

## Comments

### 2026-11-14 — implementado (Claude), falta code-review
- `RaceSimulator`: 3 nitros (`TuningData.nitro_count`), aciona na borda do botão, 2,4 s a 64 km/h/s (× `CarSpec.nitro_scale`) com teto de 265 km/h; pneu canta na saída. Testes: 68→200 em ≤2,5 s (os 4 carros), 4º acionamento não faz nada, segurar gasta um só.
- Cena: chama em pixel art nos escapes, fagulhas, lanternas acesas e, com as luzes do ambiente, reflexo no asfalto. Ajuste pendente do usuário (reflexo embaixo de cada chama): `mundo-vivo/issues/08`.

### 2026-11-14 — done (Claude)
- Code-review feito. Reflexo do nitro agora sai embaixo de **cada** chama (`NitroGlowLeft`/`NitroGlowRight`, x = x do escape), como no carro de um escape; testado nos 4 carros, reto e virando (`mundo-vivo/issues/08`).

### 2026-11-14 — lanternas fora do nitro (pedido do usuário)
- O nitro **não acende as lanternas** (nem a lente vermelho forte do quadro de freio, nem o halo). Só a freada acende a luz de freio e o halo forte. Teste `test_so_a_freada_acende_a_luz_de_freio_nunca_o_nitro`.

### 2026-11-14 — recarga no pit (decisão do usuário, muda a Q10 do grill-me)
- O nitro **recarrega no pit**, com limite: `TuningData.nitro_refills` (2) garrafas por corrida, uma por parada, só se faltar nitro e se o carro ficar parado até a troca terminar (`pit_nitro_swap_s`, 2,1 s). `CarState.nitro_refills_left`, `pit_nitro_swapped`. Testes no simulador.
