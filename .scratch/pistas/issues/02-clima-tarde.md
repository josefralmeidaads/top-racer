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

### 2026-11-16 — revisão do usuário: sombra da tarde
Pedido: a sombra esticada invadia o asfalto, atrapalhava a direção e tremia; fazer algo mais realista, em alta fidelidade.
- **Sol baixo à frente** (o pôr do sol está no horizonte): a sombra comprida agora **deita no chão vindo para a câmera**, paralela à beira da pista (acompanha as curvas pela pista desta metade), com comprimento pela altura do objeto e afinando na ponta; **miolo escuro** perto do pé e **penumbra** (`RoadTheme.shadow_soft_color`) na borda de 1 px e na ponta. Contato centrado no pé, só nas 2 linhas da base.
- **Nunca pisa na pista**: cada linha é recortada fora do asfalto, da zebra e do pit (`RoadRenderer.edge_span`), com 1 px de chão de folga, também na diagonal.
- **Não treme**: a forma é relativa ao pé em pixels inteiros (andar 1 px move a sombra inteira 1 px); as linhas da pista são montadas em `show_strips`, antes de colocar os objetos.
- Revisor de pixel art (HOLD, 74) → corrigido: sem sombra solta acima da crista (pé escondido = sem sombra), nada acima do pé, sem penumbra de 1 px perto do horizonte (objetos < 8 px sem sombra comprida), folga da zebra.
- Testes: `tests/unit/test_long_shadow.gd` (9) + `test_sombra_da_tarde_nao_pisa_na_pista` (cena, 40 quadros). 308 verdes.
- Vídeos: `previas\pistas\pistas02_sombra_tarde_antes_depois.mp4` e `pistas02_sombra_ampliada.mp4` (3×).
