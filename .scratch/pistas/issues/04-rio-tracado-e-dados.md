Status: done
Type: feature
Blocked by: 01
Spec: ../spec.md

# 04 — Rio: traçado e dados

## O que construir
`RioTrack` (`scripts/track/tracks/rio.gd`): 2,46 km/volta, 6 voltas; reta longa da orla (mar à esquerda), chicane, curvas contornando um morro, túnel curto no meio da volta, pit na reta dos boxes. Ficha `resources/tracks/rio.tres` com os climas dia, tarde, noite, escuro, chuva, tempestade. Tanque calibrado para ~4 voltas (pit obrigatório). Por enquanto com a arte de Las Vegas trocada só no tema básico.

## Critérios de aceite
- Testes: comprimento 2,46 km (±1%), 6 voltas, túnel marcado, pit dentro da volta, piloto automático completa a volta, 6 voltas sem pit = pane seca.
- Vídeo de uma volta no piloto automático.

## Comments

### 2026-11-16 — feito (TDD, code-review)
- `RioTrack` (`scripts/track/tracks/rio.gd`): 492 segmentos = 2,46 km, 6 voltas; laço que gira para a direita (mar por fora, à esquerda); reta dos boxes 0–49 (pit 6–42), curva para a orla, **reta da orla 80–179 (500 m)**, chicane 180–203, subida em curva à esquerda contornando o morro (+14 m), **túnel 252–269 (90 m, sem objetos dentro)** no alto, curva longa no alto, descida em S, duas curvas à direita e a reta de chegada. Trechos nomeados `SEAFRONT`, `TUNNEL`, `PIT` (os tickets 05–08 usam).
- `TrackBuilder.add_curve(..., height_m = 0)`: curva que sobe/desce.
- **Combustível por pista**: `TrackData.fuel_burn_scale` (1 = Las Vegas, sem mudança); o simulador multiplica o gasto por ele. Rio = 1,3: no piloto automático o vermelho (o que mais gasta) faz ~4,0 voltas por tanque, o roxo 4,4, o azul 5,0 e o branco (o mais econômico) 5,7 — 6 voltas sem pit = pane seca para todos.
- Ficha `resources/tracks/rio.tres` (climas: dia, tarde, noite, escuro, chuva, tempestade; luz de túnel), no catálogo depois de Las Vegas (F3 alterna; `--track=rio`).
- Tema básico `resources/themes/rio.tres`, gerado por `tools/art/make_rio_theme.gd` (chamado pelo `generate.sh`/`.ps1`): o do deserto com chão de grama (listras `GREEN_LIGHT`/`GREEN`, sombra `GREEN_DARK`), sem palha nem calor. Fundo e objetos ainda os de Las Vegas (arbustos, pedras, postes de luz dos dois lados, placas, outdoors) até os tickets 05 e 06. `desert.tres` idêntico byte a byte.
- Testes: `tests/unit/test_rio.gd` (16): comprimento ±1%, 6 voltas, volta fecha, gira à direita, reta da orla ≥ 400 m, chicane, morro com curvas, túnel curto no meio, pit na reta, placas, objetos fora do asfalto e com arte no tema, determinismo, ficha no catálogo, piloto automático fecha a volta (~44 s), pane seca sem pit, escala do consumo. Total 329 GUT; `smell_check` 0.
- Vídeo: `previas\pistas\pistas04_rio_uma_volta.mp4` (tela de local → largada → uma volta no piloto da IA, passando pelo túnel).
