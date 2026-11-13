Status: ready-for-agent
Type: feature
Blocked by: 01, 03
Spec: ../spec.md

# 04 — Carro dirigivel centrifuga fora da pista

## O que construir
Ligar o simulador ao render: o carro do jogador (sprite placeholder visto de trás) acelera, freia, esterça; a pista o empurra para fora nas curvas; fora da pista o teto é ~66 km/h; os cactos e as placas empurram. Ações de entrada já mapeadas, mais `gear_up`/`gear_down`. Câmbio AUTO e MANUAL.

## Critérios de aceite
- Teste: em curva, sem esterçar e a >150 km/h, |x| passa de 1 (sai da pista).
- Teste: fora da pista, a velocidade converge para 66 ±5 km/h.
- Teste: colisão com objeto gera empurrão lateral que zera em ~0,7 s.
- Jogável: completa uma volta com teclado.

## Godot structure

### Scene tree
    Race
    ├── Road / SpritePool
    └── PlayerCar (Sprite2D, player_car_view.gd)   ← só lê o estado do simulador

(Complete Primitives / Signals and calls / Data / Motion conforme `.agents/skills/godot/references/ticket-section.md` ao pegar o ticket.)

## Comments
