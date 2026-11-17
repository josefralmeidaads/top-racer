# TOP_RACER

Jogo de corrida 2D em pixel art, feito em **Godot 4.7.2** (GDScript, renderer Compatibility).

## Projeto

- Resolução interna 256x224 (estilo SNES), janela 1024x896, escala inteira, filtro nearest, snap de pixel.
- Cena inicial: `res://scenes/main.tscn`. Código em `scripts/`, cenas em `scenes/`, arte/som em `assets/`, testes em `tests/`.
- Ações de input (Project Settings > Input Map): `accelerate`, `brake`, `steer_left`, `steer_right`, `nitro`, `gear_up` (E / R1), `gear_down` (Q / L1), `pause`, `weather_next` (F2, prévia de clima), `track_next` (F3, prévia de pista), `month_next` (F4, prévia do mês do refletor do Cristo; criada em código por `RaceScene.ensure_month_action`), `car_next` (F5, troca o carro e recomeça a corrida; criada em código por `RaceScene.ensure_car_action`). Use sempre as ações, nunca teclas fixas.
- Rodar o Godot pela linha de comando (PowerShell, na raiz):
  - `. .\tools\godot-path.ps1` define `$GodotBin`
  - `& $GodotBin --headless --path . --quit` checa o projeto sem janela
  - `& $GodotBin --path .` roda o jogo
- No WSL (Linux, VS Code local), em `~/top-racer`: `bash tools/wsl/testar.sh` (testes GUT + smell_check), `godot --path .` (jogo), `bash tools/wsl/clipe.sh` (clipe), `bash tools/wsl/copiar-previa.sh` (prévias para a pasta do Windows), `bash tools/wsl/atualizar-windows.sh` (pasta do Windows, só `--ff-only`). Guia: `docs/ambiente-wsl.md`.
- `tools/` tem `.gdignore`: o Godot não importa nada dali.

## Ferramentas locais

- Ghidra 12.2 em `tools/ghidra_12.2_PUBLIC` (usa o JDK 25 portátil em `tools/jdk-25.0.5+8`), ligado à REA por `GHIDRA_INSTALL_DIR`.
- `Top_Gear_(USA).sfc` é só referência de gameplay; não copiar código nem assets da ROM para o jogo.

## Referência do jogo original (privado, educacional)

- Análise completa com números medidos: `docs/referencia/analise-top-gear.md`.
- Capturas locais (vídeos, imagens, telemetria): `referencia/original/`. Ficam fora do git e **nunca** entram no jogo (ADR-0002).
- Decisões: `docs/adr/`. Sessão grill-me: `docs/grill-me/`. Vocabulário: `GLOSSARY.md`.
- Trabalho atual: `.scratch/fatia-vertical/` (spec + tickets).

## Decisões fechadas (grill-me 2026-11-13)

- Tela **sempre dividida** como o original: jogador em cima, rival embaixo, 256×112 cada (ADR-0005).
- Arte **gerada por script GDScript** headless e determinística, no modelo de `scanline-racer/tools/art`, com retoque no Pixelorama (ADR-0006).
- Música no **Furnace** → OGG em loop, com placeholders por script até lá (ADR-0007).
- Cidades, países, distâncias e voltas **iguais ao original**; traçados recriados por nós (ADR-0002, nota).
- Para retomar o trabalho, comece por `HANDOFF.md` (estado, comandos e prompt de retomada). Plano consolidado em `docs/PLANO_MESTRE.md`.
- Arte do deserto e climas (troca de paleta): ver `assets/sprites/README.md`. Prévia de clima: F2 no jogo.

## Fluxo de trabalho

1. `grill-me` para decidir → 2. `to-spec` → 3. `to-tickets` → 4. `implement` de cada ticket desbloqueado, com `tdd` (vermelho → verde → refatorar) → 5. `code-review` → commit por ticket, com status do ticket `done`.
6. **Regra fixa de fim de etapa** (pedido do usuário, 2026-11-14, ampliada em 2026-11-17; vale sem ele pedir): ao terminar **qualquer** etapa, pedido, correção, polimento, ticket ou afins, sempre, nesta ordem:
   0. **Pixel art sempre com as skills** (pedido do usuário, 2026-11-17): todo desenho novo ou mudado carrega a skill `pixel-art-studio` antes de desenhar, segue as regras dela, passa pelo `quality_check.py` e pelo agente `pixel-art-reviewer` antes de ir ao usuário (nota e veredito na resposta).
   1. **Vídeos como evidência**: gravar o que mudou (jogo: `bash tools/wsl/clipe.sh`; original: emulador em `tools/analise-original/`), abrir quadros para conferir, copiar com `bash tools/wsl/copiar-previa.sh <arq> <subpasta>` e **mostrar o caminho no Windows** (`C:\Users\Jose\Documents\TOP_RACER\previas\...`) na resposta. Sem mudança visual, dizer que não há vídeo e por quê.
   2. **Testes** (`bash tools/wsl/testar.sh`) quando houver código do jogo.
   3. **Commit e push** na `main` (nunca na `experiment/high-fidelity-pixel-art`).
   4. **Agentes**: se houver agente/tarefa em segundo plano rodando, parar (deixando o trabalho num ponto seguro: terminado e commitado, ou desfeito, nunca pela metade) e registrar no `HANDOFF.md`, em "Agentes em execução", o que fazia, o prompt e o que falta, para a outra conta **reiniciar** e continuar de onde parou.
   5. **`HANDOFF.md`** atualizado (estado, próximo passo, vídeos, permissões, agentes) para continuar de outra conta poupando tokens, exatamente de onde parou.
   6. **Pasta do Windows** atualizada (`bash tools/wsl/atualizar-windows.sh`; na nuvem, pelo bundle).
   7. **Prompt de retomada** do `HANDOFF.md` impresso no fim da resposta, num bloco de copiar e colar.
   Análise do original como na nuvem: comportamento pelo **emulador**, código da ROM pelo **Ghidra** com a extensão `ghidra-snes` (`tools/analise-original/ghidra/`), arquivo/executáveis pela **REA**. Permissão total nesta máquina, no WSL e no git (inclusive `git pull`) para instalar ou corrigir o que faltar.

## Notas sobre as skills

- `pseudo3d-road` (skill do projeto) é o guia do render da pista.
- `godot-genre-racing` foi escrita para 3D (`VehicleBody3D`). Aqui a pista é **pseudo-3D em 2D**: aproveite só o gerenciador de corrida, voltas/checkpoints, IA/rubber-band, slipstream e HUD.
- `godot-testing`: use GUT; os testes rodam headless contra o simulador de corrida (ADR-0004).
- Instaladas em 2026-11-15 (pedido do usuário, via find-skills), em `.agents/skills/` e `.claude/skills/`:
  - `pixel-art-studio` (AnastasiyaW/codex-claude-code-config, MIT) + agente `.claude/agents/pixel-art-reviewer.md`: usar para **desenhar e polir em alta fidelidade** (pedido do usuário): técnicas dela (camadas, rampas com giro de matiz, AA seletivo, sem pixel solto, nunca pillow-shading), o rubric (`references/05-quality-rubric.md`), o `quality_check.py` e o revisor para conferir. A arte continua gerada pelos nossos painters GDScript (ADR-0006), com a nossa paleta de 92 cores; não usar as paletas nem o gerador Python dela no jogo. Plano de polimento: `HANDOFF.md`, "Próximo passo".
  - `game-feel` (gamedev-skills/awesome-gamedev-agent-skills, Apache-2.0): juice da jogabilidade (tremida de câmera por trauma, hit-stop, easing). Adaptar ao pseudo-3D: a câmera é a `RoadCamera`, e toda regra de jogo continua no simulador puro (ADR-0004).
  - `godot-ui-control` e `godot-shaders` (mesmo repositório, Apache-2.0): HUD/Control/Theme e shaders do Godot 4.7.
- `rfxgen`: efeitos sonoros retrô próprios. `layer-pixel-art`: usar **só as regras** (grade, paleta, sem anti-aliasing); o serviço pago do Layer não é usado (ADR-0006).

## Agent skills

### Issue tracker

Issues and specs are tracked as local markdown files under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
