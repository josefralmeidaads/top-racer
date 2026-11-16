Status: done
Type: feature
Blocked by: —
Spec: ../spec.md

# 01 — Base de várias pistas

## O que construir
Ficha por pista (`TrackDef`, Resource em `resources/tracks/<id>.tres`): id, nome/país, construtor do traçado, tema da pista, camadas do fundo, tipos de objeto (compartilhados + adendos) e lista de climas. `race.gd`/`road_view` montam tudo pela ficha. Las Vegas vira a 1ª ficha. `--track=<id>` na linha de comando e ação nova `track_next` (F3, prévia) troca a pista (recria a corrida). F2 só percorre os climas da pista.

## Critérios de aceite
- Testes: a ficha de Las Vegas monta o mesmo traçado (comprimento, voltas, túneis); F2 só passa pelos climas da ficha; `--track` desconhecido cai em Las Vegas.
- Las Vegas **idêntica**: mesma pista, tema e climas (testes). Obs.: byte a byte não dá — duas rodadas do *mesmo* código já diferem (partículas aleatórias); a diferença antes × depois ficou do mesmo tamanho que a de duas rodadas iguais (~300–440 px/quadro, só poeira e HUD).
- 286+ testes verdes, smell_check 0.

## Comments

### 2026-11-16 — done
- `TrackDef` (`scripts/track/track_def.gd`), `TrackCatalog` (`scripts/track/track_catalog.gd`, `PATHS` na ordem do F3), ficha `resources/tracks/las_vegas.tres` (traçado `LasVegasTrack`, tema `desert.tres`, 7 climas na ordem antiga, luz de túnel).
- `race.gd`: `track_id` (export), `--track=<id>`, ação `track_next` (F3, só teclado; recarrega a cena com a próxima pista via `static var _pending_track`), `track_def()`; tema das duas metades e climas vêm da ficha.
- Testes: `tests/unit/test_track_catalog.gd` (5) + `test_monta_a_pista_pela_ficha` (cena). 292 verdes, smell_check 0.
- Code-review: sem achados bloqueantes. Nota: `race.tscn` ainda tem a lista de climas antiga como reserva (usada só se a ficha vier sem climas).
