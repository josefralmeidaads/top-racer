Status: done
Type: feature
Blocked by: 04
Spec: ../spec.md

# 05 — Rio: fundo em parallax

## O que construir
Painters novos: céu do Rio, **Cristo Redentor** no Corcovado (pequeno e nítido), **Pão de Açúcar** com o bondinho, morros verdes, prédios da orla, mar. Pão de Açúcar à frente na reta da orla, Cristo no trecho dos morros. Alta fidelidade (pixel-art-studio + revisor). Cores novas no fim da paleta se precisar.

## Critérios de aceite
- Testes: emenda das camadas, determinismo, paleta.
- Vídeo da volta (dia e tarde) e imagem ampliada do fundo; aprovação.

## Comments

### 2026-11-16 — feito (TDD, pixel-art-studio + revisor, code-review)
- **Panorama** (`scripts/render/panorama.gd`, `BackdropLayer.panorama` e `landmarks`): uma camada que dá uma volta inteira por volta da pista; a coluna `largura × giro acumulado / giro da volta` fica no meio da tela (`RoadView` calcula `Panorama.turns` no `setup`). Os marcos aparecem sempre no mesmo trecho, volta após volta, nas duas metades. Camadas comuns (Las Vegas) sem mudança.
- Painter `tools/art/rio_background.gd` (só cores que já existiam; paleta continua com 106): `rio_clouds.png` 512×28 (cúmulos, desliza com vento), `rio_far.png` 512×32 panorama (serras na névoa, maciço da Tijuca com o **Corcovado e o Cristo** — braços de 8 px, luz à esquerda —, os morros gêmeos, **Pão de Açúcar** com a Urca e o **bondinho**), `rio_near.png` 768×24 panorama (morros com mata, prédios da orla com janelas que o clima acende, mar com brilhos). O céu é o `desert_sky.png`. Colunas dos marcos tiradas do traçado (`anchors()`): Pão de Açúcar em x≈100 da tela no meio da reta da orla (mar à esquerda, prédios à direita), Cristo em x≈112 na reta do alto do morro (`RioTrack.HILLTOP`, 270–289), com o mar atrás.
- Tema `rio.tres`: céu, nuvens e as duas camadas em panorama (`make_rio_theme.gd`). `check_tiling` com as 3 camadas novas (7, sem costura); determinismo e paleta ok; `desert_*` idênticos.
- Revisor de pixel art: 1ª rodada HOLD (bandas verticais no Pão, Urca escura demais para a distância, cabo escuro, mata com listras e copas em grade) → corrigido → **PASS (84)**. quality_check dos recortes: 100. Sobrou (opcional): divisas verticais retas na Urca e no pé do Pão.
- Testes: `tests/unit/test_panorama.gd` (7): giro de 0 a 1 e dá a volta, reta da orla parada, interpolação, deslocamento, pista sem curva, **Pão de Açúcar à frente na orla e Cristo nos morros** (colunas do tema na janela entre o mini-mapa e o conta-giros e desenhadas), panoramas largos o bastante para o marco não repetir na tela. Total 336 GUT; `smell_check` 0.
- Vídeos: `previas\pistas\pistas05_rio_fundo_antes_depois.mp4` (dia: fundo de Las Vegas × fundo do Rio, mesma volta) e `pistas05_rio_tarde_volta.mp4` (tarde).
- Nota: na tarde o mar fica rosado/laranja (as cores do céu viram as do pôr do sol) e o maciço continua verde-azulado. Noite (Cristo iluminado, janelas, reflexo) é o ticket 07.
