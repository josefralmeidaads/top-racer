# ADR-0003: Tuning calibrado pela telemetria de referência

**Status:** aceita (provisória até a confirmação da Q21)

## Decisão
Os números medidos no original viram **alvos com tolerância** em testes de tuning:
- 0–100 km/h por carro: 2,0 / 2,2 / 2,7 / 3,0 s (±15%).
- Trocas automáticas em 40 / 77 / 96 / 130 km/h (±5 km/h).
- Teto fora da pista de 66 km/h (±5).
- Nitro: de 68 a ≥200 km/h em ≤2,5 s.
- Reabastecimento: tanque cheio em 11 s (±1).
- Sem combustível: velocidade de cruzeiro → 0 em ~4 s.

Os alvos ficam em constantes de tuning (`Resource`) e não espalhados pelo código. Quando o design pedir outro valor, muda-se o alvo e o teste junto, conscientemente.
