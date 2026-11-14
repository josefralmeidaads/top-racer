# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

Atualizado em 2026-11-14, 12h (ticket mundo-vivo/08 feito e ajustado; pneu em movimento como o original; vídeo de revisão completo). **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Onde paramos

- **Fatia vertical** (`.scratch/fatia-vertical/`): 01–04 e **06 `done`** (code-review em dois eixos feito em 2026-11-14). Do **14**, os 4 carros estão prontos; faltam tamanhos menores para rivais, checagem de âncora no `--verify`, cena de pit e fonte do HUD.
- **Mundo vivo** (`.scratch/mundo-vivo/`): **08 `done`**. 05 (túneis) tem só a luz; falta o desenho do túnel.
- **Carros** (`tools/art/car_model.gd` + `car_art.gd`): modelo 3D simples renderizado em pixel art por script. Folha `assets/sprites/cars/<id>_rear.png` e `resources/cars/<id>.tres` (`CarSheet`). 4 modelos: **vermelho** cunha (2 pares de escapes), **branco** GT, **roxo** muscle (4 escapes no meio), **azul** targa (1 escape). `--car=<id>` (desconhecido → carro de referência). Detalhes em `assets/sprites/README.md`.
- **Luzes (ticket 08):** farol em **escuro, noite, tempestade e túnel** (apagado no dia, chuva e gelo — confirmado pelo usuário); lanternas em escuro, noite, chuva, tempestade e túnel (usuário aprovou como estão); **um reflexo do nitro embaixo de cada chama** (`NitroGlowLeft/Right`), como no azul. A chama sai do escape mais à esquerda e do mais à direita.
- **Túnel:** `SegmentData.tunnel` (flag), `TrackData.mark_tunnel/is_tunnel_at`. `race.gd` põe `resources/weather/tunel.tres` na metade cuja câmera está no túnel (farol, lanternas, nitro no asfalto, sem chuva); o simulador mantém o asfalto do clima. Prévia: `-- --tunnel=110:150`. Las Vegas não tem túnel.
- **Ajustes de 2026-11-14 (depois da prévia):** escuro e noite ficam iguais (usuário quis tudo ligado nas duas); o **nitro não acende o halo** da lanterna (só freada e luzes do ambiente); carros de **4 escapes** (vermelho, roxo) soltam uma **chama maior no meio de cada par** com reflexo maior (`CarSheet.paired_exhausts`, `nitro_flame_wide`, `nitro_glow_wide`).
- **Postes** acesos (lâmpada e luz no chão) sempre que o farol acende: noite, escuro, tempestade e túnel. Não apagam mais com o carro andando (antes, 1 px de pé coberto pela pista apagava a luz; `RoadView.lamp_hidden_px`).
- **Pneu em movimento:** 3 fases com linhas claras (`tread_line`) que descem pelo pneu, ritmo do original medido no emulador (0,28 troca/s por km/h, teto 50/s, nunca mais de uma por quadro). Números em `docs/referencia/analise-top-gear.md` §5.1.
- **Cores do que sai dos pneus** seguem o clima (`car_map` parte do `palette_map`; rampas do carro e placa com tom próprio).
- **Testes:** 138 GUT passando; `smell_check` 0; arte com determinismo, paleta (92 cores) e emenda verificados.
- **Prévias entregues:** `previa_luzes_ticket08.mp4`, `luzes_*.png` e o **vídeo de revisão sincronizado** `revisao_sincronizada.mp4` (grade 7 cenários × 4 carros no mesmo quadro, normal e câmera lenta) e o `revisao_completa_efeitos.mp4` (4 carros × 6 climas + chão de grama, cada um com arrancada, freada, nitro, fora da pista com batidas, volta ao asfalto e túnel). Roteiro: `tools/preview_review.gd`.

## Próximo passo

1. **Ticket 05 da fatia** (combustível e pane seca): `CarSpec.fuel_per_s_fast` já existe, mas a unidade/valor (180) parece errada — revisar no TDD.
2. Pendências do code-review (julgamento, não bloqueiam): `_single_pipe` deduzido por coordenada (podia ser campo da `CarSheet`, como `paired_exhausts`); `race.gd` virando orquestrador gordo (`_follow_car`); linha 1 não usada em `_car_maps_texture`.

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
- **Prévia com freada e nitro**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/p/f.png --fixed-fps 60 --quit-after 1160 -s res://tools/preview_drive.gd -- --car=azul --weather=escuro` (nitros nos quadros 520 e 900; com `--tunnel=110:150` o segundo nitro e a última freada caem dentro do túnel). ~30 s por clipe; a máquina da nuvem tem 2 núcleos (rodar 2 em paralelo). Num `xargs`, não passe argumento vazio (`''`): ele some e embaralha os outros.
- **Vídeo de revisão completo**: `tools/preview_review.gd` (`--fixed-fps 60 --quit-after 1260`, `--tunnel=70:125`, `--ground=grass` para simular grama). Linha do tempo no cabeçalho do script.
- **Rever o original no emulador** (só comportamento; a REA **não** aceita 65816, só 6502): `pip install stable-retro numpy pillow`, copiar `tools/analise-original/{emu,vis,vis2,race}.py` para uma pasta à parte e rodar com `TG_ROM=<rom anexada>` (`new_race`, depois `campaign.wait_go(E)` para esperar a largada, depois `E.step(['X',...])` acelera e `E.screen()`; velocidade em `0x1E5A` ≈ km/h × 38). Rodar com `PYTHONPATH=<pasta dos scripts>`.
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
- Testes de cena que mexem no nitro precisam do botão (`Input.action_press("nitro")`): o simulador é dono do `CarState` e sobrescreve `nitro_active`. Já `track_z_m` pode ser posto à mão (o simulador anda a partir dele).
- Um efeito de luz novo num clima precisa de `lit_map` diferente do `palette_map` (no `escuro` o `lit_map` era igual à noite: farol ligado não mostraria nada). O teste compara a luminância.

## Prompt de retomada (cole na nova sessão)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER e siga-os. Responda sempre em português do Brasil.
Você tem permissão total de git neste projeto (commit, push, branch, merge, pull) e eu
autorizo baixar o Godot 4.7.2 Linux. Clone o repo, rode os testes GUT headless e confirme
que os 138 passam. Depois faça o ticket 05 da fatia vertical (combustível e pane seca) com
TDD, simule, me mande prévias, e então code-review, ticket done, commit, push e atualize
minha pasta local pelo bundle.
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
