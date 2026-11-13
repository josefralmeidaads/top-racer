Status: ready-for-agent
Type: feature
Blocked by: 04
Spec: ../spec.md

# 12 — Audio proprio v1 motor e sfx

## O que construir
Motor procedural (`AudioStreamGenerator`) com tom ligado à rotação e queda na troca de marcha; efeitos gerados com a skill `rfxgen` (batida, nitro, pit, contagem, menu) e salvos em `assets/audio/`. Nada do jogo original.

## Critérios de aceite
- Tom do motor sobe com a rotação e cai na troca (teste do gerador com rotação fixa → frequência esperada).
- Cada evento tem som e nenhum arquivo vem da ROM.

## Comments
