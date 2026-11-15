# HANDOFF — TOP_RACER (retomar em outra conta/sessão sem perder nada)

Atualizado em 2026-11-15, 17h15 (**experimento HD: lacunas pelo passo a passo guiado, PARADO a pedido do usuário na ETAPA 2** — `referencia_hd/3_guias_para_edicao/PASSO_A_PASSO.md`, etapas 1–32; etapa 1 aprovada; pit HD pausado; `main` inalterada desde 2026-11-14, 23h25, commit `87183df`, ticket 09 feito, próximo ticket 10). **Fonte única** para continuar exatamente daqui. Não repete os outros documentos: aponta para eles. Leia só o necessário (poupa tokens).

## Permissões (dadas pelo usuário, valem em qualquer conta/sessão)

Permissão **total**, sem perguntar: git (commit, push, branch, merge, fetch, **pull**); baixar e instalar o que precisar (Godot 4.7.2 Linux, pip, ffmpeg, JDK, Ghidra etc.); usar REA, Ghidra e o emulador; apagar arquivos na pasta `C:\Users\Jose\Documents\TOP_RACER`. Responder sempre em **português do Brasil**.

**Começo rápido (sem bugs de git, poupando tokens):**
1. Nuvem: `add_repo` (owner `josefralmeidaads`, repo `top-racer`, acesso **push**) → `git clone --depth 1 https://github.com/josefralmeidaads/top-racer /home/claude/top-racer` (timeout longo) → `register_repo_root`. **Não** ler o repo inteiro: só este arquivo, `CLAUDE.md` e o ticket da vez.
2. Godot: `curl -sSL -o g.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip && unzip g.zip && ln -sf $PWD/Godot_v4.7.2-stable_linux.x86_64 /usr/local/bin/godot`; depois `godot --headless --path . --import` e `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit` (260 testes na branch experimental, 250 na main).
3. Pasta do usuário (antes de qualquer git lá): `device_request_delete_permission` **uma vez** em `C:\Users\Jose\Documents\TOP_RACER` (sem isso o git deixa `.lock` e quebra). Conferir com `device_bash`: `cd $HOME/mnt/TOP_RACER && git status --short && ls .git/*.lock` (nada = ok).
4. Ao fim de cada ticket (na **branch experimental**: troque `main` por `experiment/high-fidelity-pixel-art` no push e use `git fetch ./<b>.bundle HEAD:refs/remotes/origin/experiment/high-fidelity-pixel-art`; **dê um nome NOVO ao bundle a cada vez**, ex. `top_racer_<hash>.bundle`: com o mesmo nome o `device_commit_files` entregou a versão anterior do arquivo, 2026-11-15): commit (`user.name "José Almeida"`, `josefralmeidaads@users.noreply.github.com`) → `git -c push.negotiate=true push origin HEAD:main` → `git bundle create /mnt/user-data/outputs/x.bundle <commit_antigo>..main` → `device_commit_files` para a raiz da pasta → `device_bash`: `git fetch ./x.bundle main:refs/remotes/origin/main && git merge --ff-only origin/main && rm x.bundle`. (A pasta local não tem credenciais do GitHub: `git pull` lá só no PowerShell do usuário; pelo Claude, use o bundle.) Se houver `.lock` sobrando: `rm $HOME/mnt/TOP_RACER/.git/*.lock` (com a permissão de apagar).
5. Se a pasta tiver mudanças locais do usuário, **não** sobrescrever: avisar e só fazer `--ff-only`.

## Experimento em andamento (2026-11-15, 15h): identidade dos painéis em alta fidelidade

Branch **`experiment/high-fidelity-pixel-art`** (não está na `main`; ticket 10 **pausado**, nada
dele aqui). Na `main` nada muda.

**Regra do usuário (inegociável nesta branch):** usar os **próprios painéis de referência** como
sprites, **idênticos**, sem redesenhar, sem reduzir, sem recolorir. As regras de Top Gear, paleta
de 92 cores e arte por script (ADR-0006) **não valem nesta branch**. Se algo exigir alterar a
arte, **perguntar antes** (AskUserQuestion, em forma de seleção, como ele pediu). Gerador de
imagem (ChatGPT) **redesenha tudo** — nunca pedir imagem nova "no mesmo estilo"; só edição com
seleção/máscara, e do resultado aproveitar **só a área mascarada** (resto bit a bit do original).

**Primeira tentativa (rejeitada pelo usuário):** F40/pit "HD" reinterpretados pelo gerador de
script (`tools/art/car_hd.gd`, `pit_art_hd.gd`, `--art=hd`, `resources/cars_hd/`, vídeos
`auditoria01/02`). Perdeu os detalhes dos painéis. O código continua na branch (chave
`ArtIdentity`, 10 testes) e pode ser reaproveitado como mecanismo de troca, mas **a arte dele
não é o alvo**.

**Decisões do grill-me (Q1–Q17):** `docs/grill-me/2026-11-15-identidade-paineis.md`. Resumo: jogo
em **1024×896** (metades 1024×448), sprites dos painéis **1:1**; demo no Godot + vídeo antes de
mexer no jogo; quadros inexistentes (pneu girando, inclinação, sujo, freio+faróis) só listados;
pit com **todas** as funções atuais (medidor do painel, mangueira que estufa só com fluxo,
garrafas N2O pelo estoque real, pneus de cravos e marcas no gelo, gotas/impacto/rastro na chuva,
luzes por clima) e **o que a equipe pega some do lugar**; fundo do pit = painel do clima **3×
exato**, carros de cima 1:1, equipe/itens 1,5× (Q17); clima novo **tarde**; estrada nítida e
fundos atuais 4× por enquanto; partículas = nuvens dos painéis.

**Pronto e verificado (commit `89f6605`):**
- `referencia_hd/` (com `.gdignore` e `SHA256SUMS`): `1_originais/` (painéis byte a byte — fonte
  da verdade; `*_ALTERADA_nao_usar` = versões que o ChatGPT redesenhou), `2_chatgpt_editadas/`
  (8 cenas do box vazio), `3_guias_para_edicao/`. README explica.
- `assets/sprites/ref_hd/pit/pit_bg_<clima>.png` (8, 1092×483): painel 3× com só as áreas
  removidas preenchidas; **0 pixels diferentes fora delas** (provado por `merge_inpaint.py`).
- `assets/sprites/ref_hd/cars/` (80 PNG + `cars_manifest.json`): 4 carros × normal/freando/
  faróis/nitro × 5 ângulos, recortes 1:1 da folha `carros_sprite_sheet_alta_qualidade.png`.
- `tools/ref_hd/`: `extract_cars.py`, `extract_pit_bg.py` (caixas das áreas, preenchimento por
  blocos), `merge_inpaint.py` (alinha, junta, Poisson, prova pixel a pixel). Python + numpy/scipy/PIL.
- Uma cópia de tudo também na pasta do usuário: `referencia_hd_backup\` (hashes conferidos).

**Demo A × B dos carros — FEITA (2026-11-15, 15h40), aguardando auditoria do usuário:**
- `assets/sprites/ref_hd/cars_b/` (opção B): 12 traseiras grandes do painel
  `carros_quatro_modelos_referencia.png` (4 carros × normal/freando/faróis; só reto), corpo 1:1
  opaco + `_luz.png` aditiva (halo da freada, fachos dos faróis). `tools/ref_hd/extract_cars_b.py`
  (o fundo do painel é quase preto como o contorno e os pneus: corte por flood com abertura 3×3,
  linhas preenchidas; máscara do NORMAL alinhada nos outros estados). Tamanhos do corpo:
  vermelho 157×92, branco 168×93, roxo 167×91, azul 157×99 (A reto: ~163–171 px de largura).
- `tools/demo_ref_hd.gd`: janela 1024×896, metades 1024×448; pista do jogo (256×112) ampliada 4×
  e o carro HD por cima em 1:1 (o carro atual fica com `modulate` 0). Em cima A (folha), embaixo
  B (traseira grande; nitro e curvas caem na folha A). Estado: freando > nitro > faróis (clima
  com farol) > normal; ângulo pela virada (`PlayerCarView._yaw_now`). Linha do tempo no cabeçalho.
- Gravar: `bash tools/ref_hd/gravar_demo.sh <saida.mp4>` (cria um `override.cfg` temporário
  1024×896, no `.gitignore`: o gravador do Godot usa o tamanho do projeto). Vídeo enviado:
  `demo_carros_A_x_B.mp4` (104 s: 4 carros × dia/noite) + `demo_carros_A_x_B_quadros_1x1.png`
  (pasta do usuário, `Claude outputs\`).
- **Prova:** nos quadros PNG gravados, os pixels opacos do carro (A e B; normal, freada, faróis,
  nitro) são **idênticos** aos recortes (0 diferentes). Testes: 260/260.
- **Lacunas conhecidas:** pista/fundo/objetos ainda são os atuais ampliados 4× (Q8: estrada nítida
  em 1024 ainda não feita); faltam reflexo do nitro no asfalto e partículas (o carro atual some
  inteiro); sem troca de cor pelo clima no carro HD (o painel já é a cor final); pneu parado, sem
  inclinação (Q3); folha A tem borda clara fina herdada do fundo branco em alguns contornos; B tem
  a faixa escura de baixo do carro (é do painel) e os fachos cortados no topo pela moldura do
  painel; tamanhos A e B diferem um pouco (1:1 dos dois, sem escala). Os
  `*_ALTERADA_nao_usar.png` são duplicatas idênticas dos originais (registro perdido).

**Decisões depois da demo (Q18–Q21 no grill-me):** carro = **só A**; B guardado como referência;
pasta local do usuário já na branch experimental. Perguntas ao usuário: sempre em seleção e
**com a opção recomendada marcada** (pedido dele).

**Pit HD — em andamento (2026-11-15, 16h):** decisões Q22–Q27 no grill-me (recorte do fundo
x 68–1092 / y 35–483; equipe e itens 1,5× vizinho exato; carros de cima 1:1 com contorno sob o
logotipo completado pelo vizinho; luz do clima só no desenho, medida do painel de climas; pilhas
e mesa com o escondido completado pela própria peça; bomba sem as mangueiras pintadas).
- Feito: `assets/sprites/ref_hd/pit_pecas/` (9 poses + 6 itens, 1x e 1,5×, manifesto, SHA256).
- Feito (16h20): **carros de cima** 1:1 (`carro_cima_<id>.png`: 336×145, 342×136, 346×138,
  351×142), sem logotipo nem nome da marca. Achado: o logotipo e a moldura **não cobrem pixels
  do carro** — só encostam pela sombra escura; o corte remove o logotipo e, nas 5 linhas da borda
  de baixo sob ele, o pixel que destoa é copiado da coluna limpa vizinha (Q24). Completados:
  vermelho 66, branco 38, roxo 38, azul 140 px (no manifesto, `pixels_completados_Q24`). No azul
  fica uma linha escura de 1 px sob a ponta do aerofólio (sombra pintada).
- Medido para Q26/Q27 (painel do box, `pit_stop_conceito_referencia.png`, peças sobre a calçada,
  contorno preto): pilha esquerda x ~20–135, pilha direita x ~745–865 (cada uma = monte da frente
  com 2 pneus + monte de trás com 3; degrau ~27 px por pneu, face de cima ~13 px), bomba x ~400–475
  y ~470–590 (mangueira laranja atrás à esquerda e saindo da lateral direita para baixo), mesa
  vermelha com 2 garrafas x ~575–660 y ~500–585. Recorte pelo contorno (flood pela calçada, que
  não é escura). Na coreografia atual (`PitCrew`) o pneu novo já espera no chão ao lado do carro;
  decidido na **Q28**: enquanto o carro entra (`Pit.ENTERING`), cada mecânico tira um pneu da
  pilha (some dela nessa hora) e o põe no lugar do pneu novo; a troca segue a `PitCrew` atual.
- Medidas: no fundo recortado o centro do colchete fica em ~(527, 177), a calçada começa em
  y ~265; carros de cima ~336–351 × ~137 (cabem no colchete de 360). Painel do box (bomba,
  mesa, pilhas) em `pit_stop_conceito_referencia.png` x 10–870, y 470–600, sobre a calçada
  (recorte pelo contorno preto, não pelo fundo escuro).

**Próximo passo (pit):** 1) ~~carros de cima (Q24)~~ feito; 2) bomba, mesa e
pilhas (Q26/Q27), com estados 4→0 pneus e mesa vazia; 3) fator de luz por clima medido no painel
de climas (Q25); 4) `PitSceneHD` (ou demo `tools/demo_pit_hd.gd`) que **reaproveita a lógica da
`PitScene`/`PitCrew`** (tempo de trabalho e saída, estoque de nitro, `rig_level`, fluxo da
mangueira **pulsando** — pulsos que correm do galão ao bico e estufam o tubo só com fluxo, como `PitScene._update_fuel` (`hose_pulses`, `hose_bulge`), lembrete do usuário às 15h53 —, cravos/marcas no gelo, chuva, luzes; as cores da mangueira são **amostradas da mangueira pintada no painel do box** (contorno, corpo laranja, brilho), sem cor nova) com as posições da coreografia (px da arte
antiga, carro 30×20) mapeadas para o HD por escala por eixo (~5,7× em x, ~3,5× em y, centro
no colchete); 5) vídeo por clima (8) para o usuário auditar; 6) commit, push, HANDOFF, bundle.

**AGORA (17h15): lacunas pelo passo a passo — PARADO na ETAPA 2 (o usuário pediu para parar
e passar para outra conta).** Fluxo: o usuário gera no GPT (a **mesma conversa** que fez os
painéis), **uma etapa por vez**, e manda o resultado; o Claude confere (tamanho 1536×1024,
alinhamento ≤ 6 px, a mudança **medida** dentro da área) e responde "OK, próxima" (já com o
arquivo e o prompt da próxima) ou "refazer" (com o motivo e o prompt corrigido). Explique o
ciclo ao usuário com o arquivo, a seleção, o prompt colado na mensagem e o nome de volta (ele
pediu isso às 16h47). Do resultado entra **só** a área da máscara (resto bit a bit), com prova
"0 px fora". O usuário quer que **o GPT faça tudo**; código só recorta, alinha, volta a 1× e
cola na máscara (às 17h09 ele reprovou as fases 2/3 dos pneus feitas por deslocamento no código:
"gerou ruído").
- **Etapas (ver `PASSO_A_PASSO.md`):** 1–20 pneus girando (por carro: A traseiros fase 1 em
  trios, prompt T, vale só a coluna FASE 1; B/C traseiros fase 2/3 com **marquinhas rosa** na
  altura de cada sulco, prompt M, guia gerada por `tools/ref_hd/make_guides_tire_marks.py` a
  partir da fase 1 aprovada do carro; D/E rodas de lado fase 2/3, prompts L2/L3); 21–30 sujo
  grama/areia, faróis na freada/nitro, subida, descida (guias de 2 carros 1:1, seleção rosa);
  31 cubos de cima (lacuna 3); 32 ciclos da equipe (lacuna 2); lacuna 4 (estrada/céu/objetos)
  precisa de decisão do usuário antes (perguntar em seleção).
- **Feito:** ETAPA 1 (vermelho, traseiros fase 1) aprovada: GPT em
  `referencia_hd/4_gpt_lacunas/etapa01_vermelho_traseiros.png`; sobreposições da fase 1 em
  `assets/sprites/ref_hd/cars_lacunas/pneus/vermelho_<estado>_<ângulo>_fase1.png` (tamanho da
  célula, transparente fora da máscara de pneus; 0 px fora). Usuário decidiu (17h13) **manter
  essa fase 1**. Fases 2/3 por código: apagadas.
- **Próximo: ETAPA 2** = vermelho traseiros fase 2: anexar
  `referencia_hd/3_guias_para_edicao/lacuna1_carros/pneus_fases_gpt/lacuna1_pneus_vermelho_fase2_guia.png`,
  seleção nenhuma, prompt M com N=2, voltar como `etapa02_vermelho_traseiros_fase2.png`.
  Conferir: cada sulco na altura das marcas (alvos em `lacuna1_pneus_vermelho_marcas.json`,
  tolerância ~1 px a 1×). Depois ETAPA 3 (fase 3, guia `..._fase3_guia.png`), 4 (rodas de lado
  fase 2, `lacuna1_rodas_lado_vermelho_guia.png`, prompt L2), 5 (L3, sem anexo).
- **Falta escrever:** a montagem das fases 2/3 do GPT (como `tools/ref_hd/build_tire_phases.py`
  faz a fase 1: recorte do ladrilho, média 4×4 → 1×, só na máscara de pneus; adaptar para ler a
  guia de marcas e não deslocar nada) e a das rodas de lado e das etapas 21–32.
- **Tentativas reprovadas (não repetir):** (16h36) pneus na folha inteira — ~20 px, nada mudou;
  (16h54) "descer os sulcos" do painel — de trás eles são verticais, nada muda; (17h04) trios —
  o GPT repete a mesma altura nas 3 fases; (17h06) fases 2/3 deslocadas por código — ruído.
- Guias: `tools/ref_hd/make_guides_cars.py` (sujo/faróis/inclinação, máscaras disjuntas),
  `make_guides_tires3.py` (trios), `make_guides_tire_marks.py`, `make_guides_side.py`,
  `make_guides_crew_hubs.py`. Todas em `referencia_hd/3_guias_para_edicao/` (SHA256SUMS ok).

**Pit HD (pausado, commit `0f9e3b5`):** `assets/sprites/ref_hd/pit_box/` = bomba sem mangueiras
(0 px completados: as mangueiras ficam fora das colunas do corpo), mesa vazia (1256 px do tampo
completados com o vermelho da mesma linha + contorno de cima) + 2 garrafas (refazem o painel),
pilhas esq/dir com 5/4/3 pneus (o monte de trás desce um degrau de 24/23 px com a própria face
de cima; monte da frente intacto), medidor 0–5 barras (casas copiadas da 5ª apagada / 4ª acesa),
`luz_por_clima.json` (Q25, fator RGB medido no painel de climas). Layout escolhido (16h40):
**como no painel de climas** (bomba x~391–489, mesa N2O x~659–806, pilha esq cortada na borda,
2ª pilha entre bomba e mesa), só os pontos de espera mudam (`PitCrew.fueler_wait`/`nitro_wait`,
teste novo; 261 testes). Falta: a cena `tools/demo_pit_hd.gd` + vídeo dos 8 climas.

**Lacunas a completar depois do pit (pedido do usuário, 2026-11-15 16h06 — nada pode ficar faltando):**
Nenhuma existe nos painéis; cada uma precisa de imagem nova feita por **edição com seleção/máscara
sobre o painel original** (nunca "imagem nova no mesmo estilo": o gerador redesenha tudo). Para
cada uma: (a) o Claude prepara a guia (painel original + máscara rosa só na área nova, como em
`referencia_hd/3_guias_para_edicao/`) e o texto exato do pedido; (b) o usuário gera e anexa;
(c) o Claude aproveita **só a área mascarada**, prova "0 pixels diferentes fora dela" (como o
`merge_inpaint.py`) e recorta 1:1; (d) perguntar em seleção, com a recomendada marcada, antes de
usar qualquer resultado.
1. **Carros na corrida (folha A, 4 carros × 5 ângulos):** pneu girando (3 fases, linhas que
   descem, ritmo 0,28 troca/s por km/h, teto 50/s); inclinação em subida e em descida; carro
   sujo (grama/areia) e sujo freando; freada com faróis acesos; nitro com faróis acesos. Hoje: pneu
   parado, sem inclinação, estado por prioridade freio > nitro > faróis > normal (Q3).
2. **Equipe do pit:** ciclos completos de andar e de correr, e andar carregando pneu e garrafa
   N2O (vista de cima, mesmo traço das 9 poses). Hoje: 9 poses com deslocamento e espelho (Q6).
3. **Cubo da roda sem pneu, visto de cima, por carro (4):** hoje seria desenhado no estilo do
   painel (Q12); com a imagem, nada é desenhado à mão.
4. **Estrada, céu, serras e objetos de beira em alta fidelidade** (pista desenhada em 1024×448):
   hoje são os atuais ampliados 4× (Q8). Inclui os 8 climas e o clima novo **tarde** (Q7) na
   corrida.
Ao fim de cada item: commit, push da branch, HANDOFF atualizado, pasta do usuário pelo bundle, e
vídeo para ele auditar. Só então revisar a lista com o usuário e propor o merge (com aprovação dele).

## Onde paramos (tudo `done`, commitado e enviado)

- **Fatia vertical** (`.scratch/fatia-vertical/`): 01–09 `done`. 09 (2026-11-14): voltas, cronômetro, posições, chegada e fim no simulador (`hold/go`, `lap_completed`, `car_finished`, `race_finished`); `RaceFlow` (tela de local → sobrevoo → 3-2-1 → GO! → avisos de volta → chegada → "FIM DE CORRIDA", `race_over`); tela de local com mapa (`TrackMap`); `main.tscn` com `intro = true`, `--intro` nas prévias; prévia da chegada `tools/preview_finish.gd`. 08 (2026-11-14): 20 carros no simulador (jogador em 20º, rival MAX FAGULHA em 19º ao lado, 18 pilotos IA com nomes inventados), `AiDriver` (linha com ruído, desvio, nitro em reta, pit com < 20% de tanque), rival com ritmo 1,05 e rubber-band ±4%, batida entre carros ×0,42 com empurrão; pelotão desenhado nas duas metades (tamanhos prontos `cars/<id>_far.png`, `CarSheet.far_sizes`), câmera de baixo segue o rival, pit do rival na metade de baixo; `--autopilot` agora usa o piloto da IA (`--autopilot=<x>` continua o simples); `--field=1` corre sozinho. Depois (pedido do usuário): pelotão com as **mesmas luzes do seu carro** (halo, freio, chama e reflexo do nitro, facho do farol no chão), **câmbio do rival pela dificuldade** (`TuningData.difficulty`: fácil AUTO, normal/difícil MANUAL; `--difficulty=`), **ordem de desenho como no original** (pelotão recortado pelos objetos de beira mais perto; verificado no emulador) e o AUTO agora **reduz** marcha depois de batida. Detalhes no próprio ticket. 05 (2026-11-14): `CarState.fuel`, sinal `fuel_empty`, consumo ∝ velocidade, `--fuel=<un>` na cena. 07 (2026-11-14): `CarState.pit` (ENTERING/REFUELING/LEAVING), sinais `pit_entered`/`pit_exited`, `PitScene` na metade de cima; sair antes = soltar e apertar o acelerador; prévia `tools/preview_pit.gd [--early]`. Do 14, os 4 carros prontos (faltam tamanhos para rivais, checagem de âncora no `--verify`, cena de pit, fonte do HUD).
- **Mundo vivo** (`.scratch/mundo-vivo/`): 08 `done`. 05 (túneis) tem só a luz; falta o desenho.
- **Carros**: 4 modelos (`tools/art/car_model.gd` + `car_art.gd`, folhas `cars/<id>_rear.png`, `resources/cars/<id>.tres`): **vermelho** (2 pares de escapes), **branco** (2), **roxo** (4 no meio), **azul** (1). `--car=<id>`.
- **Regras de luz acordadas com o usuário (não mudar sem ele pedir):**
  - Farol: escuro, noite, tempestade, túnel. Apagado: dia, chuva, gelo.
  - Lanternas (lente acesa + halo fraco): escuro, noite, chuva, tempestade, túnel, **gelo à noite**; gelo de dia apagadas (pedido do usuário, 2026-11-14).
  - **Freada**: lente vermelho forte + **halo forte**, sempre (de dia também).
  - **Nitro não acende as lanternas** em nenhum momento (nem lente, nem halo).
  - Postes acesos (lâmpada + luz no chão) onde o farol acende: noite, escuro, tempestade, túnel; não apagam com o carro andando (`RoadView.lamp_hidden_px`).
  - Escuro e noite iguais (decisão do usuário).
  - Nitro: um reflexo embaixo de cada chama; 4 escapes = chama maior no meio de cada par + reflexo maior (`CarSheet.paired_exhausts`, `nitro_flame_wide`, `nitro_glow_wide`); 2 e 1 escape como estão.
- **Proporção do pneu** (2026-11-14, pedido do usuário): base da carroceria `sill_y = 5.5` (era 7); para-choque, difusor, escapes e ponto da chama relativos a ela. Pneu à mostra 19–21% da altura (original ~13%, medido no emulador); `tests/unit/test_car_art.gd`. Comparação: `carros_antes_agora.png`.
- **Pit**: carro visto de cima = mesmo modelo 3D do carro (`render_top`, CarSheet `top_*`); coreografia `PitCrew` com 4 pneus, mangueira em curva e troca de garrafa; **nitro recarrega no pit** (2 garrafas por corrida, mesa com cheias/vazias); o pit acompanha o clima (postes, farol, chuva, neve, marcas e cravos). Clima novo `gelo_noite`. Último polimento: carros de cima com faróis, lanternas, vincos, frestas, tampa do combustível e grelhas; tanque do box com visor que esvazia; mangueira com contorno/corpo/brilho que estufa em pulsos com o fluxo.
- **Pneu**: 3 fases com linhas que descem, ritmo do original (0,28 troca/s por km/h, teto 50/s) — `docs/referencia/analise-top-gear.md` §5.1.
- **Túnel**: `SegmentData.tunnel`, `TrackData.mark_tunnel`; `race.gd` põe `resources/weather/tunel.tres` na metade cuja câmera está no túnel. Prévia: `--tunnel=a:b`. Las Vegas não tem túnel.
- **Testes:** 250 GUT passando; `smell_check` 0; arte: determinismo, paleta (92 cores), emenda ok.
- **Último vídeo aprovado para revisão:** `revisao_sincronizada.mp4` (grade 7 cenários × 4 carros, mesmo quadro, normal + câmera lenta). Como refazer: seção "Vídeo de revisão" abaixo.

## Próximo passo

1. **Ticket 10 da fatia** (HUD completo), com TDD: um HUD por metade (256×112): mini-mapa (`TrackMap.points` + `point_at` já prontos), barra de rotação, velocidade km/h/mph, cronômetro (`RaceFlow.clock(sim.race_time_s())`), combustível (pisca < 25%), nitros, marcha AUTO/MANUAL, posição (`sim.place_of`); avisos já existem em `TopBanner`/`BottomBanner` (passar para o HUD). Hoje `CarLabel`/`RivalLabel` são provisórios. Depois: ticket 11 (resultados, ligado em `Race.race_over`).
2. Som do pit (e do resto) entra no ticket 12 (áudio). O túnel usa a luz do túnel em qualquer clima (sem neve dentro): confirmar com o usuário se o gelo deve continuar dentro do túnel.
3. Pendências do code-review (não bloqueiam): `_single_pipe` por coordenada (podia ser campo da `CarSheet`); `race.gd` gordo (`_follow_car`); linha 1 sem uso em `_car_maps_texture`; cena de pit sem clima/som; entrada do pit lane sem parede de pneus.
4. A volta de Las Vegas tem ~23 s no piloto automático (original ~45 s): 3 voltas gastam só 30% do tanque. Rever com o usuário quando o traçado ganhar a distância do original.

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

## Vídeos para rever (na pasta do usuário, fora do git)

| Arquivo (`C:\Users\Jose\Documents\TOP_RACER\...`) | O que mostra | Como refazer |
|---|---|---|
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
| `scripts/track/` | `TrackData`, `SegmentData`, `RoadsideObject`, `TrackBuilder` (scatter_mix, row), `tracks/las_vegas.gd` |
| `scripts/render/` | `RoadProjection` (puro), `RoadRenderer` (pista **linha a linha**, listras de 2,5 m), `RoadsideRenderer` (sprites em retângulo de pixels inteiros + sombra), `SpriteSizes` (tamanhos prontos em 1:1), `RoadView` (uma metade: fundo, pista, objetos, efeitos, clima), `WeatherPreset`, `Lightning`, `RoadTheme`, `BackdropLayer`, `RoadViewSettings` |
| `scripts/art/` | `TopRacerPalette` (92 cores, 5 bits/canal, **cada RGB único**), `PixelCanvas` (com `reduced`, `pieces`), `PixelFont` |
| `scripts/scenes/` | `race.gd` (tela dividida, dono do simulador, cada `RaceHalf` segue o seu carro — jogador em cima, rival embaixo —, troca de clima; `--autopilot[=x]`, `--gearbox=manual`, `--weather=`, `--field=`), `player_car_view.gd` (quadro por virada/inclinação, partículas nos pontos da `CarSheet`, chamas, halos, reflexo do nitro; só lê o `CarState`), `thunder.gd` |
| `scenes/` | `main.tscn` → `race.tscn` (TopView/BottomView, SubViewport 256×112) → `road_view.tscn` (+ `CarLayer/PlayerCar` = `player_car.tscn` na metade de cima) |
| `shaders/` | `palette_swap.gdshader` (clima por tabela de consulta; faróis; luz dos postes; clarão; reflexo molhado), `heat_haze.gdshader` |
| `tools/art/` | `gen_sprites.gd`, `car_model.gd` (render dos carros), `car_art.gd`, `make_car_sheet.gd`, `desert_background.gd`, `desert_props.gd`, `make_desert_theme.gd`, `make_weathers.gd`, `check_palette.gd`, `check_tiling.gd`, `generate.ps1`/`generate.sh` |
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
- **Rever o original no emulador** (só comportamento e proporção; a REA **não** aceita 65816, só 6502). Se o PyPI estiver bloqueado (como em 2026-11-14): `git clone --depth 1 https://github.com/Farama-Foundation/stable-retro /tmp/stable-retro`, comentar no `CMakeLists.txt` todos os `add_core(...)` menos o `snes`, `cmake -S . -B build -DBUILD_TESTS=OFF -DBUILD_FBNEO=OFF -DBUILD_N64=OFF && make -C build -j2 stable_retro`, copiar `build/stable_retro/_retro.so` e `build/stable_retro/cores/*` para `stable_retro/`, envolver o `import RetroEnv` do `__init__.py` num try (sem gymnasium) e rodar com `PYTHONPATH=/tmp/stable-retro`. Senão: `pip install stable-retro numpy pillow`, copiar `tools/analise-original/{emu,vis,vis2,race}.py` para uma pasta à parte e rodar com `TG_ROM=<rom anexada>` (`new_race`, depois `campaign.wait_go(E)` para esperar a largada, depois `E.step(['X',...])` acelera e `E.screen()`; velocidade em `0x1E5A` ≈ km/h × 38). Rodar com `PYTHONPATH=<pasta dos scripts>`.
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
- Pit (2026-11-14): o chão passa pela troca de paleta do clima (`pit_weather.gdshader`, com BackBufferCopy antes) e o carro/equipe/objetos ficam numa camada própria com `palette_swap_sprite` (cores do carro no clima) — o mesmo esquema da pista, sem bugs. Chuva/neve com `CPUParticles2D` (o smell_check reclama de `queue_redraw` todo quadro). Mangueira: `Line2D.width_curve` animado, sem redesenhar à mão.
- Ticket 08: o grid fica na reta de chegada; prévia que põe um carro ali no quadro 1 bate no grid parado (esperar o pelotão sair, ou `field_size = 1`). Testes de cena que contam quadros headless rodam mais rápido que 1/60 s por quadro: medir por tempo (`wait_seconds`). O pelotão do original larga em filas quase encostadas: 6 m entre filas.
- Mexer no renderizador dos carros (`car_model.gd`): conferir que `assets/sprites/cars/*_rear.png` saem **idênticos byte a byte** (`sha256sum` antes e depois); a vista de cima tem detalhes só dela (`_details_top`).
- Um efeito de luz novo num clima precisa de `lit_map` diferente do `palette_map` (no `escuro` o `lit_map` era igual à noite: farol ligado não mostraria nada). O teste compara a luminância.

## Prompt de retomada (cole na nova sessão)

Retomar o **experimento** (branch `experiment/high-fidelity-pixel-art`, não o ticket 10):
```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER (pasta C:\Users\Jose\Documents\TOP_RACER) e siga o
"Começo rápido", lendo só o necessário. Responda sempre em português do Brasil.
Continue o EXPERIMENTO na branch experiment/high-fidelity-pixel-art (clone nela com
git clone --depth 1 -b experiment/high-fidelity-pixel-art; minha pasta local já está nela).
Leia a seção "Experimento em andamento" do HANDOFF (o bloco "AGORA (17h15)"),
referencia_hd/3_guias_para_edicao/PASSO_A_PASSO.md e referencia_hd/README.md.
Permissão total nesta máquina e no git (commit, push, branch, fetch, pull; instalar Godot 4.7.2
Linux, pip, ffmpeg; apagar na minha pasta: peça a permissão de apagar uma vez, antes de qualquer
git nela). Rode os testes GUT headless (261 devem passar). Nunca faça merge na main sem minha
aprovação. Regra inegociável: os painéis em referencia_hd/1_originais são a arte, idêntica —
sem redesenhar, reduzir, recolorir, mesclar ou distorcer; confira os SHA256SUMS antes de usar.
Antes de qualquer alteração ou conflito, pergunte em seleção COM a opção recomendada marcada.
Estamos nas LACUNAS, pelo passo a passo guiado: o GPT faz tudo, uma etapa por vez. Me passe a
ETAPA 2 pronta (arquivo para anexar, seleção, prompt colado na mensagem, nome do arquivo de
volta); quando eu mandar o resultado, confira com medida (tamanho, alinhamento, mudança dentro
da área, 0 px fora) e diga "OK, próxima" com a etapa seguinte ou "refazer" com o prompt
corrigido. Não desloque nem desenhe pixels por código no lugar do GPT. O pit HD continua
pausado até as lacunas acabarem. Ao fim de cada etapa aprovada: commit, push da branch, HANDOFF
atualizado e minha pasta pelo bundle (nome novo a cada vez). Relate lacunas e diferenças de
pixel; nunca diga "100% pronto" sem prova.
```

Retomar o fluxo normal na `main` (ticket 10; o HANDOFF da `main` está intacto, commit `87183df`):
```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER (pasta C:\Users\Jose\Documents\TOP_RACER) e siga-os,
lendo só o necessário para poupar tokens. Responda sempre em português do Brasil.
Você tem permissão total nesta máquina e no git, sem perguntar: commit, push, branch, merge,
fetch e pull; baixar e instalar o que precisar (Godot 4.7.2 Linux, JDK, Ghidra, pip); usar
REA, Ghidra e o emulador; apagar arquivos na minha pasta (peça a permissão de apagar uma vez,
antes de qualquer git nela, para não sobrar .lock). Siga o "Começo rápido" do HANDOFF: clone o
repo, instale o Godot, rode os testes GUT headless e confirme que os 250 passam. Depois faça o
ticket 10 da fatia vertical (HUD completo) com TDD, simule, me mande prévias em vídeo, faça
code-review, marque o ticket como done, faça commit e push, atualize o HANDOFF e minha pasta
local pelo bundle, e siga para o próximo ticket.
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
