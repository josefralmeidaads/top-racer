# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

Atualizado em 2026-11-14 (ticket 04 concluído). **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Onde paramos

- **Fatia vertical** (`.scratch/fatia-vertical/`): tickets **01 a 04 `done`**. Parte do **14** (arte) antecipada: deserto pronto e carro do jogador placeholder; faltam os 4 carros finais, a cena de pit e a fonte do HUD.
- **Ticket 04 (2026-11-14):** carro dirigível na metade de cima: acelera, freia, esterça; centrífuga nas curvas; teto de ~66 km/h fora da pista (pit lane não conta); batida em cacto/placa/poste tira velocidade (×0,42) e empurra de lado por 0,7 s; câmbio AUTO e MANUAL (`gear_up` E/R1, `gear_down` Q/L1); aderência por clima (seco 1,0, molhado 0,8, gelo 0,55 no `TuningData`; `WeatherPreset.condition`). Faróis saem de cima do carro e viram com o volante. Partículas dos pneus: fumaça branca (pneu cantando: arrancada, curva com G forte, freada forte), areia/grama/neve fora da pista (grama suja o pneu), água no molhado, pó no gelo, faíscas na batida. `Autopilot` (base da IA do 08). Metade de baixo ainda é só câmera a 180 km/h (rival no 08). Velocidade e marcha num rótulo provisório (HUD no 10).
- **Fase 2b "Mundo vivo"** (`.scratch/mundo-vivo/map.md`): 6 climas em Las Vegas, F2 troca; agora com aderência no simulador.
- **Testes:** 101 GUT passando; `smell_check` 0; arte com determinismo, paleta (73 cores) e emenda verificados.
- **Clipe de revisão:** `ticket04_carro.mp4` (dia, areia com batidas, chuva, gelo, noite), entregue no chat.

## Próximo passo (escolha do usuário)

1. **Ajustes** do carro/efeitos/climas, se ele pedir ao rever o clipe. Mostrar sempre com clipe gravado e quadros conferidos de perto.
2. **Ticket 05** (`.scratch/fatia-vertical/issues/05-*.md`): combustível e pane seca. Depois o **06** (nitro): somar `nitro ativo` ao pneu cantando (`RaceSimulator._squeals`) e o fogo no escapamento.

## Leia nesta ordem (só o necessário)

1. `CLAUDE.md` (regras, decisões fechadas, fluxo).
2. O ticket da vez + `spec.md` da mesma pasta.
3. Se mexer em arte: `assets/sprites/README.md` (pipeline, tamanhos prontos, climas por troca de paleta).
4. Só se precisar: `docs/PLANO_MESTRE.md`, `docs/adr/*`, `docs/referencia/analise-top-gear.md`.

## Mapa do código (o que existe hoje)

| Onde | O quê |
|---|---|
| `scripts/race/` | simulador puro: `RaceSimulator` (direção, freio, centrífuga, fora da pista, batidas, câmbio, aderência), `TuningData`, `CarSpec`, `CarState`, `CarInput`, `Autopilot` |
| `scripts/track/` | `TrackData`, `SegmentData`, `RoadsideObject`, `TrackBuilder` (scatter_mix, row), `tracks/las_vegas.gd` |
| `scripts/render/` | `RoadProjection` (puro), `RoadRenderer` (pista **linha a linha**, listras de 2,5 m), `RoadsideRenderer` (sprites em retângulo de pixels inteiros + sombra), `SpriteSizes` (tamanhos prontos em 1:1), `RoadView` (uma metade: fundo, pista, objetos, efeitos, clima), `WeatherPreset`, `Lightning`, `RoadTheme`, `BackdropLayer`, `RoadViewSettings` |
| `scripts/art/` | `TopRacerPalette` (70 cores, 5 bits/canal, **cada RGB único**), `PixelCanvas` (com `reduced`, `pieces`), `PixelFont` |
| `scripts/scenes/` | `race.gd` (tela dividida, dono do simulador, câmera de cima segue o carro, troca de clima; `--autopilot[=x]`, `--gearbox=manual`, `--weather=`), `player_car_view.gd` (carro e partículas dos pneus, só lê o `CarState`), `thunder.gd` |
| `scenes/` | `main.tscn` → `race.tscn` (TopView/BottomView, SubViewport 256×112) → `road_view.tscn` (+ `CarLayer/PlayerCar` = `player_car.tscn` na metade de cima) |
| `shaders/` | `palette_swap.gdshader` (clima por tabela de consulta; faróis; luz dos postes; clarão; reflexo molhado), `heat_haze.gdshader` |
| `tools/art/` | `gen_sprites.gd`, `car_art.gd`, `desert_background.gd`, `desert_props.gd`, `make_desert_theme.gd`, `make_weathers.gd`, `check_palette.gd`, `check_tiling.gd`, `generate.ps1`/`generate.sh` |
| `resources/` | `tuning_padrao.tres`, `road_view_padrao.tres`, `themes/desert.tres` (gerado), `weather/*.tres` (gerados) |

**Ordem dos nós em `road_view.tscn` importa** (há testes): Backdrop → Lightning → Road → HeatHaze → Roadside → CarLayer → partículas → `BackBufferCopy` → Weather. Os materiais de shader são `resource_local_to_scene` (um por metade).

## Como o Claude trabalha neste projeto (funcionou hoje)

- **Código e testes na nuvem**, num clone: `git clone --depth 1 https://github.com/josefralmeidaads/top-racer` (usar `add_repo` com acesso push se pedir).
- **Godot 4.7.2 Linux**: baixar `Godot_v4.7.2-stable_linux.x86_64.zip` do GitHub da godotengine (**precisa de autorização do usuário** na sessão). Testes: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`. Rodar `--import` antes, se houver classes novas.
- **Arte**: `GODOT=<bin> tools/art/generate.sh --verify` (gera, confere determinismo, paleta e emenda, regenera tema e climas). **Nunca editar** PNGs nem `desert.tres`/`weather/*.tres` à mão.
- **Clipe para revisar**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/mv/f.png --fixed-fps 60 --quit-after 480 -- --weather=noite`, depois abrir os quadros. Conferir de perto, não só "rodou".
- **Verificação Godot**: `python3 .agents/skills/godot/scripts/smell_check.py scripts scenes` (0 achados).
- **Commit** no clone com `user.name "José Almeida"` / `josefralmeidaads@users.noreply.github.com`, push com `-c push.negotiate=true`.
- **Rever o original no emulador** (só comportamento): `pip install stable-retro numpy pillow`, copiar `tools/analise-original/{emu,vis,vis2,race}.py` para uma pasta à parte e rodar com `TG_ROM=<rom anexada>` (`new_race`, depois `E.step([...])` e `E.screen()`).
- **Atualizar o PC do usuário** (pasta `C:\Users\Jose\Documents\TOP_RACER`, git local **sem credenciais** no ambiente do Claude): `git bundle create <saída>.bundle <commit_antigo>..main` → `device_commit_files` para a **raiz** da pasta (não dá para gravar em `.git`) → no `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. Para o git não deixar `.lock`, pedir **uma vez por sessão** a permissão de apagar na pasta (`device_request_delete_permission`). O usuário também pode só rodar `git pull` no PowerShell.
- **Referência do original**: só **composição** (proporções, escala, densidade), nunca pixels/cores/sprites (ADR-0002/0006; recusado com explicação ao usuário). Emulação: `pip install stable-retro numpy pillow`, scripts de `tools/analise-original/` com `TG_ROM` apontando para a ROM que o usuário anexar. A REA/Ghidra **não lê** o 65816 do SNES.

## Lições do dia (evitar repetir)

- Arte em blocos 2×2 e grão no chão ficaram **pixelados demais**; o equilíbrio aprovado é traço 1× com contorno fino, chão liso com listras de dois tons (2,5 m) e zebra fina (8%).
- Sprite reduzido por amostragem nearest **distorce**: usar os tamanhos prontos (`SpriteSizes`) em 1:1.
- O facho dos faróis precisa começar **acima do teto do carro**; se pegar o sprite, a troca de paleta "acende" metade do carro à noite.
- Partículas só com cores da paleta: `color_initial_ramp` com gradiente **constante** (sorteia uma cor, não mistura) e textura branca (`puff.png`) tingida.
- Dois efeitos que leem a tela (calor + troca de paleta) precisam de `BackBufferCopy` entre eles.
- Um material de shader numa cena instanciada duas vezes é **compartilhado** sem `resource_local_to_scene`.
- Duas cores com o mesmo RGB quebram a troca de paleta (teste garante cores únicas).

## Prompt de retomada (cole na nova sessão)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER e siga-os. Responda sempre em português do Brasil.
Clone o repo, baixe o Godot 4.7.2 Linux (eu autorizo), rode os testes GUT headless e
confirme que os 101 passam. Depois pergunte se faço ajustes no carro/efeitos/climas ou sigo
para o ticket 05 (/implement com TDD, code-review, ticket done, commit, push e atualizar
minha pasta local pelo bundle como descrito no HANDOFF).
```

## Na máquina do usuário (Windows), se for trabalhar localmente

- Pasta: `C:\Users\Jose\Documents\TOP_RACER`; `git pull` atualiza. Rodar o jogo: `. .\tools\godot-path.ps1; & $GodotBin --path .` (F2 troca o clima).
- Node da REA: `nvm use 24.22.1` (não trocar para 22). REA numa conta nova: `npx rea-agents setup` (Claude Code, VS Code, Copilot CLI; **sem** Claude Desktop) e `npx rea-agents doctor`.
- Skills no Claude Code local: `New-Item -ItemType Directory -Force .claude\skills; Copy-Item -Recurse -Force .agents\skills\* .claude\skills\`.

## Fora do git (só na máquina do usuário)

| Pasta | O que é |
|---|---|
| `referencia/original/` | vídeos, imagens e telemetria do original (refazer com `tools/analise-original/` + ROM) |
| `tools/ghidra_12.2_PUBLIC`, `tools/jdk-25.0.5+8` | Ghidra + JDK (`setup-ghidra.ps1`) |
| `Top_Gear_(USA).sfc`, `Top_Gear.zip` | a ROM — **nunca versionar** (ADR-0002) |

## Cuidados

- Não versionar ROM, `referencia/original/`, `tools/ghidra_*`, `tools/jdk-*`, `.godot/`, `__pycache__/` (`.gitignore` cobre).
- `tools/` tem `.gdignore`: scripts de lá usam `preload`, não `class_name`.
- Tela sempre dividida, 2 × 112 linhas (ADR-0005). Tuning só em `TuningData` (ADR-0003). Lógica só no simulador puro (ADR-0004). Arte e som só nossos (ADR-0006/0007).
