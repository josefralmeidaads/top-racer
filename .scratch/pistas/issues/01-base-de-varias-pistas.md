Status: ready-for-agent
Type: feature
Blocked by: —
Spec: ../spec.md

# 01 — Base de várias pistas

## O que construir
Ficha por pista (`TrackDef`, Resource em `resources/tracks/<id>.tres`): id, nome/país, construtor do traçado, tema da pista, camadas do fundo, tipos de objeto (compartilhados + adendos) e lista de climas. `race.gd`/`road_view` montam tudo pela ficha. Las Vegas vira a 1ª ficha. `--track=<id>` na linha de comando e ação nova `track_next` (F3, prévia) troca a pista (recria a corrida). F2 só percorre os climas da pista.

## Critérios de aceite
- Testes: a ficha de Las Vegas monta o mesmo traçado (comprimento, voltas, túneis); F2 só passa pelos climas da ficha; `--track` desconhecido cai em Las Vegas.
- Las Vegas **idêntica**: quadros do vídeo de revisão iguais byte a byte antes/depois (dia e noite).
- 286+ testes verdes, smell_check 0.

## Comments
