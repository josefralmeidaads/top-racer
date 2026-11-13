Status: ready-for-agent
Type: feature
Blocked by: 05
Spec: ../spec.md

# 07 — Pit lane e cena de pit

## O que construir
Entrada pelo trecho de pit da `TrackData`; troca para a **cena de pit vista de cima** (asfalto, 'STOP', setas, pneus, galão, faixa zebrada — tudo placeholder nosso). O carro desliza até parar, reabastece a ~3.840 un/s e sai ao soltar/acelerar ou com o tanque cheio. Volta à pista na saída do pit.

## Critérios de aceite
- Teste: tanque vazio → cheio em 11 ±1 s.
- Teste: sair antes mantém o tanque parcial.
- Clipe: entrar, parar, reabastecer e sair.

## Godot structure

### Scene tree
    PitScene (Node2D, pit_scene.tscn, pit_scene.gd)   ← criada ao entrar no pit, liberada ao sair
    ├── Ground (Sprite2D)
    ├── Car (Sprite2D)     ← Tween de entrada até a marca STOP
    └── FuelBar (TextureProgressBar)

(Complete Primitives / Signals and calls / Data / Motion conforme `.agents/skills/godot/references/ticket-section.md` ao pegar o ticket.)

## Comments
