Status: ready-for-agent
Type: feature
Blocked by: 12
Spec: ../spec.md

# 13 — Musica por regiao

## O que construir
Decisão Q15 / ADR-0007. (1) Bus de áudio `Music` separado de `SFX`, volume nas opções. (2) Gerador de **placeholder** por script (determinístico) que cria um loop curto por região em `assets/audio/music/<regiao>.ogg`. (3) Tocador que faz loop da música da região na corrida e para nos resultados. (4) `assets/audio/music/README.md` explicando como substituir pelo export do **Furnace** (WAV → OGG, mesmo nome de arquivo).

## Critérios de aceite
- Teste: o gerador produz o mesmo arquivo duas vezes (determinismo).
- Teste: a corrida toca a faixa da região e respeita o volume do bus `Music`.
- Nenhum arquivo de áudio vem do jogo original.

## Comments
