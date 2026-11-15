# Referências da identidade HD (branch experimental) — NÃO editar

Arquivo de segurança para nunca perder a fidelidade dos painéis. Conferir integridade:
`cd referencia_hd && sha256sum -c SHA256SUMS` (e o mesmo em `assets/sprites/ref_hd/`).
Godot não importa esta pasta (`.gdignore`).

| Pasta | O que é | Uso |
|---|---|---|
| `1_originais/` | os painéis aprovados, byte a byte como recebidos (2026-11-15) | **fonte da verdade** de toda a arte HD |
| `1_originais/*_v2_chatgpt_ALTERADA_nao_usar.png` | versões que o ChatGPT redesenhou (carros mudaram) | só registro; **não usar** |
| `3_guias_para_edicao/` | cada cena de clima do pit 3× exato + guia rosa do que remover | o que foi enviado ao ChatGPT |
| `2_chatgpt_editadas/` | as 8 cenas devolvidas pelo ChatGPT (box vazio) | **só o miolo das áreas rosa** é aproveitado |

Arte final (no jogo): `assets/sprites/ref_hd/`
- `pit/pit_bg_<clima>.png` (1092×483): painel original 3× exato; só as áreas removidas vêm do
  preenchimento (ChatGPT + textura da própria cena). Fora delas: 0 pixels diferentes do painel
  (verificado em `tools/ref_hd/merge_inpaint.py`).
- `cars/<carro>_<estado>_<ângulo>.png` (80): recortes 1:1 da folha de sprites, só o fundo branco
  vira transparência; `cars_manifest.json` com origem na folha, corpo e pé de cada um.

- `cars_b/<carro>_<estado>.png` (12) + `<carro>_<estado>_luz.png`: opção **B** = traseiras
  grandes do painel `carros_quatro_modelos_referencia.png` (normal, freando, faróis; só reto).
  Corpo copiado 1:1 e opaco; o escuro de baixo do carro (entre os pneus) fica como no painel.
  Halo da freada e fachos dos faróis = camada de luz **aditiva** (pixel − fundo (12,10,22)):
  sobre o fundo do painel, corpo + luz reconstrói o painel (diferenças só em halos mais
  escuros que o fundo, contadas no `cars_b_manifest.json`). Gerado por
  `tools/ref_hd/extract_cars_b.py`.

- `pit_pecas/` (equipe 9 poses + pneu, pneu com pino, N2O cheio/vazio, bico, medidor):
  `1x/` = recorte 1:1 do painel `pit_stop_conceito_referencia.png` (fonte da verdade, fora do
  Godot); na pasta = 1,5× por vizinho mais próximo (Q23), provado: cada pixel vem de um pixel
  1:1 e todos aparecem. `tools/ref_hd/extract_pit_pieces.py`. Carros de cima 1:1 sem logotipo; pixels completados
  (Q24) contados no manifesto.

**Atenção (2026-11-15):** os `1_originais/*_v2_chatgpt_ALTERADA_nao_usar.png` são **idênticos**
byte a byte aos originais (aqui e no backup da pasta do usuário): o registro das versões
redesenhadas pelo ChatGPT se perdeu. Os originais conferem com os painéis reenviados pelo
usuário em 2026-11-15 (mesmo SHA256).

Refazer tudo a partir dos originais: `tools/ref_hd/extract_cars.py`, `tools/ref_hd/extract_cars_b.py`, `tools/ref_hd/merge_inpaint.py`.
Demo A × B: `tools/demo_ref_hd.gd`; gravar: `bash tools/ref_hd/gravar_demo.sh <saida.mp4>`.
Decisões: `docs/grill-me/2026-11-15-identidade-paineis.md`.
