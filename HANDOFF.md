# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

Atualizado em 2026-11-14, 09h40 (carros com quadros reais, 4 modelos, farol, lanternas e nitro). **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Onde paramos

- **Fatia vertical** (`.scratch/fatia-vertical/`): 01–03 `done`; **04** implementado e revisado (commit `76436cd`), depois **refeito a pedido do usuário** (quadros reais de curva/subida, farol novo); **06 (nitro)** implementado com TDD; parte do **14** feita (os 4 carros). Falta o code-review desta rodada e marcar 04/06 `done`.
- **Carros** (`tools/art/car_model.gd` + `car_art.gd`): modelo 3D simples renderizado em pixel art por script (z-buffer, 5 tons por cor, faixas de sombreado, filete de brilho, vinco, borda iluminada, retrovisores). Folha por carro `assets/sprites/cars/<id>_rear.png` (5 viradas × 3 inclinações × 2 fases do pneu × 4 variações) e `resources/cars/<id>.tres` (`CarSheet`: pontos de escapes, pneus, lanternas, frente). 4 modelos: **vermelho** cunha (2 pares de escapes), **branco** GT (lanternas redondas, cromado, defletor), **roxo** muscle (aerofólio, paralamas, 4 escapes centrais), **azul** targa aberto (1 escape). `--car=<id>`.
- **Fichas** (`CarSpec` em `resources/tuning_padrao.tres`): velocidade, aceleração, aderência, freio, marchas do MANUAL, força do nitro e consumo (consumo só é usado no ticket 05).
- **Movimento** (do original, observado no emulador): curva leve ~0,1 s e forte ~0,25 s; lateral do lado da curva; carro desliza ~15–20 px na tela; subida mostra mais tampa/teto.
- **Luz**: farol nasce na frente do carro, abre com ponta arredondada e vira com ele (`palette_swap.gdshader`, `beam_*`); o carro fica **depois** da troca de paleta com mapa de cor próprio por clima (`WeatherPreset.car_map`, `palette_swap_sprite.gdshader`): nunca fica cinza. Halo das lanternas (aprovado pelo usuário) e reflexo do nitro no asfalto.
- **Nitro**: 3 por corrida, 68→200 km/h em ≤2,5 s, chama nos escapes, fagulhas, pneu canta na saída, reflexo no asfalto com as luzes do ambiente. `Autopilot` freia antes de curva fechada e usa nitro em reta longa.
- **Testes:** 120 GUT passando; `smell_check` 0; arte com determinismo, paleta (91 cores) e emenda verificados.
- **Prévias entregues:** `previa_carros_farol_nitro.mp4`, `carros_4_modelos.png`, `noite_chuva_freio_nitro.png`. Roteiro de prévia com freada e nitro: `tools/preview_drive.gd`.

## Próximo passo (pedido do usuário, 2026-11-14 09h38) — FAZER PRIMEIRO

**Ticket `.scratch/mundo-vivo/issues/08-luzes-do-carro-por-ambiente-e-nitro.md`**, com TDD, em todos os carros, climas, 1 e 2+ escapes e túnel:
1. **Reflexo do nitro embaixo de CADA chama** (hoje sai 1 no meio dos 2 fogos). O do carro de 1 escape (azul) está certo e é o modelo. Em `player_car_view.gd`, `NitroGlow` vira um por escape (posição x = x do escape, y = chão).
2. **Faróis acesos em pista escura, noite, tempestade e túnel** (hoje só noite: `make_weathers.gd` põe `headlights` só em `noite`; o print do azul em pista escura veio sem farol).
3. **Lanternas acesas com os mesmos efeitos** em escuro, noite, tempestade, chuva e túnel (já ok nos climas; falta túnel).
4. **Túnel** (`mundo-vivo/issues/05-tuneis.md`): dentro do túnel liga farol e lanterna sozinho e o nitro ilumina o asfalto.

Depois: code-review (skill `code-review`, dois agentes), marcar 04 e 06 `done` (comentário no 14: carros feitos), commit, push, bundle para a pasta do usuário. Então **ticket 05** (combustível; `CarSpec.fuel_per_s_fast` já existe).

## Leia nesta ordem (só o necessário)

1. `CLAUDE.md` (regras, decisões fechadas, fluxo).
2. O ticket da vez + `spec.md` da mesma pasta.
3. Se mexer em arte: `assets/sprites/README.md` (pipeline, tamanhos prontos, climas por troca de paleta).
4. Só se precisar: `docs/PLANO_MESTRE.md`, `docs/adr/*`, `docs/referencia/analise-top-gear.md`.

## Mapa do código (o que existe hoje)

| Onde | O quê |
|---|---|
| `scripts/race/` | simulador puro: `RaceSimulator` (direção, freio, centrífuga, fora da pista, batidas, câmbio, aderência por clima × ficha, nitro), `TuningData`, `CarSpec` (ficha por carro), `CarState`, `CarInput`, `Autopilot` (curva, freada, nitro) |
| `scripts/track/` | `TrackData`, `SegmentData`, `RoadsideObject`, `TrackBuilder` (scatter_mix, row), `tracks/las_vegas.gd` |
| `scripts/render/` | `RoadProjection` (puro), `RoadRenderer` (pista **linha a linha**, listras de 2,5 m), `RoadsideRenderer` (sprites em retângulo de pixels inteiros + sombra), `SpriteSizes` (tamanhos prontos em 1:1), `RoadView` (uma metade: fundo, pista, objetos, efeitos, clima), `WeatherPreset`, `Lightning`, `RoadTheme`, `BackdropLayer`, `RoadViewSettings` |
| `scripts/art/` | `TopRacerPalette` (70 cores, 5 bits/canal, **cada RGB único**), `PixelCanvas` (com `reduced`, `pieces`), `PixelFont` |
| `scripts/scenes/` | `race.gd` (tela dividida, dono do simulador, câmera de cima segue o carro, troca de clima; `--autopilot[=x]`, `--gearbox=manual`, `--weather=`), `player_car_view.gd` (quadro por virada/inclinação, partículas nos pontos da `CarSheet`, chamas, halos, reflexo do nitro; só lê o `CarState`), `thunder.gd` |
| `scenes/` | `main.tscn` → `race.tscn` (TopView/BottomView, SubViewport 256×112) → `road_view.tscn` (+ `CarLayer/PlayerCar` = `player_car.tscn` na metade de cima) |
| `shaders/` | `palette_swap.gdshader` (clima por tabela de consulta; faróis; luz dos postes; clarão; reflexo molhado), `heat_haze.gdshader` |
| `tools/art/` | `gen_sprites.gd`, `car_model.gd` (render dos carros), `car_art.gd`, `make_car_sheet.gd`, `desert_background.gd`, `desert_props.gd`, `make_desert_theme.gd`, `make_weathers.gd`, `check_palette.gd`, `check_tiling.gd`, `generate.ps1`/`generate.sh` |
| `resources/` | `tuning_padrao.tres`, `road_view_padrao.tres`, `themes/desert.tres` (gerado), `weather/*.tres` (gerados) |

**Ordem dos nós em `road_view.tscn` importa** (há testes): Backdrop → Lightning → Road → HeatHaze → Roadside → partículas → `BackBufferCopy` → Weather → **CarLayer** (o carro vem depois da troca de paleta, com a sua própria; o facho do farol não o pinta). Os materiais de shader são `resource_local_to_scene` (um por metade).

## Como o Claude trabalha neste projeto (funcionou hoje)

- **Permissão total de git** (dada pelo usuário, vale em toda sessão/conta): commit, push, branch, merge, fetch e pull no repositório sem perguntar; na pasta dele, `device_request_delete_permission` uma vez por sessão para o git não deixar `.lock`. `.claude/settings.json` libera `git`, `godot` e as ferramentas de arte/clipe.
- **Código e testes na nuvem**, num clone: `add_repo` (owner `josefralmeidaads`, repo `top-racer`, acesso **push**) e `git clone --depth 1 https://github.com/josefralmeidaads/top-racer`.
- **Godot 4.7.2 Linux**: baixar `Godot_v4.7.2-stable_linux.x86_64.zip` do GitHub da godotengine (**precisa de autorização do usuário** na sessão). Testes: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`. Rodar `--import` antes, se houver classes novas.
- **Arte**: `GODOT=<bin> tools/art/generate.sh --verify` (gera, confere determinismo, paleta e emenda, regenera tema e climas). **Nunca editar** PNGs nem `desert.tres`/`weather/*.tres` à mão.
- **Clipe para revisar**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/mv/f.png --fixed-fps 60 --quit-after 480 -- --weather=noite`, depois abrir os quadros. Conferir de perto, não só "rodou".
- **Verificação Godot**: `python3 .agents/skills/godot/scripts/smell_check.py scripts scenes` (0 achados).
- **Commit** no clone com `user.name "José Almeida"` / `josefralmeidaads@users.noreply.github.com`, push com `-c push.negotiate=true`.
- **Prévia com freada e nitro**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/p/f.png --fixed-fps 60 --quit-after 1300 -s res://tools/preview_drive.gd -- --car=azul --weather=escuro`.
- **Rever o original no emulador** (só comportamento; a REA **não** aceita 65816, só 6502): `pip install stable-retro numpy pillow`, copiar `tools/analise-original/{emu,vis,vis2,race}.py` para uma pasta à parte e rodar com `TG_ROM=<rom anexada>` (`new_race`, depois `E.step([...])` e `E.screen()`).
- **Atualizar o PC do usuário** (pasta `C:\Users\Jose\Documents\TOP_RACER`, git local **sem credenciais** no ambiente do Claude): `git bundle create <saída>.bundle <commit_antigo>..main` → `device_commit_files` para a **raiz** da pasta (não dá para gravar em `.git`) → no `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. Para o git não deixar `.lock`, pedir **uma vez por sessão** a permissão de apagar na pasta (`device_request_delete_permission`). O usuário também pode só rodar `git pull` no PowerShell.
- **Referência do original**: só **composição** (proporções, escala, densidade), nunca pixels/cores/sprites (ADR-0002/0006; recusado com explicação ao usuário). Emulação: `pip install stable-retro numpy pillow`, scripts de `tools/analise-original/` com `TG_ROM` apontando para a ROM que o usuário anexar. A REA/Ghidra **não lê** o 65816 do SNES.

## Lições do dia (evitar repetir)

- Arte em blocos 2×2 e grão no chão ficaram **pixelados demais**; o equilíbrio aprovado é traço 1× com contorno fino, chão liso com listras de dois tons (2,5 m) e zebra fina (8%).
- Sprite reduzido por amostragem nearest **distorce**: usar os tamanhos prontos (`SpriteSizes`) em 1:1.
- O facho dos faróis precisa começar **acima do teto do carro**; se pegar o sprite, a troca de paleta "acende" metade do carro à noite.
- `@export var sheet` precisa de setter: trocar a folha depois do `_ready` não redesenhava (todo clipe saía com o vermelho). Teste checa a textura, não só o caminho.
- Pontilhado (Bayer) espalhado na lataria granula: usar faixas sólidas de tom.
- Partículas só com cores da paleta: `color_initial_ramp` com gradiente **constante** (sorteia uma cor, não mistura) e textura branca (`puff.png`) tingida.
- Dois efeitos que leem a tela (calor + troca de paleta) precisam de `BackBufferCopy` entre eles.
- Um material de shader numa cena instanciada duas vezes é **compartilhado** sem `resource_local_to_scene`.
- Duas cores com o mesmo RGB quebram a troca de paleta (teste garante cores únicas).

## Prompt de retomada (cole na nova sessão)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER e siga-os. Responda sempre em português do Brasil.
Você tem permissão total de git neste projeto (commit, push, branch, merge, pull) e eu
autorizo baixar o Godot 4.7.2 Linux. Clone o repo, rode os testes GUT headless e confirme
que os 120 passam. Depois faça o ticket .scratch/mundo-vivo/issues/08 (luzes do carro por
ambiente, reflexo do nitro embaixo de cada chama, faróis em escuro/noite/tempestade/túnel)
com TDD, simule todos os carros e climas, me mande prévias em vídeo e imagens, e então
code-review, tickets done, commit, push e atualize minha pasta local pelo bundle.
```

## Na máquina do usuário (Windows), se for trabalhar localmente

- Pasta: `C:\Users\Jose\Documents\TOP_RACER`; `git pull` atualiza (no PowerShell do usuário, que tem as credenciais). Rodar o jogo: `. .\tools\godot-path.ps1; & $GodotBin --path .` (F2 troca o clima).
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
