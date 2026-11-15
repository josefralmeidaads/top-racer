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

Refazer tudo a partir dos originais: `tools/ref_hd/extract_cars.py`, `tools/ref_hd/merge_inpaint.py`.
Decisões: `docs/grill-me/2026-11-15-identidade-paineis.md`.
