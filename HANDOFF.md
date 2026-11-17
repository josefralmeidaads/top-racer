# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

> **Idioma: responder SEMPRE em português do Brasil (pt-BR)** — mensagens, perguntas, resumos, commits e documentos (pedido do usuário, reforçado em 2026-11-16).

**2026-11-17 — ambiente local pronto (pedido do usuário):** o mesmo fluxo da nuvem agora roda no PC dele, no **VS Code + Claude Code pelo WSL** (Ubuntu), no clone `~/top-racer`: `tools/wsl/setup.sh` (Godot 4.7.2 Linux, xvfb, ffmpeg, venv do emulador, git; `--rea` = Node/JDK/Ghidra), `tools/wsl/testar.sh` (389 GUT + smell_check), `tools/wsl/clipe.sh`, `tools/wsl/copiar-previa.sh` (→ `previas\`), `tools/wsl/atualizar-windows.sh` (pasta do Windows só `--ff-only`, no lugar do bundle), `.vscode/` (extensões e tarefas). Guia: `docs/ambiente-wsl.md`. Testado num Ubuntu 24.04: setup ok, 389 testes, clipe gravado. Faltam só os passos que dependem do PC dele (instalar o WSL, `git.exe`/credenciais, ROM, janela pelo WSLg). **Primeira vez no PC:** cole o prompt **"0. Primeira vez no Windows"** (abaixo) no Claude Code do VS Code aberto em `C:\Users\Jose\Documents\TOP_RACER`: ele faz o `git pull`, roda `tools/wsl/primeira-vez.ps1` (extensões do VS Code, pacotes do Ubuntu como root sem senha, clone `~/top-racer`, setup, 389 testes, abre o VS Code no WSL) e testa clipe, prévias, emulador e a atualização da pasta do Windows. Depois, no dia a dia, use o **prompt de retomada local**; o da nuvem continua valendo.

**2026-11-17 — 08a, correções da luz (pedido do usuário, analisado quadro a quadro):** a luz no chão das luminárias segue as linhas do chão (como os postes) e sai suave pela borda de baixo; áreas de 10 m que encostam entre luminárias; feixe em névoa xadrez só com a lente na tela; luz das luminárias por cima do farol; halo forte (2,5–4 px); **sem pisca-pisca** (salto médio de brilho por quadro 12,5 → 2,7; fora do túnel 1,3); **túnel seco: sem spray de água na chuva/tempestade dentro dele**. Postes intocados. 415 testes. **Comparações skill × script (às cegas, `pixel-art-reviewer`):** guarda-sol 32 px: script 84 × skill 58; luminária 24×12 com halo: **skill 79** × script 68; **teste pesado** (Baía de Guanabara ao entardecer, 320×180, livres da regra do projeto): **skill 73** (Endesga 64) × script 64 (paleta do jogo). Leitura: para cena grande e cores, a paleta mais rica e o desenho pensado primeiro (skill) rendem mais; para objetos paramétricos em vários tamanhos e climas, o script continua necessário (ADR-0006). Imagens: `previas\pistas\teste_pesado_skill_x_script.png`, `luminaria_skill_x_script.png`, `comparacao_skill_x_script_guarda_sol.png`. Ainda não aplicado ao jogo: a luminária desenhada pela skill (o jogo usa polígonos + o halo do shader) e uma paleta maior (épico em `.scratch/polimento-final/backlog.md`) — decidir com o usuário.

**2026-11-17 — pistas/08a: túnel do Rio desenhado (commits `4652ef9` regras, `6bf4c48` túnel; 413 testes):** `TunnelShape` + `TunnelRenderer` desenham paredes (rodapé, azulejo com fiadas, friso verde, concreto), teto chanfrado com luminárias e a boca na encosta (morro de granito com mata em bolotas, muros com juntas, moldura); dentro do túnel o céu e o Cristo somem; objetos/carros depois de uma boca só aparecem pelo vão; a boca atrás da crista aparece por cima dela. Pedidos do usuário atendidos: feixe quente inteiro da lente ao chão com luz no piso e halo (postes intocados); pela saída o lado de fora fica com a luz do clima da pista (janela no shader, `RoadView.set_weather(luz, clima_de_fora)`). Revisor de pixel art: boca 84, interior 82 (PASS); code-review de padrões e de spec aplicados. Prévia: `tools/preview_tunnel.gd -- --track=rio --autopilot [--weather=x] [--before=220]`. **Teste skill × script (guarda-sol, às cegas):** script 84 × skill (JSON pixel a pixel) 58 — `previas\pistas\comparacao_skill_x_script_guarda_sol.png`. **find-skills:** nenhuma skill melhor que a nossa; a única que vale testar é `omer-metin/pixel-art-sprites` (3,3 mil instalações, só técnica), não instalada. Regra nova: pixel art sempre com a skill + `quality_check.py` + `pixel-art-reviewer` (CLAUDE.md 6.0); prévias abertas no VS Code com `bash tools/wsl/mostrar.sh <arq>... <subpasta>`.

**2026-11-17 — regra fixa de fim de etapa (pedido do usuário):** gravada em `CLAUDE.md` ("Fluxo de trabalho", item 6) e neste arquivo ("Permissões", itens 6 e 7, e a seção nova "Agentes em execução"): vídeos como evidência com o caminho no Windows, testes, commit e push, agentes parados e registrados para reiniciar, HANDOFF, pasta do Windows e prompt de retomada, **sempre, sem ele pedir**. Os dois prompts de retomada (local WSL, o mais recente e principal; e nuvem) foram atualizados com isso.

**2026-11-17 — teste completo local do original (pedido do usuário):** emulador (`catalog.py 0 1`, Las Vegas, 14,6 s, volta do rival 23,0 s = tabela; vídeo em `previas\teste\original_t00_las_vegas.mp4`), REA (entropia/hash = análise) e **Ghidra direto com a extensão `ghidra-snes`** (agora instalada no WSL pelo `setup.sh --rea`, copiada da pasta do Windows). Scripts da semeadura recriados e versionados em `tools/analise-original/ghidra/` (o `Seed2.java` da nuvem não estava no repo): 7.473 instruções, 47 funções, DMA em `FUN_80c230`/`FUN_8fa21a`, HDMA em `FUN_80b631`, igual à nuvem. `TG_ROM` agora prefere `~/top-racer/Top_Gear_(USA).sfc` (raiz do clone, no `.gitignore`). Recomendação registrada: código da ROM → Ghidra direto; comportamento → emulador; arquivo/executáveis comuns → REA. O `REA_GHIDRA_CHECKPOINT_DIR` no MCP faz a REA recusar `raw-binary`; como a ROM vai pelo Ghidra direto, ficou ligado.

**2026-11-17 — REA no WSL funcionando (pedido do usuário):** `rea doctor` saudável, com o Ghidra disponível. O `setup.sh --rea` instalava o `openjdk-21`, mas a REA exige JDK 25+; agora ele baixa o Temurin 25.0.5+8 portátil para `~/.local/opt` (sha256 conferido, sem root), grava o `JAVA_HOME` em `~/.config/top-racer/env` e instala o `rea` global. Os registros feitos pelo `npx` (Claude Code, VS Code, Copilot CLI) apontavam para o cache do npm e foram trocados pelo `rea` global, com `JAVA_HOME` e `REA_GHIDRA_CHECKPOINT_DIR` (`~/.local/share/rea/ghidra-checkpoints`, modo 700: anotações do Ghidra persistem entre sessões) no env do MCP. O passo de registro não pede mais nada interativo: `rea setup --client claude_code --client vscode --client copilot_cli --yes`.

**2026-11-17 — rodado no PC do usuário (Windows 10, Ubuntu no WSL, usuário `jose`): tudo ok.** `primeira-vez.ps1 -Rea` completo (extensões, pacotes, clone `~/top-racer`, Godot 4.7.2, stable-retro, Node 24.22.1, JDK 21, Ghidra 12.2 em `~/.local/opt/ghidra_12.2_PUBLIC`, 389 testes, VS Code aberto no WSL); clipe `previas\teste\teste_rio_noite.mp4` conferido; `emu.py` criou `st_menu.bin`/`st_opts_ready.bin` e `check_options.png` (tela OPTIONS ok); `git fetch` com as credenciais do Windows e `atualizar-windows.sh` ok. Corrigido nos scripts: o `credential.helper` era gravado entre aspas (`"/mnt/c/Program Files/..."`) e o git o lia como `git credential-"..."` (clone pelo GitHub falhava); agora vai com o espaço escapado (`Program\ Files`) e o valor antigo é refeito. O `nvm.sh`, carregado dentro do repo, lia o `.nvmrc`, tentava `nvm use` antes da instalação e saía com 3, e o `set -e` encerrava o setup calado; agora `--no-use`, sem `set -eu` nesse trecho, e falha do Node vira aviso. Falta só o passo interativo `npx -y rea-agents@latest setup`. As mudanças do import do Godot em `project.godot` e nos 3 `hud_small_*.png.import` aparecem nas duas pastas e **não** foram commitadas (são mudanças locais do usuário); o `.vscode/settings.json` da pasta do Windows ganhou o caminho do Godot do Windows (godot-tools), também local. Os erros de LSP vindos de `.agents/skills/godot-genre-racing/scripts/` no editor do Godot são só exemplos 3D da skill, inofensivos.

Atualizado em 2026-11-16, 18h (sessão em andamento). **Ticket 07 `done`** com a etapa **07h** (referências de pixel art do usuário): Cristo de 14 px como monumento no cume em agulha do **Corcovado de granito rosado com mata em bolotas**, Pão de Açúcar no mesmo granito, Cristo aceso com a mesma silhueta do apagado (luz do pé como refletor, auréola na cabeça, base sem brilho), prédios/morros/mar/bondinho iluminados à noite e na tempestade; e a etapa **07i**: **bondinhos do Pão de Açúcar andando** (Praia Vermelha → Urca → Pão, dois por trecho, sobem e descem e param nas estações; `CablewayView`). Vídeos `previas\pistas\pistas07i_*` (volta completa do Rio nos 6 climas, Pão ampliado, cores do Cristo) e `pistas07h_*` **aguardando a aprovação do usuário antes de seguir para o 08**. **Próximo: 08 (pit e túnel desenhado com luz no teto), depois 09 (revisão) e 10 (menu do mês).** **Tickets 04 (traçado), 05 (fundo em panorama com Cristo e Pão de Açúcar) e 06 (calçadão de ondas, areia e objetos do Rio) `done`**: vídeos `previas\pistas\pistas04_*`, `pistas05_*` e `pistas06_*` aguardando o OK (o usuário já elogiou o fundo e a tarde). Ticket 07: etapas 07a–07h feitas (**Cristo com refletor na cor do mês: `--month=N` e F4**; **pista lisa jogando: render interpolado entre os passos do simulador e curva ancorada na câmera**, comparado com o original no emulador; **F3 troca a pista no jogo**, **zebra sem tremer nas curvas**, halo **na lente** em todos os tamanhos, poste da esquerda espelhado com a luminária para a pista, coqueiros pendendo para a pista, postes e placas sem empilhar, 32 postes acesos, lâmpada com halo só com o poste visível, **luz no chão em perspectiva embaixo da luminária**, conferido nas duas pistas em todos os climas com luz). HUD em alta fidelidade **aprovado**. **Grill-me das pistas novas concluído** (`docs/grill-me/sessao-02-pistas-novas.md`): spec `.scratch/pistas/spec.md` e tickets `.scratch/pistas/issues/01–08` (base de várias pistas → tarde → chuva com respingos → Rio: traçado, fundo com Cristo e Pão de Açúcar, chão e objetos, noite, pit e túnel). **Ticket 01 das pistas `done`** (base de várias pistas: `TrackDef`, `TrackCatalog`, `resources/tracks/las_vegas.tres`, `--track=`, F3). **Ticket 02 (clima tarde) `done`**; a sombra foi refeita a pedido do usuário (deita vindo para a câmera, fora da pista, sem tremer): vídeos `previas\pistas\pistas02_sombra_*.mp4` aguardando aprovação. **Ticket 03 (chuva com respingos em coroa, tempestade mais densa, spray do pelotão, e — a pedido do usuário — o mesmo spray no seu carro e no rival) `done`**, vídeos `previas\pistas\pistas03_*.mp4` aguardando aprovação. Rodada 2 do polimento ainda sem avaliação. **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Permissões (dadas pelo usuário, valem em qualquer conta/sessão)

Permissão **total**, sem perguntar (reconfirmada em 2026-11-15 e 2026-11-16: "eu dou permissão total para usar qualquer coisa"), nesta máquina e no git: git (commit, push, branch, merge, fetch, **pull**); baixar e instalar o que precisar (Godot 4.7.2 Linux, pip, ffmpeg, JDK, Ghidra etc.); usar REA, Ghidra e o emulador; apagar arquivos na pasta `C:\Users\Jose\Documents\TOP_RACER`; usar as skills do projeto (`.claude/skills/`, inclusive as novas: pixel-art-studio, game-feel, godot-ui-control, godot-shaders, e o agente pixel-art-reviewer). Em 2026-11-17 o usuário reforçou: **permissão total nesta máquina, no WSL e no git, inclusive `git pull`**, para instalar ou corrigir o que faltar. No **WSL** do usuário (VS Code local) a permissão é a mesma: `apt`/`sudo`, `~/top-racer`, `git push`, e apagar `.lock` sobrando na pasta do Windows (o `atualizar-windows.sh` faz isso só sem git rodando). Responder sempre em **português do Brasil**. Poupar tokens: ler só o necessário (este arquivo, `CLAUDE.md`, o ticket da vez).

**Começo rápido (sem bugs de git, poupando tokens):**
**Local (VS Code + Claude Code no WSL; `pwd` = `~/top-racer`)** — pule os itens 1–4 abaixo e use: `git checkout main && git pull --ff-only` → `bash tools/wsl/testar.sh` (389) → trabalho → clipes com `bash tools/wsl/clipe.sh` e `bash tools/wsl/copiar-previa.sh <arq> pistas` → commit + `git push origin HEAD:main` → `bash tools/wsl/atualizar-windows.sh`. Faltou algo (Godot, venv, git): `bash tools/wsl/setup.sh`. Detalhes: `docs/ambiente-wsl.md`.

**Nuvem:**
0. Branch: trabalhar **só na `main`**. A `experiment/high-fidelity-pixel-art` fica intacta (não alterar nem fazer merge). A pasta local pode estar nela: `git checkout main` antes de atualizar (sem apagar não versionados).
1. Nuvem: `add_repo` (owner `josefralmeidaads`, repo `top-racer`, acesso **push**) → `git clone --depth 1 https://github.com/josefralmeidaads/top-racer /home/claude/top-racer` (timeout longo) → `register_repo_root`. **Não** ler o repo inteiro: só este arquivo, `CLAUDE.md` e o ticket da vez.
2. Godot: `curl -sSL -o g.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip && unzip g.zip && ln -sf $PWD/Godot_v4.7.2-stable_linux.x86_64 /usr/local/bin/godot`; depois `godot --headless --path . --import` e `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit` (389 testes).
3. Pasta do usuário (antes de qualquer git lá): `device_request_delete_permission` **uma vez** em `C:\Users\Jose\Documents\TOP_RACER` (sem isso o git deixa `.lock` e quebra). Conferir com `device_bash`: `cd $HOME/mnt/TOP_RACER && git status --short && ls .git/*.lock` (nada = ok).
4. Ao fim de cada ticket: commit (`user.name "José Almeida"`, `josefralmeidaads@users.noreply.github.com`) → `git -c push.negotiate=true push origin HEAD:main` → `git bundle create /mnt/user-data/outputs/x.bundle <commit_antigo>..main` → `device_commit_files` para a raiz da pasta → `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. (A pasta local não tem credenciais do GitHub: `git pull` lá só no PowerShell do usuário; pelo Claude, use o bundle.) Depois de todo merge, conferir e limpar `.lock` sobrando (o git às vezes deixa `.git/gc.log.lock` ao rodar a limpeza automática): `rm -f $HOME/mnt/TOP_RACER/.git/*.lock && git status -sb` (com a permissão de apagar).
5. Se a pasta tiver mudanças locais do usuário, **não** sobrescrever: avisar e só fazer `--ff-only`.
6. **Regra fixa de fim de etapa** (pedido do usuário, 2026-11-14, ampliada em 2026-11-17; **vale sem ele pedir**; texto completo em `CLAUDE.md`, "Fluxo de trabalho", item 6). Ao terminar **qualquer** etapa, pedido, correção, polimento ou ticket: (1) **vídeos como evidência**, com quadros conferidos e o **caminho no Windows** (`previas\...`) na resposta; (2) testes; (3) commit e push na `main`; (4) agentes em segundo plano **parados num ponto seguro** (terminado e commitado, ou desfeito) e registrados em "Agentes em execução", abaixo, para a outra conta reiniciar; (5) este HANDOFF atualizado; (6) pasta do Windows (`atualizar-windows.sh`; nuvem: bundle); (7) o **prompt de retomada** impresso num bloco de copiar e colar.
7. **REA, Ghidra e emulador como na nuvem** (conferido localmente em 2026-11-17, mesmos números): comportamento pelo **emulador** (`tools/analise-original/`, vídeos em `previas\teste\` ou `referencia\original\videos\`); código 65816 da ROM pelo **Ghidra** com a extensão `ghidra-snes` (`tools/analise-original/ghidra/`, comando no README de lá); arquivo e executáveis comuns pela **REA** (MCP `rea`).

## Agentes em execução (reiniciar na outra conta)

Nenhum em 2026-11-17. Formato quando houver: `- <nome/tipo> — o que fazia; prompt resumido; ponto seguro em que parou (commit); o que falta`. A sessão nova confere `git status` (nada pela metade) e reinicia cada agente listado do ponto registrado, antes de seguir o "Próximo passo".

## Onde paramos (tudo `done`, commitado e enviado)

- **Fatia vertical** (`.scratch/fatia-vertical/`): 01–10 `done`. 10 (2026-11-15): **HUD completo** por metade (`scenes/hud.tscn`, `scripts/ui/hud.gd` + `minimap.gd` + `hud_format.gd` puro): mini-mapa com pontos, barra de rotação (12 degraus), velocidade `KM/H` (`--units=mph`), cronômetro (congela na chegada), tubo de combustível F/E (pisca < 25%), 3 garrafas de nitro, `AUTO:n`/`MANUAL:n`, posição `20º`; os avisos (3-2-1, GO!, voltas, chegada, fim) agora são do HUD (`Race.hud(0|1).banner_text()`); rótulos provisórios removidos; nome do clima só 2 s depois do F2. Fontes próprias geradas (`tools/art/make_hud_font.gd` → `assets/fonts/hud_*.fnt`, contorno no atlas, uma por cor; tema `resources/ui/hud_theme.tres`); arte do HUD em `tools/art/hud_art.gd` (`assets/sprites/hud/`), feita com as regras da skill `pixel-art-studio`. 09 (2026-11-14): voltas, cronômetro, posições, chegada e fim no simulador (`hold/go`, `lap_completed`, `car_finished`, `race_finished`); `RaceFlow` (tela de local → sobrevoo → 3-2-1 → GO! → avisos de volta → chegada → "FIM DE CORRIDA", `race_over`); tela de local com mapa (`TrackMap`); `main.tscn` com `intro = true`, `--intro` nas prévias; prévia da chegada `tools/preview_finish.gd`. 08 (2026-11-14): 20 carros no simulador (jogador em 20º, rival MAX FAGULHA em 19º ao lado, 18 pilotos IA com nomes inventados), `AiDriver` (linha com ruído, desvio, nitro em reta, pit com < 20% de tanque), rival com ritmo 1,05 e rubber-band ±4%, batida entre carros ×0,42 com empurrão; pelotão desenhado nas duas metades (tamanhos prontos `cars/<id>_far.png`, `CarSheet.far_sizes`), câmera de baixo segue o rival, pit do rival na metade de baixo; `--autopilot` agora usa o piloto da IA (`--autopilot=<x>` continua o simples); `--field=1` corre sozinho. Depois (pedido do usuário): pelotão com as **mesmas luzes do seu carro** (halo, freio, chama e reflexo do nitro, facho do farol no chão), **câmbio do rival pela dificuldade** (`TuningData.difficulty`: fácil AUTO, normal/difícil MANUAL; `--difficulty=`), **ordem de desenho como no original** (pelotão recortado pelos objetos de beira mais perto; verificado no emulador) e o AUTO agora **reduz** marcha depois de batida. Detalhes no próprio ticket. 05 (2026-11-14): `CarState.fuel`, sinal `fuel_empty`, consumo ∝ velocidade, `--fuel=<un>` na cena. 07 (2026-11-14): `CarState.pit` (ENTERING/REFUELING/LEAVING), sinais `pit_entered`/`pit_exited`, `PitScene` na metade de cima; sair antes = soltar e apertar o acelerador; prévia `tools/preview_pit.gd [--early]`. Do 14, os 4 carros prontos (faltam tamanhos para rivais, checagem de âncora no `--verify`, cena de pit, fonte do HUD).
- **Mundo vivo** (`.scratch/mundo-vivo/`): 08 `done`. 05 (túneis) tem só a luz; falta o desenho.
- **Carros**: 4 modelos (`tools/art/car_model.gd` + `car_art.gd`, folhas `cars/<id>_rear.png`, `resources/cars/<id>.tres`): **vermelho** (2 pares de escapes), **branco** (2), **roxo** (4 no meio), **azul** (1). `--car=<id>`.
- **Regras de luz acordadas com o usuário (não mudar sem ele pedir):**
  - Farol: escuro, noite, tempestade, túnel. Apagado: dia, chuva, gelo.
  - Lanternas (lente acesa + halo fraco): escuro, noite, chuva, tempestade, túnel, **gelo à noite**; gelo de dia apagadas (pedido do usuário, 2026-11-14).
  - **Freada**: lente vermelho forte + **halo forte**, sempre (de dia também).
  - **Nitro não acende as lanternas** em nenhum momento (nem lente, nem halo).
  - Poste à esquerda da pista: sempre o espelho (`left_variants`), luminária e luz viradas para a pista (pedido do usuário, 2026-11-16). Postes e placas não se empilham (`TrackBuilder.clear_of_tall`).
  - Lâmpada acesa com halo (miolo LAMP, borda pontilhada) onde a luz dos postes acende, **só com o poste ≥ 28 px na tela**, centrado na lente achada na textura (`RoadView.lens_center`; 2026-11-16). Luz no chão: círculo em perspectiva de 4,5 m × 4 m embaixo da luminária, facho saindo da lâmpada; não pode cortar em faixa (pedido do usuário). Túnel do Rio: sem postes, luzes no teto (ticket 08).
  - Postes acesos (lâmpada + luz no chão) onde o farol acende: noite, escuro, tempestade, túnel; não apagam com o carro andando (`RoadView.lamp_hidden_px`).
  - Escuro e noite iguais (decisão do usuário).
  - Nitro: um reflexo embaixo de cada chama; 4 escapes = chama maior no meio de cada par + reflexo maior (`CarSheet.paired_exhausts`, `nitro_flame_wide`, `nitro_glow_wide`); 2 e 1 escape como estão.
- **Proporção do pneu** (2026-11-14, pedido do usuário): base da carroceria `sill_y = 5.5` (era 7); para-choque, difusor, escapes e ponto da chama relativos a ela. Pneu à mostra 19–21% da altura (original ~13%, medido no emulador); `tests/unit/test_car_art.gd`. Comparação: `carros_antes_agora.png`.
- **Pit**: carro visto de cima = mesmo modelo 3D do carro (`render_top`, CarSheet `top_*`); coreografia `PitCrew` com 4 pneus, mangueira em curva e troca de garrafa; **nitro recarrega no pit** (3 garrafas por corrida desde 2026-11-17; o carro espera a troca, mesa com cheias/vazias); o pit acompanha o clima (postes, farol, chuva, neve, marcas e cravos). Clima novo `gelo_noite`. Último polimento: carros de cima com faróis, lanternas, vincos, frestas, tampa do combustível e grelhas; tanque do box com visor que esvazia; mangueira com contorno/corpo/brilho que estufa em pulsos com o fluxo.
- **Pneu**: 3 fases com linhas que descem, ritmo do original (0,28 troca/s por km/h, teto 50/s) — `docs/referencia/analise-top-gear.md` §5.1.
- **Túnel**: `SegmentData.tunnel`, `TrackData.mark_tunnel`; `race.gd` põe `resources/weather/tunel.tres` na metade cuja câmera está no túnel. Prévia: `--tunnel=a:b`. Las Vegas não tem túnel.
- **Polimento rodada 1** (2026-11-15, skills `pixel-art-studio` + `game-feel`, **aprovado pelo usuário**: "ótimo polimento, tá top"): objetos de beira (`desert_props.gd`: cilindros com luz/corpo/sombra em postes e metal, cacto com gomos e cúpula ao sol + flores, barril com gomos curvos e espinhos, arbusto com tufos, poste de madeira com veios e isoladores de vidro, poste de luz com brilho especular e flange, placas com bisel e sombra dos chevrons — a da direita não espelha mais a luz —, outdoors com moldura de metal, emendas, texto com sombra e passarela com 3 refletores LAMP que acendem à noite, rochas sem pontilhado com ressaltos e rachaduras contínuas); fundo (`desert_background.gd`: cordilheira distante atrás, torres com recuo e laje ao sol, mesas com encosta ao sol/sombra, ressaltos e ravinas); carros (`car_model.gd`: encostos dos bancos vistos pelo vidro de trás, letras na placa; regras de luz intactas); game feel (`CameraShake` puro + `Camera2D` "Shake" em cada SubViewport: batida em objeto 0,6, entre carros 0,35, nitro 0,18 pelo sinal novo `RaceSimulator.nitro_started`; HUD não treme). Vídeos: `previas\polimento\`.
- **Polimento rodada 2** (2026-11-15, aguardando o OK do usuário): **chão do deserto** avermelhado (`make_desert_theme.gd`: listras `MESA_LIGHT`/`SAND_DARK`, sombra `MESA_DARK`; antes `SAND`/`SAND_DARK` "parecia praia") e objetos novos **não sólidos** `pebbles` (pedrinhas) e `dry_grass` (capim seco) espalhados a cada segmento (`LasVegasTrack.GROUND_KINDS`, `scatter_mix` próprio, semente `s + 5`: os objetos antigos não mudaram de lugar); palha rolando com arcos contínuos e luz; mesa do nitro do pit com chapa dobrada e rebites; garrafa de nitro com brilho especular. Climas conferidos (noite, chuva, gelo, tempestade). Vídeos: `previas\polimento\polimento2_*`.
- **HUD em alta fidelidade** (2026-11-16, aprovado): conta-giros em arco com degradê verde→vermelho, inércia e corte piscando; mostrador de 7 segmentos; caixa da marcha com seta de troca (manual); TEMPO e VOLTA (tempo da volta, piscando ao fechar); voltas com bandeira; combustível segmentado na borda direita; garrafas de nitro detalhadas; mini-mapa em relevo; fontes em degradê + fontes pequenas. Detalhes no adendo do ticket 10. Composição estudada no emulador (`hudcap.py`: `new_race` → `wait_go` → acelera e salva quadros; só referência, ADR-0002).
- **Clima tarde** (pistas/02, aguardando OK): `tarde.tres` (mapa `DUSK`, 8 cores `SUNSET_*`), sombras compridas (`WeatherPreset.shadow_stretch`); F2 em Las Vegas: dia, tarde, noite, escuro, chuva, tempestade, gelo, gelo à noite.
- **Sombras** (2026-11-16, revisão do usuário): `RoadsideRenderer` monta as linhas da sombra no `add()` (`shadow_rows`), recortadas fora da pista (`RoadRenderer.edge_span`, 1 px de folga); na tarde, sombra comprida para a câmera (`long_shadow_rows`, paralela à beira) com penumbra (`RoadTheme.shadow_soft_color`).
- **Rio: traçado e dados** (pistas/04, aguardando OK): `RioTrack` (`scripts/track/tracks/rio.gd`, 492 seg = 2,46 km, 6 voltas; trechos `SEAFRONT` 80–179 = reta da orla, `TUNNEL` 252–269, `PIT` 6–42; laço à direita, mar por fora à esquerda; chicane; morro de 14 m), ficha `resources/tracks/rio.tres` (dia, tarde, noite, escuro, chuva, tempestade), tema básico `resources/themes/rio.tres` (gerado por `tools/art/make_rio_theme.gd`: deserto com chão de grama; fundo e objetos ainda de Las Vegas). Combustível por pista: `TrackData.fuel_burn_scale` (Rio 1,3: vermelho ~4 voltas por tanque, branco 5,7; pit obrigatório). `--track=rio`, F3 alterna. `TrackBuilder.add_curve(..., height_m)`.
- **Rio: fundo** (pistas/05, aguardando OK): camadas em **panorama** (`Panorama`, `BackdropLayer.panorama`/`landmarks`: dão uma volta por volta da pista, marcos sempre no mesmo trecho); painter `tools/art/rio_background.gd` (`rio_clouds`, `rio_far` 512×32 com Corcovado/Cristo e Pão de Açúcar/Urca/bondinho, `rio_near` 768×24 com morros, prédios da orla e mar); colunas dos marcos tiradas do traçado (`anchors()`; mudou o traçado → regerar). Revisor PASS (84).
- **Rio: chão e objetos** (pistas/06): orla com calçadão de ondas (`Promenade`, `SegmentData.seafront`) e areia; objetos em `tools/art/rio_props.gd` (coqueiros, capim, arbusto, quiosque, guarda-sóis, posto, banca, mureta, placa azul, outdoors novos); tema do Rio só com eles. Revisor: PASS depois de 8 correções.
- **Chuva** (pistas/03): respingos em coroa de 6 quadros sem ampliar (`splash_near_sheet.png`/`splash_far_sheet.png`), `WeatherPreset.rain_density` (tempestade 1,7), spray do pelotão (`FarCarEffects.spray`, `RoadView.spray_frame`), também no carro do jogador e no rival (`PlayerCarView` nó `WaterSpray`; partículas `Spray` só no gelo).
- **Testes:** 457 GUT passando (2026-11-17); `smell_check` 0; arte: determinismo, paleta (111 cores), emenda ok.
- **Último vídeo aprovado para revisão:** `revisao_sincronizada.mp4` (grade 7 cenários × 4 carros, mesmo quadro, normal + câmera lenta). Como refazer: seção "Vídeo de revisão" abaixo.

## Skills novas (instaladas em 2026-11-15, commit `c7e0747`, pedido do usuário)

Em `.agents/skills/` e `.claude/skills/` (o Godot ignora pastas ocultas). Elas entram no Skill tool depois do `register_repo_root` (no começo rápido) e o agente `pixel-art-reviewer` entra no Agent tool. Se a sessão não listar a skill, **ler o SKILL.md direto** (`.claude/skills/<nome>/SKILL.md`).
- **pixel-art-studio** (+ agente `.claude/agents/pixel-art-reviewer.md`): usar para **desenhar e polir** (não só revisar): camadas silhueta → base → 3–4 tons → giro de matiz (sombra fria, luz quente; ≥ 30°) → AA seletivo → detalhes sem pixel solto; nunca pillow-shading. Sempre nos **nossos painters GDScript e na paleta de 92 cores** (ADR-0006). Verificar: `mkdir -p /tmp/qc && cd /tmp/qc && python3 -I <repo>/.claude/skills/pixel-art-studio/scripts/quality_check.py <png> --palette-cap 92` (pip `pillow numpy`). A heurística de pillow-shading erra em peça com contorno de UI ou com várias partes: recortar uma parte e checar sozinha.
- **game-feel**: juice (tremida de câmera por trauma, hit-stop, easing), adaptado ao pseudo-3D (`RoadCamera`; regra só no simulador, ADR-0004).
- **godot-ui-control**, **godot-shaders**: HUD/Theme e shaders do Godot 4.7.

## Próximo passo (combinado com o usuário em 2026-11-16)

**F40 do Pixel Engine (2026-11-17, ticket `.scratch/carro-f40/issues/01-f40-jogavel.md`, aguardando o OK do usuário; vídeos em `previas\carro-f40\`):** teste da API do Pixel Engine (chave em `~/.config/top-racer/env`, fora do git; créditos 100 → 34). A F40 virou um **5º carro jogável** (`--car=f40`, F5, também no pelotão), com a ficha igual à do vermelho; o vermelho do modelo 3D não mudou. Fontes geradas em `tools/art/source/` (traseira 3×3 `nb_pro`; vista de cima `nb_flash_2_1`; `f40_cima_pixel_engine_usuario_219.png` = a que o usuário gerou pelo site). `tools/art/f40_art.gd` (no `gen_sprites.gd` e `make_car_sheet.gd`, determinístico) leva o desenho a todos os estados: paleta dos carros (rampa vermelha pelo brilho), sem pixel solto, quadros 88×44 no pé do vermelho, espelho, lanternas redondas TAIL_LIGHT/BRAKE_LIGHT, linhas do pneu em 3 fases, terra no pneu sujo, escapes em 2 pares, 15 tamanhos de longe, vista de cima com 16 estados de pneus e sombra; efeitos do jogo (chama e reflexo do nitro, halo, farol, spray, poeira de gelo, terra) pelos pontos de referência de cada quadro. Revisor: traseira HOLD 74 → 79 depois de corrigir cor salmão (rampa vermelha pelo brilho), lanternas ("+" 3×3), vão transparente sob a asa e lanterna fantasma no vidro; sobram a lateral manchada da virada forte e rodas finas no reto (do desenho gerado). Nitro: os 4 escapes ficam juntos no meio → um ponto só = uma chama larga e um reflexo. **Pit:** o usuário gerou no site do Pixel Engine a vista de cima já em 60×40 (`tools/art/source/f40_cima_60x40_pixel_engine_usuario.png`, escolhida por ele) — usada sem redução. Efeito colateral a confirmar: com 5 fichas, o pelotão (`i % cars.size()`) passa a ter F40 e o rival de alguns carros muda (offset 2 em 5). Code-review: pendências pequenas — `far_sheet` repete a montagem de `CarArt.far_sheet` (extrair `pack_far_rows`), `_f40_sheet` repete `_sheet`, limiares de cor sem nome, `_top`/`Art` sem tipo próprio para o encaixe. Se aprovar a F40, registrar a exceção ao ADR-0006 num ADR novo.

**Correções de 2026-11-17 (feitas, commit `4d5ddf8`, aguardando o OK do usuário; vídeos em `previas\correcoes\`):** (1) **batidas entre carros** só encostado: caixa de 2 m eixo a eixo (medida na tela; 4 m batia com asfalto entre os carros) × largura 2 × `car_half_width` (51 px a 3,8 m; sprites 48–50 px, roxo 58), perda na medida da batida (`car_hit_keep`: fica na velocidade do da frente + 6% da diferença; 157 → 66 continua), batida de lado perde 3% (`car_side_*`), nunca atravessa o outro, face pela posição antes do passo (`_hit_from_behind`), IA não fecha quem está ao lado (`AiDriver.alongside`, `RaceSimulator.alongside_of`); corrida com a IA: 15 → 3 batidas; (2) de dentro do túnel o **Cristo e os postes vistos pela saída** seguem a luz do clima de fora (`_outside_weather`), recortados pelo vão; (3) **spray** de cada carro do pelotão pelo z dele (`RoadView.car_wet`); (4) **pit**: só sai depois da troca da garrafa (com o tanque quase cheio saía sem nitro), 3 garrafas e **3 recargas**; (5) **F5** (`car_next`, criada em código) recomeça a corrida com o próximo carro, mesma pista/clima/mês (troca no meio da corrida não existe: recarrega). Prévias novas: `tools/preview_collision.gd` (log de cada batida), `tools/preview_car_switch.gd`; `preview_pit.gd` nas duas pistas (`--track`, `--start-fuel`, `--nitros-used`). Code-review feito (padrões + spec): pendências pequenas que não bloqueiam — `_pending_*` do F5 podiam virar um tipo; `_weather_label` agora também mostra o carro (renomear para `_preview_label`); `alongside` como `Vector2` (x = esquerda, y = direita) podia virar parâmetro de `drive()`; `_arg` repetido nas prévias.

**Antes (pedido de 2026-11-17):** (1) o usuário avalia os vídeos `pistas08a_*` (versão final com a luz corrigida) e as comparações skill × script (teste pesado feito: skill 73 × script 64); (2) decidir com ele se a luminária desenhada pela skill entra no jogo e se a paleta cresce; (3) **08b**: pit do Rio (chão no clima do Rio, guarda-sol e coqueiro no box), vídeo do pit (jogador e rival), ticket 08 `done`; depois 09 e 10. Pendências pequenas da 08a (não bloqueiam): o rival visto pela saída usa as cores do túnel (`CarLayer`), a chuva lá fora não aparece pelo vão, `point_ahead` repete o laço do `build_strips`, tuplas `Array[Array]` no túnel (janelas, luminárias, peças da boca) podiam virar tipos.

0. HUD novo aprovado. Paleta (Q9): continua única em 5 bits, crescendo só no fim da lista quando um lugar pedir; o salto para mais cores fica no épico `.scratch/polimento-final/backlog.md`, depois do conteúdo.
0b. **Pistas novas** (pedido de 2026-11-16; grill-me concluído, spec e tickets prontos em `.scratch/pistas/`; 01 a 07 `done`; **seguir pelo 08** (pit e túnel desenhado que esconde o fundo) e 09 (revisão completa das duas pistas em todos os climas); o usuário pediu **capricho máximo no pixel** ("detalhes absurdos") e melhorar o que já foi feito; os tickets 11–14 da fatia vertical ficam para depois das pistas) (backlog com os pedidos: adendos de sprites por localidade, climas por pista — **perguntar ao usuário quais climas cada pista terá** —, variação nova "tarde", chuva com impacto das gotas, Rio de Janeiro com Cristo Redentor e Pão de Açúcar no parallax). Depois `implement` com `tdd`, arte em alta fidelidade (`pixel-art-studio`), `code-review`; commit + push + HANDOFF + bundle **a cada ticket ou passo aprovado**.
1. **Polimento, rodada 3** (rodadas 1 e 2 em "Onde paramos"; a 2 espera o OK do usuário — se ele preferir o chão mais marrom, a alternativa testada foi `SAND_DARK`/`SAND_SHADOW`). Ideias que sobraram: capim seco (`dry_grass`) ainda simples; cacto alto com braços mais orgânicos; pit: carro visto de cima (`render_top`), tanque do box e equipe; efeitos (partículas de poeira/fumaça); lataria dos carros com reflexo do horizonte na tampa (se o usuário quiser). Para cada item: vídeo **antes/depois**, `quality_check` + revisor, `generate.sh --verify`, testes, e mandar o vídeo para o usuário aprovar antes de seguir. Cuidar das lições do dia (traço 1× com contorno fino; nada de blocos 2×2; nada de Bayer na lataria) e das regras de luz acordadas.
2. Depois: **ticket 11** (resultados, pontos e classificação, ligado em `Race.race_over`).
3. Som do pit (e do resto) entra no ticket 12 (áudio). O túnel usa a luz do túnel em qualquer clima (sem neve dentro): confirmar com o usuário se o gelo deve continuar dentro do túnel.
4. Pendências do code-review (não bloqueiam): `_single_pipe` por coordenada (podia ser campo da `CarSheet`); `race.gd` gordo (`_follow_car`); linha 1 sem uso em `_car_maps_texture`; cena de pit sem clima/som; entrada do pit lane sem parede de pneus; (HUD: a barra em escada virou arco em 2026-11-16.)
5. A volta de Las Vegas tem ~23 s no piloto automático (original ~45 s): 3 voltas gastam só 30% do tanque. Rever com o usuário quando o traçado ganhar a distância do original.

## Catálogo do que existe (preservar e só acrescentar detalhes)

Pedido do usuário (2026-11-14): lembrar **todos** os detalhes, variedades e distinções de modelos, veículos e climas, e seguir acrescentando detalhes sem perder nenhum. Antes de mexer em qualquer item abaixo, gere o vídeo de revisão e compare com o anterior.

### Carros (modelo 3D próprio em `tools/art/car_model.gd`, `shape_of`; ficha em `resources/tuning_padrao.tres`)
| Carro | Formato (nosso) | Traseira | Escapes / nitro | Vista de cima | Ficha (máx · aceleração · aderência · freio · nitro · consumo) |
|---|---|---|---|---|---|
| **Vermelho** | cunha de motor central, entrada de ar lateral | lanternas em bloco com frisos | 4 escapes em 2 pares (chama maior no meio de cada par + reflexo maior) | grelhas na tampa do motor, faróis, vinco, tampa do combustível | 220 · 1,0 · 0,9 · 1,0 · 1,0 · 210 un/s |
| **Branco** | GT de motor dianteiro, bolha de vidro à frente, traseira cheia e alta | lanternas redondas aos pares, para-choque cromado, defletor no teto | 2 escapes (um de cada lado) | cabine mais à frente, defletor | 210 · 1,468 · 1,12 · 1,12 · 0,95 · 144 |
| **Roxo** | muscle de cauda longa, mais largo, para-lamas alargados | aerofólio alto sobre suportes | 4 escapes no meio, pneus gordos | aerofólio com sombra, para-lamas | 215 · 1,096 · 0,9 · 0,88 · 1,15 · 187 |
| **Azul** | targa aberto e baixo, dois encostos e arco de segurança | lanternas em bloco | 1 escape | cabine aberta (bancos marrons, arco prateado), grelhas | 215 · 1,373 · 1,0 · 1,0 · 1,0 · 164 |
- Vista de trás: 5 viradas × 3 inclinações × 4 variações (normal, freando, sujo, sujo e freando) × 3 fases do pneu (linhas que descem). Pneu à mostra ≈ 20% da altura (`sill_y` 5,5; teste `test_car_art`). Pneu sujo de grama/areia; fumaça de pneu cantando (arrancada, curva com G, freada forte, início do nitro); terra/neve/água dos pneus conforme o chão e o clima.
- Vista de cima (pit): o **mesmo modelo** (`render_top`), 16 quadros (cada roda com/sem pneu, cubo à mostra), sombra pela silhueta, detalhes só dela (`_details_top`).

### Climas (`resources/weather/*.tres`, gerados por `tools/art/make_weathers.gd`; F2 troca)
| Clima | Paleta | Farol | Lanternas | Postes | Efeitos |
|---|---|---|---|---|---|
| Árido | dia | — | apagadas | apagados | poeira, calor (heat haze), bola de feno |
| Noite | noite | aceso | acesas | acesos (luz no chão) | — |
| Escuro | noite (igual à noite, decisão do usuário) | aceso | acesas | acesos | — |
| Chuva | molhado | — | acesas | apagados | gotas, respingos, reflexos no asfalto, rajadas; aderência de molhado |
| Tempestade | molhado, céu fechado | aceso | acesas | acesos | chuva forte, raios com clarão e trovão; aderência de molhado |
| Gelo (dia) | neve | — | **apagadas** | apagados | neve, neve soprada, bola de neve; aderência de gelo |
| **Gelo à noite** | neve escura azulada | aceso | **acesas** | acesos | neve; aderência de gelo |
| Túnel | noite sem céu | aceso | acesas | acesos | sem chuva/neve dentro; nitro ilumina o asfalto |
- Freada: lente vermelho forte + halo forte, sempre. Nitro **não** acende as lanternas. Postes não apagam com o carro andando.

### Pit stop (cena vista de cima na metade de cima; a de baixo continua)
- Regras (simulador): entra pela faixa do pit lane, freia sozinho (~120 km/h/s), reabastece 3.840 un/s (cheio em ~11 s), sai sozinho com o tanque cheio ou ao soltar e apertar o acelerador; acelera até ~151 km/h e volta no fim do pit lane, na faixa da direita; não gasta combustível lá dentro. **Nitro recarrega** (2 garrafas por corrida, uma por parada, só se faltar nitro e se ficar parado ~2,1 s).
- Equipe (`PitCrew`, uma vez por parada): 4 mecânicos de pneu (dois de cada lado; esperam ao lado do box, fora da faixa), frentista (bico em pistola, mangueira que estufa em pulsos com o fluxo), mecânico do nitro (mesa com garrafas cheias azul-escuras "N2O" e vazias cinza; a vazia volta para a mesa). Tanque do box com visor que esvazia. Sombra do carro.
- Clima no pit: postes do box (no muro do lado da pista) e farol nos climas escuros; gotas, respingos, reflexos e raios na chuva/tempestade; flocos, marcas de pneu e pneus com cravos na neve.

## Todos os vídeos e imagens das pistas (pasta do usuário, fora do git)

Em `C:\Users\Jose\Documents\TOP_RACER\previas\pistas\` (do mais novo ao mais antigo):
- **07i (tudo feito até agora + bondinhos andando)**: `pistas07i_rio_volta_completa_6_climas.mp4` (7,5 min: volta inteira do Rio em dia, tarde, chuva, noite, pista escura e tempestade — Cristo, orla com os prédios acesos, casinhas nos morros, Pão com os bondinhos, túnel —; depois o Pão ampliado em cada clima e o Cristo aceso nas 8 cores do mês), `pistas07i_bondinhos_pao_ampliado.mp4` (só o Pão ampliado nos 6 climas)
- 07h (Cristo, Corcovado, Pão de Açúcar e luzes da noite): `pistas07h_rio_cristo_climas_e_cores.mp4` (Cristo em dia, tarde e chuva sem iluminação; noite, escuro e tempestade com iluminação; orla e prédios; as 8 cores do mês), `pistas07h_rio_fundo_dia_antes_depois.mp4`, `pistas07h_rio_fundo_noite_antes_depois.mp4`, `pistas07h_cristo_corcovado_pao.png`, `pistas07h_cristo_aceso_8_cores.png`
- 07g (Cristo com refletor): `pistas07g_cristo_refletor_noite_escuro_tempestade.mp4`, `pistas07g_cristo_cores_dos_meses.png`, `pistas07g_cristo_refletor_ampliado.png`
- 07f (pista lisa jogando, comparada com o original): `pistas07f_144hz_camera_lenta_antes_depois.mp4`, `pistas07f_rio_curva_60hz_antes_depois.mp4`, `pistas07f_las_vegas_curva_60hz_antes_depois.mp4`; original: `referencia\original\videos\top_gear_original_curvas.mp4`
- 07e (zebra sem tremer, F3): `pistas07e_zebra_curva_camera_lenta.mp4`, `pistas07e_zebra_las_vegas_antes_depois.mp4`, `pistas07e_zebra_rio_antes_depois.mp4`
- 07d (halo na lente): `pistas07d_rio_noite_halo_antes_depois.mp4`, `pistas07d_rio_tempestade_halo_antes_depois.mp4`, `pistas07d_las_vegas_noite_halo_antes_depois.mp4`, `pistas07d_las_vegas_escuro_halo_antes_depois.mp4`, `pistas07d_halo_na_lente_antes_depois.png`
- 07c (luz dos postes em perspectiva, halo só de perto): `pistas07c_rio_noite_luz_antes_depois.mp4`, `pistas07c_rio_escuro_e_tempestade.mp4`, `pistas07c_las_vegas_noite_antes_depois.mp4`, `pistas07c_las_vegas_tempestade_e_gelo_noite.mp4`, `pistas07c_luz_antes_depois.png`
- 07b (halo): `pistas07b_postes_noite_antes_depois.mp4`, `pistas07b_las_vegas_noite_antes_depois.png`
- 07a (postes espelhados, coqueiros): `pistas07a_postes_escuro_e_tempestade.mp4`, `pistas07a_dia_x_tarde.mp4`, `pistas07a_postes_acesos_noite_escuro_tempestade.png`, `pistas07a_postes_coqueiros_climas.png`, `pistas07a_postes_esquerda.png`
- 06b (calçadão até o horizonte, peças polidas): `pistas06b_calcadao_e_polimento_antes_depois.mp4`, `pistas06b_calcadao_antes_depois.png`, `pistas06b_pecas_polidas.png`
- 06 (chão e objetos do Rio): `pistas06_rio_chao_objetos_antes_depois.mp4`, `pistas06_pecas_do_rio.png`, `pistas06_orla_x4.png`
- 05 (fundo do Rio): `pistas05_rio_fundo_antes_depois.mp4`, `pistas05_rio_tarde_volta.mp4`
- 04 (traçado do Rio): `pistas04_rio_uma_volta.mp4`
- 03 (chuva): `pistas03_*.mp4`; 02 (tarde): `pistas02_*.mp4`
Como refazer um clipe: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/x/f.png --fixed-fps 60 --quit-after 2000 -- --track=rio --autopilot --weather=noite` (Las Vegas: sem `--track`); antes/depois: o "antes" de um commit antigo com `git worktree add /tmp/old <commit>` + `--import`, e `python3 tools/video_antes_depois.py <antes> <depois> saida.mp4 "DEPOIS" "ANTES"`.

## Vídeos para avaliar primeiro (o usuário retoma por aqui)

Na pasta do usuário, `C:\Users\Jose\Documents\TOP_RACER\previas\` (fora do git; cópias só lá):
000000000. **(novo, 2026-11-17, F40 do Pixel Engine)** `carro-f40\f40_<cenário>_vermelho_x_f40.mp4` (tunel_noite, chuva, gelo_beira, grama, pit: vermelho × F40 sincronizados), `f40_estados_grade.png`, `grade_a/b.png`, `gelo_grama.png`, `f40_folha_traseira_estados.png`, `f40_folha_de_longe.png`, `f40_folha_de_cima_16_estados.png`, `f40_traseira_pixel_engine_x6.png`, `f40_cima_pixel_engine_x5.png`, `f40_cima_60x40_x8_para_pixel_engine.png`. Como refazer: `bash tools/wsl/clipe.sh <saida> 420 -s res://tools/preview_tunnel.gd -- --track=rio --autopilot --weather=noite --before=200 --car=f40`; sem roteiro use `res://scenes/race.tscn` antes do `--` (o `main.tscn` abre pela tela de local e sobrevoo).
00000000. **(2026-11-17, correções)** `correcoes\batidas_jogador_antes_depois.mp4` (piloto em linha fixa, não desvia: antes batia a 4 m com vão de asfalto e perdia 58%; depois bate encostado e perde na medida), `batidas_ia_x_ia_antes_depois.mp4` (corrida com a IA: 15 → 3 batidas), `batidas_quadros_antes.png`/`_depois.png`; `tunel_luz_de_fora_6_climas.png` e `tunel_luz_de_fora_antes_depois.mp4` (câmera lenta, 6 climas: Cristo aceso pelo vão à noite/escuro/tempestade); `spray_tunel_antes_depois.mp4` e `spray_tunel_quadros.png` (o da frente entra no túnel e o spray dele some); `pit_nitro_las_vegas_antes_depois.mp4`, `pit_nitro_rio_antes_depois.mp4`, `pit_nitro_rio_quadros.png` (tanque quase cheio: antes saía sem nitro); `f5_troca_de_carro.mp4` e `_quadros.png`. Como refazer: `bash tools/wsl/clipe.sh <saida> 1500 -s res://tools/preview_collision.gd -- --autopilot=0.15` (ou `--autopilot`), `preview_tunnel.gd -- --track=rio --autopilot --weather=<clima> --before=150 --month=10` (340 quadros), `preview_pit.gd -- --track=<pista> --start-fuel=40000 --nitros-used=3` (700), `preview_car_switch.gd -- --track=rio --weather=noite` (680); antes = `git stash` dos arquivos do código + `tools/video_antes_depois.py`.
0000000. **(2026-11-17)** `pistas\pistas08a_tunel_6_climas.png` (boca, dentro com os feixes, saída com a luz de fora, nos 6 climas) e `pistas\pistas08a_tunel_<clima>_antes_depois.mp4` (arido, tarde, noite, escuro, chuva, tempestade; antes = o túnel que só escurecia); `pistas\comparacao_skill_x_script_guarda_sol.png`.
000000. `pistas\pistas07b_postes_noite_antes_depois.mp4` (postes acesos com halo e virados para a pista), `pistas07a_postes_escuro_e_tempestade.mp4`, `pistas07a_dia_x_tarde.mp4`, `pistas07a_postes_acesos_noite_escuro_tempestade.png`, `pistas07b_las_vegas_noite_antes_depois.png`.
00000. `pistas\pistas07a_postes_coqueiros_climas.png` — postes da esquerda espelhados (luminária para a pista), coqueiros pendendo para a pista, dia/tarde/noite.
0000. `pistas\pistas06b_calcadao_e_polimento_antes_depois.mp4` (calçadão visível até o horizonte, coqueiros/capim/grama/outdoors polidos), `pistas06b_calcadao_antes_depois.png`, `pistas06b_pecas_polidas.png`.
000. `pistas\pistas06_rio_chao_objetos_antes_depois.mp4` (fundo do Rio com objetos de Las Vegas × chão e objetos do Rio), `pistas06_pecas_do_rio.png`, `pistas06_orla_x4.png`.
00a. `pistas\pistas05_rio_fundo_antes_depois.mp4` (dia: fundo de Las Vegas × fundo do Rio, mesma volta) e `pistas05_rio_tarde_volta.mp4` (tarde) — Pão de Açúcar à frente na orla (~0'17"–0'25"), Cristo no alto do morro (~0'32"–0'35"). Como refazer: `--quit-after 3900 -- --track=rio --autopilot [--weather=tarde]` + `tools/video_antes_depois.py`.
00. `pistas\pistas04_rio_uma_volta.mp4` — Rio: tela de local, largada e uma volta no piloto da IA (passa pelo túnel; fundo/objetos ainda de Las Vegas, chão de grama provisório). Como refazer: `--write-movie ... --fixed-fps 60 --quit-after 3900 -- --track=rio --autopilot`.
0. `pistas\pistas03_spray_jogador_rival.mp4`, `pistas03_spray_jogador_ampliado.mp4` — spray no seu carro e no rival; `pistas03_chuva_antes_depois.mp4`, `pistas03_chuva_ampliada.mp4`, `pistas03_tempestade.mp4` — chuva nova (respingos e spray).
0b. `pistas\pistas02_sombra_tarde_antes_depois.mp4` e `pistas02_sombra_ampliada.mp4` — sombra da tarde refeita (antiga × nova); `pistas02_dia_x_tarde.mp4` — dia × tarde.
1. `polimento\hud\hud_antes_depois_dia.mp4` — HUD antigo (em cima) × novo (embaixo), metade de cima a 3×, de dia, com reserva de combustível.
2. `polimento\hud\hud_antes_depois_noite.mp4` — o mesmo à noite.
3. `polimento\hud\hud_cambio_manual_corte.mp4` — câmbio manual: arco subindo, corte piscando, seta de troca.
4. `polimento\hud\hud_tela_inteira_antes_depois.mp4` — tela inteira (as duas metades) lado a lado.
5. (rodada 2, ainda sem avaliação) `polimento\polimento2_chao_antes_depois.mp4`, `polimento2_pecas_antes_depois.png`, `polimento2_pit.mp4`.
Como refazer: clipes `-s res://tools/preview_drive.gd -- --fuel=12000 [--weather=noite | --gearbox=manual]` (`--fixed-fps 60 --quit-after 1160`); o "antes" de um commit antigo com `git worktree add /tmp/old <commit>` + `--import`; montagem 3× da metade de cima com um script PIL + ffmpeg (antes em cima, depois embaixo).

## Vídeos para rever (na pasta do usuário, fora do git)

| Arquivo (`C:\Users\Jose\Documents\TOP_RACER\...`) | O que mostra | Como refazer |
|---|---|---|
| `previas\polimento\polimento2_chao_antes_depois.mp4` | rodada 2: chão novo × antigo, lado a lado | `python3 tools/video_antes_depois.py <antes> <depois> saida.mp4 "DEPOIS"`, clipes `-s res://tools/preview_drive.gd -- --weather=arido` (`--fixed-fps 60 --quit-after 1160`) |
| `previas\polimento\polimento2_pecas_antes_depois.png` | rodada 2: peças ampliadas | PIL sobre `assets/sprites` antes e depois |
| `previas\polimento\polimento2_pit.mp4` | rodada 2: pit com a mesa nova | `-s res://tools/preview_pit.gd -- --weather=arido` (`--quit-after 1080`) |
| `previas\polimento\polimento_antes_depois.mp4` | rodada 1: corrida antes × depois, lado a lado (dia e noite, mesmo roteiro) | `tools/video_antes_depois.py`, clipes `preview_drive.gd -- --weather=arido|noite` (`--quit-after 1160`) |
| `previas\polimento\polimento_batidas_tremida.mp4` | batidas fora da pista com a tremida de câmera | `--quit-after 900 -- --autopilot=-1.4 --field=1` (do quadro 560) |
| `previas\polimento\polimento_sprites_antes_depois.png` | sprites antes × depois, ampliados | cópia de `assets/sprites` antes de gerar de novo |
| `previas\ticket10\ticket10_hud_largada_go.mp4` | HUD: 3-2-1, GO! entrando, HUD nas duas metades | `--quit-after 1020 -- --intro --autopilot` |
| `previas\ticket10\ticket10_hud_nitro_e_reserva.mp4` | garrafas esvaziando, combustível amarelo → vermelho piscando | `-s res://tools/preview_drive.gd -- --fuel=12000` (`--quit-after 1160`) |
| `previas\ticket10\ticket10_hud_pane_seca_noite.mp4` | tubo esvaziando até a pane seca, à noite | `-s res://tools/preview_drive.gd -- --fuel=2500 --weather=noite` (`--quit-after 1000`) |
| `previas\ticket10\ticket10_hud_chegada_fim.mp4` | "CHEGADA 1º/2º", cronômetro congelado, "FIM DE CORRIDA" | `-s res://tools/preview_finish.gd` (`--quit-after 2200`, do quadro 360) |
| `previas\ticket09\ticket09_local_sobrevoo_go.mp4` | tela de local → sobrevoo (seu carro chega com o pelotão) → 3-2-1 → GO! | `--write-movie ... --fixed-fps 60 --quit-after 1020 -- --intro --autopilot` |
| `previas\ticket09\ticket09_ultima_volta_chegada_fim.mp4` | última volta → "CHEGADA 1º" (rival "CHEGADA 2º") → câmera segue → "FIM DE CORRIDA" | `-s res://tools/preview_finish.gd` (`--quit-after 2200`; gravar do quadro 360) |
| `referencia\original\videos\original_local_sobrevoo_go.mp4` | o original no emulador, mesmo trecho (só referência, ADR-0002) | emulador, ver análise §8 |
| `previas\ticket08\ticket08_largada_pelotao.mp4` | largada com o pelotão de 20, rival ao lado | `--quit-after 900 -- --autopilot` |
| `previas\ticket08\ticket08_rival_no_pit.mp4` | rival com pouco combustível no pit (metade de baixo) | `-s res://tools/preview_rival_pit.gd` (`--quit-after 1680`) |
| `previas\ticket08\nosso_ordem_de_desenho_antes_depois.mp4` | sem × com recorte do pelotão pelos objetos de beira | `-s res://tools/preview_pack.gd [--no-occlusion]` |
| `previas\ticket08\pelotao_luzes_noite_tempestade.mp4` | luzes do pelotão (halo, freio, nitro, farol) à noite e na tempestade | `--quit-after 1500 -- --autopilot --weather=noite` (e `tempestade`) |
| `referencia\original\videos\original_ordem_de_desenho.mp4` | o original: carros e objetos se cobrindo pela distância | emulador, quadros 780/940/960 |

Comando base: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/x/f.png ...`, depois `ffmpeg -framerate 60 -i /tmp/x/f%08d.png -vf scale=768:672:flags=neighbor -c:v libx264 -crf 24 -pix_fmt yuv420p saida.mp4`. Vídeos novos de cada ticket: `previas\ticketNN\` (via `device_commit_files`; a pasta `previas/` está no `.gitignore`).

## Vídeo de revisão (sincronizado, como o usuário gosta)

1. 32 clipes: para cada clima (`arido noite escuro chuva tempestade gelo gelo_noite`) × carro, e `arido --ground=grass` × carro:
   `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/rv/<carro>_<tag>/f.png --fixed-fps 60 --quit-after 1260 -s res://tools/preview_review.gd -- --car=<carro> --weather=<clima> --tunnel=70:125 [--ground=grass]` (~30 s cada; 2 em paralelo com `xargs -P 2 -L 1`; não passar argumento vazio `''` no xargs).
2. Montar com Python/PIL + ffmpeg (stdin rawvideo): grade de 8 linhas (dia, grama, noite, escuro, chuva, tempestade, gelo, gelo à noite) × 4 colunas (vermelho, branco, roxo, azul), metade de cima de cada quadro (256×112) a 2×, rótulos à esquerda e no topo, legenda da fase no alto (linha do tempo no cabeçalho de `tools/preview_review.gd`); passar em velocidade normal e depois em câmera lenta 1/2; `libx264 -crf 33`.

## Leia nesta ordem (só o necessário)

1. `CLAUDE.md` (regras, decisões fechadas, fluxo).
2. O ticket da vez + `spec.md` da mesma pasta.
3. Se mexer em arte: `assets/sprites/README.md` (pipeline, tamanhos prontos, climas por troca de paleta).
4. Só se precisar: `docs/PLANO_MESTRE.md`, `docs/adr/*`, `docs/referencia/analise-top-gear.md`.

## Mapa do código (o que existe hoje)

| Onde | O quê |
|---|---|
| `scripts/race/` | simulador puro: `RaceSimulator` (20 carros, grid, direção, freio, centrífuga, fora da pista, batidas em objetos e entre carros, câmbio, aderência por clima × ficha, nitro, pit, rubber-band do rival), `TuningData`, `CarSpec` (ficha por carro), `CarState`, `CarInput`, `Autopilot` (curva, freada, nitro), `AiDriver` (piloto IA) |
| `scripts/track/` | `TrackData`, `SegmentData`, `RoadsideObject`, `TrackBuilder` (scatter_mix, row), `tracks/las_vegas.gd`, `TrackDef` (ficha: traçado, tema, climas, luz de túnel; `resources/tracks/<id>.tres`), `TrackCatalog` (ordem do F3) |
| `scripts/render/` | `RoadProjection` (puro), `RoadRenderer` (pista **linha a linha**, listras de 2,5 m), `RoadsideRenderer` (sprites em retângulo de pixels inteiros + sombra), `SpriteSizes` (tamanhos prontos em 1:1), `RoadView` (uma metade: fundo, pista, objetos, efeitos, clima), `WeatherPreset`, `Lightning`, `RoadTheme`, `BackdropLayer`, `RoadViewSettings` |
| `scripts/art/` | `TopRacerPalette` (92 cores, 5 bits/canal, **cada RGB único**), `PixelCanvas` (com `reduced`, `pieces`), `PixelFont` |
| `scripts/ui/` | `hud.gd` (`Hud`, um por metade; `bind`/`refresh`/`set_banner`/`snapshot`), `minimap.gd`, `hud_format.gd` (puro) |
| `scripts/scenes/` | `race.gd` (tela dividida, dono do simulador, cada `RaceHalf` segue o seu carro — jogador em cima, rival embaixo —, troca de clima; `--autopilot[=x]`, `--gearbox=manual`, `--weather=`, `--field=`), `player_car_view.gd` (quadro por virada/inclinação, partículas nos pontos da `CarSheet`, chamas, halos, reflexo do nitro; só lê o `CarState`), `thunder.gd` |
| `scenes/` | `main.tscn` → `race.tscn` (TopView/BottomView, SubViewport 256×112) → `road_view.tscn` (+ `CarLayer/PlayerCar` = `player_car.tscn` na metade de cima) |
| `shaders/` | `palette_swap.gdshader` (clima por tabela de consulta; faróis; luz dos postes; clarão; reflexo molhado), `heat_haze.gdshader` |
| `tools/art/` | `hud_art.gd`, `make_hud_font.gd`, `gen_sprites.gd`, `car_model.gd` (render dos carros), `car_art.gd`, `make_car_sheet.gd`, `desert_background.gd`, `desert_props.gd`, `make_desert_theme.gd`, `make_weathers.gd`, `check_palette.gd`, `check_tiling.gd`, `generate.ps1`/`generate.sh` |
| `resources/` | `tuning_padrao.tres`, `road_view_padrao.tres`, `themes/desert.tres` (gerado), `weather/*.tres` (gerados) |

**Ordem dos nós em `road_view.tscn` importa** (há testes): Backdrop → Lightning → Road → HeatHaze → Roadside → partículas → `BackBufferCopy` → Weather → **CarLayer** (o carro vem depois da troca de paleta, com a sua própria; o facho do farol não o pinta). Os materiais de shader são `resource_local_to_scene` (um por metade).

## Como o Claude trabalha neste projeto (funcionou hoje)

- Permissões: ver o topo deste arquivo. `.claude/settings.json` libera `git`, `godot` e as ferramentas de arte/clipe.
- **Código e testes na nuvem**, num clone: `add_repo` (owner `josefralmeidaads`, repo `top-racer`, acesso **push**) e `git clone --depth 1 https://github.com/josefralmeidaads/top-racer`.
- **Godot 4.7.2 Linux**: baixar `Godot_v4.7.2-stable_linux.x86_64.zip` do GitHub da godotengine (**precisa de autorização do usuário** na sessão). Testes: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`. Rodar `--import` antes, se houver classes novas.
- **Arte**: `GODOT=<bin> tools/art/generate.sh --verify` (gera, confere determinismo, paleta e emenda, regenera tema e climas). **Nunca editar** PNGs nem `desert.tres`/`weather/*.tres` à mão.
- **Clipe para revisar**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/mv/f.png --fixed-fps 60 --quit-after 480 -- --weather=noite`, depois abrir os quadros. Conferir de perto, não só "rodou".
- **Verificação Godot**: `python3 .agents/skills/godot/scripts/smell_check.py scripts scenes` (0 achados).
- **Commit** no clone com `user.name "José Almeida"` / `josefralmeidaads@users.noreply.github.com`, push com `-c push.negotiate=true`.
- **Prévia do pit**: `tools/preview_pit.gd -- --car=<id> --weather=<clima> [--early]` (`--fixed-fps 60 --quit-after 1080`; começa antes da reta dos boxes com pouco combustível e 2 nitros gastos). Revisar os 7 climas: `arido noite chuva gelo tempestade gelo_noite escuro`.
- **Prévia com freada e nitro**: `xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --write-movie /tmp/p/f.png --fixed-fps 60 --quit-after 1160 -s res://tools/preview_drive.gd -- --car=azul --weather=escuro` (nitros nos quadros 520 e 900; com `--tunnel=110:150` o segundo nitro e a última freada caem dentro do túnel). ~30 s por clipe; a máquina da nuvem tem 2 núcleos (rodar 2 em paralelo). Num `xargs`, não passe argumento vazio (`''`): ele some e embaralha os outros.
- **Vídeo de revisão completo**: `tools/preview_review.gd` (`--fixed-fps 60 --quit-after 1260`, `--tunnel=70:125`, `--ground=grass` para simular grama). Linha do tempo no cabeçalho do script.
- **Rever o original no emulador** (só comportamento e proporção; a REA **não** aceita 65816, só 6502; o código vai pelo Ghidra direto: `tools/analise-original/ghidra/`). Se o PyPI estiver bloqueado (como em 2026-11-14): `git clone --depth 1 https://github.com/Farama-Foundation/stable-retro /tmp/stable-retro`, comentar no `CMakeLists.txt` todos os `add_core(...)` menos o `snes`, `cmake -S . -B build -DBUILD_TESTS=OFF -DBUILD_FBNEO=OFF -DBUILD_N64=OFF && make -C build -j2 stable_retro`, copiar `build/stable_retro/_retro.so` e `build/stable_retro/cores/*` para `stable_retro/`, envolver o `import RetroEnv` do `__init__.py` num try (sem gymnasium) e rodar com `PYTHONPATH=/tmp/stable-retro`. Senão: `pip install stable-retro numpy pillow`, copiar `tools/analise-original/{emu,vis,vis2,race}.py` para uma pasta à parte e rodar com `TG_ROM=<rom anexada>` (`new_race`, depois `campaign.wait_go(E)` para esperar a largada, depois `E.step(['X',...])` acelera e `E.screen()`; velocidade em `0x1E5A` ≈ km/h × 38). Rodar com `PYTHONPATH=<pasta dos scripts>`.
- **Atualizar o PC do usuário** (pasta `C:\Users\Jose\Documents\TOP_RACER`, git local **sem credenciais** no ambiente do Claude): `git bundle create <saída>.bundle <commit_antigo>..main` → `device_commit_files` para a **raiz** da pasta (não dá para gravar em `.git`) → no `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. Para o git não deixar `.lock`, pedir **uma vez por sessão** a permissão de apagar na pasta (`device_request_delete_permission`). O usuário também pode só rodar `git pull` no PowerShell.
- **Referência do original**: só **composição** (proporções, escala, densidade), nunca pixels/cores/sprites (ADR-0002/0006; recusado com explicação ao usuário). Emulação: `pip install stable-retro numpy pillow`, scripts de `tools/analise-original/` com `TG_ROM` apontando para a ROM (no WSL: `~/top-racer/Top_Gear_(USA).sfc`; na nuvem: a que o usuário anexar). A REA não lê o 65816 do SNES; o código vai pelo Ghidra com a extensão `ghidra-snes` (`tools/analise-original/ghidra/`).

## Lições do dia (evitar repetir)

- **Passo fixo**: a cena sempre desenha com `render_alpha` (CarState.z_at/x_at); vídeos com `--fixed-fps 60` escondem o tremor — gravar também com `--fixed-fps 144` para conferir. Curva ancorada na câmera (`x0 = curva·k·frac²`).
- **Emulador**: PyPI bloqueado → `git clone --depth 1 https://github.com/Farama-Foundation/stable-retro`, comentar os `add_core` menos `snes`, `cmake -S . -B build -DBUILD_TESTS=OFF && make -C build -j4 stable_retro`, copiar `build/stable_retro/_retro.so`, `build/stable_retro/cores/*.so` **e `snes9x.json`** para `stable_retro/` e `stable_retro/cores/`, envolver o import de `RetroEnv` num try. Scripts em `tools/analise-original/` (`make_states`, `new_race`, `wait_go`).
- **Bordas da pista**: nunca arredondar cada borda sozinha (a largura pula 1 px e a zebra treme nas curvas); usar `RoadRenderer.row_edges`/`lane_span`. Medir tremor nos quadros com o script do 07e (largura que muda 1 px entre quadros seguidos).
- **Teclas de prévia (F2/F3)**: o jogo abre por `main.tscn`; não testar `current_scene == self`.
- **Posição em sprite com tamanhos prontos**: achar na própria textura (ex.: `RoadView.lens_center`), nunca usar texel fixo do tamanho original.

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
- Pit (2026-11-14): o chão passa pela troca de paleta do clima (`pit_weather.gdshader`, com BackBufferCopy antes) e o carro/equipe/objetos ficam numa camada própria com `palette_swap_sprite` (cores do carro no clima) — o mesmo esquema da pista, sem bugs. Chuva/neve com `CPUParticles2D` (o smell_check reclama de `queue_redraw` todo quadro). Mangueira: `Line2D.width_curve` animado, sem redesenhar à mão.
- Ticket 08: o grid fica na reta de chegada; prévia que põe um carro ali no quadro 1 bate no grid parado (esperar o pelotão sair, ou `field_size = 1`). Testes de cena que contam quadros headless rodam mais rápido que 1/60 s por quadro: medir por tempo (`wait_seconds`). O pelotão do original larga em filas quase encostadas: 6 m entre filas.
- Mexer no renderizador dos carros (`car_model.gd`): conferir que `assets/sprites/cars/*_rear.png` saem **idênticos byte a byte** (`sha256sum` antes e depois); a vista de cima tem detalhes só dela (`_details_top`).
- Um efeito de luz novo num clima precisa de `lit_map` diferente do `palette_map` (no `escuro` o `lit_map` era igual à noite: farol ligado não mostraria nada). O teste compara a luminância.

## Prompt de retomada (cole na nova sessão)

### 0. Primeira vez no Windows (Claude Code no VS Code, pasta C:\Users\Jose\Documents\TOP_RACER)

Antes de colar, só se a pasta ainda não tiver `tools\wsl\`, rode no PowerShell: `cd C:\Users\Jose\Documents\TOP_RACER; git checkout main; git pull --ff-only origin main`.

```
Estou no VS Code com o Claude Code no Windows, na pasta C:\Users\Jose\Documents\TOP_RACER (projeto
TOP_RACER). Responda sempre em português do Brasil. Quero passar a trabalhar como na nuvem, pelo
WSL. Você tem permissão total nesta máquina e no git, sem perguntar (commit, push, branch, merge,
fetch, git pull, instalar o que precisar, apagar .lock sobrando nesta pasta). Faça nesta ordem:
1. PowerShell, nesta pasta: git status -sb. Se estiver na branch experiment/high-fidelity-pixel-art,
   git checkout main (sem apagar não versionados; a branch experimental fica intacta, não a altere
   nem faça merge dela). Depois: git pull --ff-only origin main. Não sobrescreva minhas mudanças
   locais (project.godot e .import do editor); se o --ff-only falhar, pare e me mostre o git status.
2. Leia só o topo do HANDOFF.md e docs/ambiente-wsl.md (poupe tokens).
3. Rode: powershell -ExecutionPolicy Bypass -File .\tools\wsl\primeira-vez.ps1 -Rea
   Ele confere o WSL/Ubuntu; instala as extensões do VS Code (WSL, Claude Code, godot-tools,
   Python); instala os pacotes do Ubuntu como root, sem senha; clona ~/top-racer no WSL; instala o
   Godot 4.7.2 Linux, o emulador (stable-retro), Node 24.22.1, rea global, JDK 25 e Ghidra 12.2; configura o git
   com as credenciais do Git for Windows; roda os 389 testes GUT; e abre o VS Code no WSL.
   Se ele disser que falta o WSL ou o usuário do Ubuntu, pare e me passe os passos (precisa de
   Administrador e reinício: wsl --install -d Ubuntu). Se algo falhar, leia a mensagem, corrija
   e rode de novo: o script é seguro para repetir. Se o Ghidra não baixar, siga sem ele.
4. Teste o fluxo inteiro, cada comando no PowerShell:
   wsl -d Ubuntu -- bash -lc "cd ~/top-racer && bash tools/wsl/testar.sh"
     (deve terminar com "OK: 389 testes passando")
   wsl -d Ubuntu -- bash -lc "cd ~/top-racer && bash tools/wsl/clipe.sh /tmp/teste_rio_noite.mp4 600 -- --track=rio --autopilot --weather=noite && bash tools/wsl/copiar-previa.sh /tmp/teste_rio_noite.mp4 teste"
     (abra um quadro do clipe e confira; o MP4 vai para previas\teste\)
   wsl -d Ubuntu -- bash -lc "cd ~/top-racer/tools/analise-original && ~/.venv-topracer/bin/python emu.py"
     (só se Top_Gear_(USA).sfc estiver nesta pasta; cria os estados de menu e out/check_options.png)
   wsl -d Ubuntu -- bash -lc "cd ~/top-racer && git fetch && git status -sb && bash tools/wsl/atualizar-windows.sh"
     (o push vai sair do WSL com as minhas credenciais; a pasta do Windows só avança com --ff-only)
5. Se você corrigiu algum script para funcionar aqui: commit no ~/top-racer (José Almeida,
   josefralmeidaads@users.noreply.github.com), push na main, atualize o HANDOFF e rode o
   atualizar-windows.sh. Depois me diga o que passou e o que falhou e me mostre o prompt de
   retomada local do HANDOFF ("Local: VS Code + Claude Code no WSL") num bloco de copiar e colar,
   para eu colar na janela do VS Code que abriu no WSL (canto inferior esquerdo: "WSL: Ubuntu").
```

### Local: VS Code + Claude Code no WSL (Windows) — o principal a partir de 2026-11-17

```
Estou no VS Code com o Claude Code no WSL (Ubuntu), no clone ~/top-racer do TOP_RACER.
Leia HANDOFF.md e CLAUDE.md da branch main e siga-os, lendo só o necessário para poupar tokens
(ambiente local: docs/ambiente-wsl.md). Responda sempre em português do Brasil.
Trabalhe SÓ na branch main; a branch experiment/high-fidelity-pixel-art fica intacta, não a altere
nem faça merge dela. Comece com: cd ~/top-racer && git checkout main && git pull --ff-only
(se faltar Godot, venv, git, JDK, rea ou Ghidra, rode bash tools/wsl/setup.sh --rea) e depois
bash tools/wsl/testar.sh, e confirme que os 457 testes GUT passam.
Se o HANDOFF listar algo em "Agentes em execução", confira git status (nada pela metade) e
reinicie esses agentes do ponto registrado antes de seguir.
Você tem permissão total nesta máquina, no WSL e no git, sem perguntar: commit, push, branch,
merge, fetch e git pull; instalar ou corrigir o que faltar (apt/sudo, pip, ffmpeg, Godot 4.7.2
Linux, JDK, Node, rea, Ghidra); usar as skills do projeto (pixel-art-studio + agente
pixel-art-reviewer, game-feel, godot-ui-control, godot-shaders); apagar .lock sobrando na minha
pasta do Windows. REA, Ghidra e emulador como na nuvem: comportamento pelo emulador
(tools/analise-original; TG_ROM aponta para ~/top-racer/Top_Gear_(USA).sfc), código da ROM pelo
Ghidra com a extensão ghidra-snes (tools/analise-original/ghidra/), arquivo e executáveis pela REA.
Minha pasta C:\Users\Jose\Documents\TOP_RACER é atualizada só por bash tools/wsl/atualizar-windows.sh
(troca para a main sem apagar não versionados nem a branch experimental, só --ff-only, não
sobrescreve minhas mudanças locais de project.godot e .import); não edite código nela.
Eu aprovei (ou comentei) a F40 do Pixel Engine em previas\carro-f40\ (5º carro, F5, pit com a
vista de cima 60×40 que eu gerei; se fica, registrar a exceção ao ADR-0006) e as correções de 2026-11-17 em previas\correcoes\ (batidas encostadas
batidas_*_antes_depois.mp4, luz de fora pelo túnel tunel_luz_de_fora_*, spray por carro
spray_tunel_*, nitro no pit pit_nitro_*, troca de carro F5 f5_troca_de_carro*), o túnel do Rio
(previas\pistas\pistas08a_tunel_6_climas.png e pistas08a_tunel_<clima>_antes_depois.mp4) e as
comparações skill × script (teste_pesado_skill_x_script.png, luminaria_skill_x_script.png):
aplique primeiro os meus comentários e decisões, se houver. Depois siga o "Próximo passo" do
HANDOFF: a 08b (pit do Rio) e
os tickets 09 (revisão completa das duas pistas em todos os climas) e 10 (menu do mês
automático/manual) em .scratch/pistas/issues/, um por vez, com TDD, pixel art sempre com a skill
pixel-art-studio + quality_check + pixel-art-reviewer, vídeos antes/depois de todas as variações
(climas, com e sem iluminação) gravados com bash tools/wsl/clipe.sh e abertos com
bash tools/wsl/mostrar.sh <arquivos> pistas (copia para previas\pistas\ e abre no VS Code) para
eu aprovar, code-review, ticket done. Não mexa na iluminação dos postes. Também quero avaliar a rodada 2 do polimento
(previas\polimento\polimento2_*). Depois das pistas: ticket 11 da fatia vertical.
Regra fixa (CLAUDE.md, item 6), sem eu pedir, ao fim de toda etapa, pedido, correção, polimento
ou ticket: vídeos como evidência, com o caminho no Windows na resposta; testes; commit e push;
agentes parados num ponto seguro e registrados no HANDOFF para reiniciar; HANDOFF atualizado
(vídeos, permissões, agentes); pasta do Windows com bash tools/wsl/atualizar-windows.sh; e este
prompt de retomada num bloco de copiar e colar.
```

### Nuvem (claude.ai, sem o PC ligado)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER na branch main (pasta C:\Users\Jose\Documents\TOP_RACER)
e siga-os, lendo só o necessário para poupar tokens. Responda sempre em português do Brasil.
Trabalhe SÓ na branch main (clone com git clone --depth 1 -b main); a branch
experiment/high-fidelity-pixel-art fica intacta, não a altere nem faça merge dela.
Minha pasta local pode estar na branch experimental: antes de atualizá-la, troque para a main com
git checkout main (sem apagar arquivos não versionados nem a branch experimental) e confira com
git status. Não sobrescreva minhas mudanças locais (project.godot e .import do editor): só --ff-only.
Se o HANDOFF listar algo em "Agentes em execução", confira git status (nada pela metade) e
reinicie esses agentes do ponto registrado antes de seguir.
Você tem permissão total nesta máquina e no git, sem perguntar: commit, push, branch, merge,
fetch e git pull; baixar e instalar o que precisar (Godot 4.7.2 Linux, JDK 25, Ghidra 12.2, pip,
ffmpeg); usar as skills do projeto (pixel-art-studio + agente pixel-art-reviewer, game-feel,
godot-ui-control, godot-shaders); apagar arquivos na minha pasta (peça a permissão de apagar uma
vez, antes de qualquer git nela, para não sobrar .lock). REA, Ghidra e emulador como sempre:
comportamento pelo emulador (tools/analise-original, TG_ROM com a ROM que eu anexar), código da
ROM pelo Ghidra com a extensão ghidra-snes copiada da minha pasta (tools/analise-original/ghidra/),
arquivo e executáveis pela REA. Siga o "Começo rápido" do HANDOFF: clone o repo, instale o Godot,
rode os testes GUT headless e confirme que os 389 passam.
Eu aprovei (ou comentei) os vídeos previas\pistas\pistas08a_tunel_6_climas.png e
pistas08a_tunel_<clima>_antes_depois.mp4 (túnel do Rio): aplique primeiro os meus comentários, se
houver (vídeos pistas08a_* com a luz corrigida e as comparações skill × script já feitas). Depois siga
o "Próximo passo" do HANDOFF: a 08b (pit do Rio) e os tickets 09 e 10 em .scratch/pistas/issues/, um por vez, com TDD, pixel art sempre com a
skill pixel-art-studio + quality_check + pixel-art-reviewer, vídeos antes/depois de todas as
variações (climas, com e sem iluminação) para eu aprovar, code-review, ticket done. Não
mexa na iluminação dos postes. Também quero avaliar a rodada 2 do polimento
(previas\polimento\polimento2_*). Depois das pistas: ticket 11 da fatia vertical.
Regra fixa (CLAUDE.md, item 6), sem eu pedir, ao fim de toda etapa, pedido, correção, polimento
ou ticket: vídeos como evidência, mandados para a minha pasta previas\ com o caminho na
resposta; testes; commit e push; agentes parados num ponto seguro e registrados no HANDOFF para
reiniciar; HANDOFF atualizado (vídeos, permissões, agentes); minha pasta local pelo bundle (nome
novo a cada vez); e este prompt de retomada num bloco de copiar e colar.
```

## Na máquina do usuário (Windows), se for trabalhar localmente

- **Jeito recomendado (2026-11-17): VS Code + Claude Code pelo WSL**, clone `~/top-racer`. Instalação e dia a dia: `docs/ambiente-wsl.md`. A pasta do Windows vira só a de jogar/prévias, atualizada por `bash tools/wsl/atualizar-windows.sh`.

- **Atualizar a pasta no PowerShell:** `cd C:\Users\Jose\Documents\TOP_RACER; git checkout main; git pull --ff-only origin main` (não apaga não versionados; se falhar por mudanças locais, nada é sobrescrito: veja `git status`). Pelo WSL: `bash tools/wsl/atualizar-windows.sh`. Mais comandos do PowerShell: `docs/ambiente-wsl.md`, "Comandos no PowerShell".
- Pasta: `C:\Users\Jose\Documents\TOP_RACER`; `git pull` atualiza (no PowerShell do usuário, que tem as credenciais). Rodar o jogo: `. .\tools\godot-path.ps1; & $GodotBin --path .` (F2 troca o clima).
- Node da REA: `nvm use 24.22.1` (não trocar para 22). REA numa conta nova: `npm i -g rea-agents` e `rea setup --client claude_code --client vscode --client copilot_cli --yes` (**sem** Claude Desktop; não usar `npx`, que registra o cache do npm) e `rea doctor`. Exige `JAVA_HOME` num JDK 25+ (no WSL: `~/.local/opt/jdk-25.0.5+8`, gravado por `setup.sh --rea`).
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
