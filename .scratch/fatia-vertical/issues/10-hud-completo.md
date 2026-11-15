Status: done
Type: feature
Blocked by: 05, 06, 09
Spec: ../spec.md

# 10 — Hud completo

## O que construir
HUD da análise §7, com visual próprio, **um por metade da tela dividida (ADR-0005), desenhado para 256×112**: mini-mapa com pontos dos carros e do rival, barra de rotação, velocidade (km/h/mph), cronômetro, combustível (pisca abaixo de 25%), nitros, marcha (AUTO/MANUAL) e posição, além dos avisos centrais.

## Critérios de aceite
- Todos os elementos visíveis em 256×224 sem sobreposição.
- Snapshot test do HUD em estados-chave (largada, pane seca, último nitro).

## Godot structure

### Scene tree
    Hud (CanvasLayer, scenes/hud.tscn, scripts/ui/hud.gd)  ← um em cada SubViewport (TopView, BottomView); persiste a corrida toda
    └── Root (Control 256×112, theme = resources/ui/hud_theme.tres)
        ├── Minimap (Control, scripts/ui/minimap.gd)
        │   ├── Track (TrackMapView)                  ← traçado desenhado 1× (bind)
        │   └── Dots (Control)
        │       └── TextureRect ×n                    ← um por carro, criados no bind; o da metade por último (por cima)
        ├── FuelTop "F" / FuelBottom "E" (Label)
        ├── FuelBar (TextureProgressBar, de baixo para cima, 13 passos)
        ├── Clock (Label, centro)
        ├── RpmBar (TextureProgressBar, 12 degraus)
        ├── Speed (Label, HudSpeed) / Unit (Label) / Gear (Label)
        ├── Banner (Label, HudBig)                    ← avisos; Tween de entrada
        ├── Nitro (HBoxContainer) → Bottle1..3 (TextureRect)
        └── Position (Label, HudBig)

### Primitives
- Barras com `TextureProgressBar` (apagada por baixo, acesa por cima, passos inteiros): sem `_draw`.
- Pontos do mapa: `TextureRect` movidos a cada quadro (sem redesenhar); o traçado é desenhado uma vez.
- Fontes de bitmap próprias (`assets/fonts/hud_*.fnt`, contorno já no atlas; uma por cor) no tema.

### Signals and calls
- `Race._ready` → `Hud.bind(sim, índice do carro da metade, pista, tuning)`.
- `Race._process` → `Hud.refresh(delta)` (lê o `CarState`/simulador, nada de regra no HUD) e `Hud.set_banner(texto)` (roteiro e avisos de volta).
- `Race._stage_cameras` esconde o HUD na tela de local e no sobrevoo.

### Data
- Textos e cores: `HudFormat` (puro). Fonte/tamanhos: `hud_theme.tres` (variações HudSpeed, HudYellow, HudBig). Arte: `tools/art/hud_art.gd` (`assets/sprites/hud/`), fontes: `tools/art/make_hud_font.gd`.

### Motion
| Transição | Gatilho | Primitiva | Duração |
|---|---|---|---|
| Aviso entra | texto novo em `set_banner` | `Tween` em `position:x` (24 px da direita, ease out) | 0,12 s |
| Combustível na reserva | < 25% | `tint_progress` alfa 0/1 a 4 Hz | contínuo |

### Acceptance clips
- `previas/ticket10/ticket10_hud_largada_go.mp4`, `ticket10_hud_nitro_e_reserva.mp4`, `ticket10_hud_pane_seca_noite.mp4`, `ticket10_hud_chegada_fim.mp4`.

## Comments

### 2026-11-15 — feito (TDD)
- **HUD por metade** (256×112), ligado ao carro que a metade segue (jogador em cima, rival embaixo; sozinho, a de baixo fica sem HUD): mini-mapa com pontos (seu em amarelo por cima, rival em vermelho, pelotão em cinza, todos com contorno), barra de rotação em 12 degraus (verde → amarelo → vermelho), velocidade vermelha + `KM/H` (`--units=mph`), cronômetro (congela na chegada), tubo de combustível F/E (verde > 50%, amarelo, vermelho < 25% piscando 4 Hz; vazio fica aceso), 3 garrafas de nitro (cheia/vazia), `AUTO:n`/`MANUAL:n`, posição `20º` grande. Avisos (3-2-1, GO!, voltas, chegada, fim) passaram para o HUD com entrada deslizando. `CarLabel`/`RivalLabel`/`TopBanner`/`BottomBanner` saíram; o nome do clima aparece 2 s depois do F2.
- **Arte** com as regras da skill `pixel-art-studio` (instalada hoje): luz de cima à esquerda, rampas com giro de matiz, sem pixel solto, sem degraus repetidos. `quality_check.py`: tubo e líquidos 100, cada degrau 100 (assimetria de luz 66–85); o aviso de pillow-shading na barra inteira e nos pontos de 5 px é limitação da heurística (contorno de UI, peça pequena). Fonte 5×7 com contorno embutido, glifos novos `' " º × % Ú`.
- **Testes**: 270 (8 em `test_hud_format.gd`; 10 em `test_hud.gd`, incluindo snapshot de largada, pane seca e último nitro, e layout sem sobreposição; 2 de cena).
- Pendente: barra de rotação curva como a do original (hoje em escada); nome do rival no HUD de baixo (não há no original).
