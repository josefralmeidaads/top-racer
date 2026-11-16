Status: ready-for-agent
Type: feature
Blocked by: 05, 06
Spec: ../spec.md

# 07 — Rio: noite e iluminação

## O que construir
Noite/escuro do Rio: janelas acesas nos prédios, Cristo iluminado, luzes nos morros, reflexo das luzes no mar; postes acesos e faróis como em Las Vegas.

### Pedidos do usuário (2026-11-16, depois do 05)
- Postes **acesos** (lâmpada + luz no chão, como em Las Vegas) em noite, escuro e tempestade (e túnel); prédios do fundo com janelas acesas.
- **Cristo com refletor**, mais detalhado e polido. A **cor do refletor segue a campanha do mês** (só no refletor do Cristo; o resto da iluminação não muda):
  Jan Branco, Fev Roxo, Mar Azul-marinho, Abr Azul, Mai Amarelo, Jun Vermelho, Jul Amarelo, Ago Dourado, **Set Amarelo**, **Out Rosa**, **Nov Azul**, Dez Vermelho (calendário completo, escolha do usuário).
- **De onde vem o mês:** as duas formas — automático pelo mês real (data do computador) **ou** escolhido (`--month=N` e uma tecla de prévia agora; opção nos menus na fase 2). Lógica pura e testável (mês → cor), fora da cena.
- **Quando acende:** igual aos postes — noite, escuro e tempestade; apagado de dia, na tarde e na chuva.
- Capricho máximo no pixel (pedido do usuário: "detalhes absurdos", especialista em pixel art).

## Critérios de aceite
- Teste: `lit_map` diferente do `palette_map` nas cores novas.
- Testes: cor do refletor para os 12 meses; mês automático × escolhido; refletor apagado de dia/tarde/chuva e aceso em noite/escuro/tempestade; postes do Rio acesos nesses climas.
- Vídeo noite/escuro/tempestade; aprovação.

## Comments
