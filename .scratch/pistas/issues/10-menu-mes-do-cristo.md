Status: ready-for-agent
Type: feature
Blocked by: menus da fase 2 (seleção de pista)
Spec: ../spec.md

# 10 — Menu da pista: mês do refletor do Cristo (automático ou escolhido)

## O que construir
Pedido do usuário (2026-11-16): na seleção da pista do Rio de Janeiro, uma opção para o mês do refletor do Cristo: **automático** (mês do computador, `MonthLights.today_month`) ou **manual** (escolher o mês, 1–12; a cor sai de `MonthLights.color_name`). A escolha passa para a corrida como `RoadView.set_month(m)` (0 = automático), igual ao `--month=N` de hoje. O F4 continua como prévia (troca de mês na corrida).

## Critérios de aceite
- Testes: opção automático usa o mês do computador; manual usa o escolhido; a escolha chega às duas metades.
- Vídeo do menu e da corrida com a cor escolhida.
