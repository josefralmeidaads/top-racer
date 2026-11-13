# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

Atualizado em 2026-11-13, 19h (commit `ae8d2f6` + este arquivo). **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Onde paramos

- **Fatia vertical** (`.scratch/fatia-vertical/`): tickets **01, 02 e 03 `done`**. Parte do **14** (arte) antecipada: deserto pronto; faltam os 4 carros, a cena de pit e a fonte do HUD.
- **Fase 2b "Mundo vivo"** (`.scratch/mundo-vivo/map.md`): prévia **só visual** de 6 climas em Las Vegas, aprovada em ajustes sucessivos pelo usuário: árido, noite com iluminação, pista escura, chuva, tempestade e gelo. **F2** troca o clima (ação `weather_next`); `-- --weather=chuva` começa num clima.
- **Testes:** 70 GUT passando; `smell_check` 0; arte com determinismo, paleta (70 cores) e emenda verificados. 60–70 FPS em renderização por software.
- **Último retorno do usuário (19h):** gostou; pediu commit/handoff para continuar amanhã. Sem ajuste visual pendente conhecido.

## Próximo passo (escolha do usuário)

1. **Ajustes visuais**, se ele pedir ao rever `climas_las_vegas_v2.mp4`. Mostrar sempre com clipe gravado e quadros conferidos de perto.
2. **Ticket 04** (`.scratch/fatia-vertical/issues/04-*.md`): carro dirigível, centrífuga, fora da pista. Nele entram também os **faróis de verdade** (hoje o facho é fixo no shader), a física por clima (aderência na chuva/gelo, ver `mundo-vivo` 01–04) e as partículas do carro (fumaça de pneu, poeira, spray, fogo do nitro no 06). A arte dos carros: arquétipos da época, **sem marcas nem cópia de modelo real**.

## Leia nesta ordem (só o necessário)

1. `CLAUDE.md` (regras, decisões fechadas, fluxo).
2. O ticket da vez + `spec.md` da mesma pasta.
3. Se mexer em arte: `assets/sprites/README.md` (pipeline, tamanhos prontos, climas por troca de paleta).
4. Só se precisar: `docs/PLANO_MESTRE.md`, `docs/adr/*`, `docs/referencia/analise-top-gear.md`.

## Mapa do código (o que existe hoje)

| Onde | O quê |
|---|---|
| `scripts/race/` | simulador puro (ticket 01): `RaceSimulator`, `TuningData`, `CarSpec`, `CarState`, `CarInput` |
| `scripts/track/` | `TrackData`, `SegmentData`, `RoadsideObject`, `TrackBuilder` (scatter_mix, row), `tracks/las_vegas.gd` |
| `scripts/render/` | `RoadProjection` (puro), `RoadRenderer` (pista **linha a linha**, listras de 2,5 m), `RoadsideRenderer` (sprites em retângulo de pixels inteiros + sombra), `SpriteSizes` (tamanhos prontos em 1:1), `RoadView` (uma metade: fundo, pista, objetos, efeitos, clima), `WeatherPreset`, `Lightning`, `RoadTheme`, `BackdropLayer`, `RoadViewSettings` |
| `scripts/art/` | `TopRacerPalette` (70 cores, 5 bits/canal, **cada RGB único**), `PixelCanvas` (com `reduced`, `pieces`), `PixelFont` |
| `scripts/scenes/` | `race.gd` (tela dividida, câmeras a 180 km/h, troca de clima), `thunder.gd` (trovão sintetizado) |
| `scenes/` | `main.tscn` → `race.tscn` (TopView/BottomView, SubViewport 256×112) → `road_view.tscn` |
| `shaders/` | `palette_swap.gdshader` (clima por tabela de consulta; faróis; luz dos postes; clarão; reflexo molhado), `heat_haze.gdshader` |
| `tools/art/` | `gen_sprites.gd`, `desert_background.gd`, `desert_props.gd`, `make_desert_theme.gd`, `make_weathers.gd`, `check_palette.gd`, `check_tiling.gd`, `generate.ps1`/`generate.sh` |
| `resources/` | `tuning_padrao.tres`, `road_view_padrao.tres`, `themes/desert.tres` (gerado), `weather/*.tres` (gerados) |

**Ordem dos nós em `road_view.tscn` importa** (há testes): Backdrop → Lightning → Road → HeatHaze → Roadside → partículas → `BackBufferCopy` → Weather. Os materiais de shader são `resource_local_to_scene` (um por metade).

## Como o Claude trabalha neste projeto (funcionou hoje)

- **Código e testes na nuvem**, num clone: `git clone --depth 1 https://github.com/josefralmeidaads/top-racer` (usar `add_repo` com acesso push se pedir).
- **Godot 4.7.2 Linux**: baixar `Godot_v4.7.2-stable_linux.x86_64.zip` do GitHub da godotengine (**precisa de autorização do usuário** na sessão). Testes: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`. Rodar `--import` antes, se houver classes novas.
- **Arte**: `GODOT=<bin> tools/art/generate.sh --verify` (gera, confere determinismo, paleta e emenda, regenera tema e climas). **Nunca editar** PNGs nem `desert.tres`/`weather/*.tres` à mão.
- **Clipe para revisar**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/mv/f.png --fixed-fps 60 --quit-after 480 -- --weather=noite`, depois abrir os quadros. Conferir de perto, não só "rodou".
- **Verificação Godot**: `python3 .agents/skills/godot/scripts/smell_check.py scripts scenes` (0 achados).
- **Commit** no clone com `user.name "José Almeida"` / `josefralmeidaads@users.noreply.github.com`, push com `-c push.negotiate=true`.
- **Atualizar o PC do usuário** (pasta `C:\Users\Jose\Documents\TOP_RACER`, git local **sem credenciais** no ambiente do Claude): `git bundle create <saída>.bundle <commit_antigo>..main` → `device_commit_files` para a **raiz** da pasta (não dá para gravar em `.git`) → no `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. Para o git não deixar `.lock`, pedir **uma vez por sessão** a permissão de apagar na pasta (`device_request_delete_permission`). O usuário também pode só rodar `git pull` no PowerShell.
- **Referência do original**: só **composição** (proporções, escala, densidade), nunca pixels/cores/sprites (ADR-0002/0006; recusado com explicação ao usuário). Emulação: `pip install stable-retro numpy pillow`, scripts de `tools/analise-original/` com `TG_ROM` apontando para a ROM que o usuário anexar. A REA/Ghidra **não lê** o 65816 do SNES.

## Lições do dia (evitar repetir)

- Arte em blocos 2×2 e grão no chão ficaram **pixelados demais**; o equilíbrio aprovado é traço 1× com contorno fino, chão liso com listras de dois tons (2,5 m) e zebra fina (8%).
- Sprite reduzido por amostragem nearest **distorce**: usar os tamanhos prontos (`SpriteSizes`) em 1:1.
- Dois efeitos que leem a tela (calor + troca de paleta) precisam de `BackBufferCopy` entre eles.
- Um material de shader numa cena instanciada duas vezes é **compartilhado** sem `resource_local_to_scene`.
- Duas cores com o mesmo RGB quebram a troca de paleta (teste garante cores únicas).

## Prompt de retomada (cole na nova sessão)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER e siga-os. Responda sempre em português do Brasil.
Clone o repo, baixe o Godot 4.7.2 Linux (eu autorizo), rode os testes GUT headless e
confirme que os 70 passam. Depois pergunte se faço ajustes nos climas ou sigo para o
ticket 04 (/implement com TDD, code-review, ticket done, commit, push e atualizar minha
pasta local pelo bundle como descrito no HANDOFF).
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
