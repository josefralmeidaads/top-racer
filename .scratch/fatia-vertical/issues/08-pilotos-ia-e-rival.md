Status: ready-for-agent
Type: feature
Blocked by: 04
Spec: ../spec.md

# 08 — Pilotos ia e rival

## O que construir
19 pilotos IA + 1 rival no simulador: seguem uma linha lateral com ruído, desviam de quem está à frente no mesmo segmento, batem com empurrão, usam nitro em retas e vão ao pit abaixo de um limiar. O rival tem parâmetros melhores e rubber-band leve. Grid de 20 com o jogador em 20º. Nomes de pilotos inventados.

## Critérios de aceite
- Teste: em 3 voltas sem o jogador, os 20 carros terminam e a ordem muda pelo menos 5 vezes.
- Teste: com combustível baixo, a IA entra no pit.
- Clipe de largada com o pelotão.

## Godot structure

### Scene tree
    Race
    └── SpritePool   ← carros IA usam o mesmo pool de sprites escalados (ordem do pintor)

(Complete Primitives / Signals and calls / Data / Motion conforme `.agents/skills/godot/references/ticket-section.md` ao pegar o ticket.)

## Comments
