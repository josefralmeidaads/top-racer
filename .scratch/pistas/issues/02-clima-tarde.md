Status: done (vídeo aguardando aprovação do usuário)
Type: feature
Blocked by: 01
Spec: ../spec.md

# 02 — Clima tarde em todas as pistas

## O que construir
Clima novo `tarde` (gerado em `make_weathers.gd`): céu alaranjado/rosado, sol baixo, luz quente, sombras mais longas, faróis/postes/lanternas apagados (regras de luz). Entra na lista de climas de Las Vegas e do Rio.

## Critérios de aceite
- Teste: `tarde` existe, tem mapa próprio, luzes apagadas como o dia.
- Vídeo: Las Vegas dia × tarde lado a lado; aprovação do usuário.

## Comments

### 2026-11-16 — done
- `make_weathers.gd`: clima `tarde` (mapa `DUSK`): céu violeta → rosa → laranja → pêssego, nuvens acesas, serras/cidade arroxeadas, areia e rochas douradas (listras do chão suaves com `SUNSET_SAND`), sombras violeta, cactos mais quentes, faixas e brancos em pêssego, janelas refletindo o sol; luzes apagadas como de dia; poeira e palha rolando.
- Paleta +8 cores no fim (`SUNSET_*`, 106 cores).
- **Sombras compridas**: `WeatherPreset.shadow_stretch` (tarde 2,2), `RoadsideRenderer.shadow_rect(..., stretch)` estica só para a direita.
- Ficha de Las Vegas: tarde logo depois do dia (F2: dia, tarde, noite...). Rio terá a tarde no ticket 04.
- Testes: `tests/unit/test_weather_tarde.gd` (5) + ordem dos climas; testes de cena que contavam F2 agora procuram o clima pelo nome. 298 verdes, smell_check 0, determinismo/paleta/emenda ok.
- Vídeo: `previas\pistas\pistas02_dia_x_tarde.mp4`.
