# HANDOFF — TOP_RACER (retomar em outra conta sem perder nada)

Atualizado em 2026-11-13. Este arquivo é a **fonte única** para uma sessão nova (qualquer conta) continuar exatamente de onde paramos. Ele não repete o que já está nos outros documentos: aponta para eles.

## Onde paramos

- **Fase 0 (preparação) concluída.** O grill-me está fechado e as 4 decisões abertas foram respondidas (ver `docs/grill-me/sessao-01-respondida-com-rea.md`, seção "Respostas do usuário").
- **Fase 1 (fatia vertical) em andamento.** Tickets **01** (simulador + TuningData + GUT), **02** (dados de pista Las Vegas) e **03** (render pseudo-3D, tela dividida) estão `done`, com 42 testes GUT passando no headless. A arte do deserto do ticket 14 foi antecipada (pipeline do `scanline-racer` portado, pista desenhada linha a linha com listras de 2,5 m calibradas pela referência gravada, palha seca, poeira e calor; ver `assets/sprites/README.md`). Pedidos grandes (hora do dia, faróis, clima, partículas do carro, túneis, montanha japonesa, carros) estão em `.scratch/mundo-vivo/` como fase 2b; a prévia visual de 6 climas (F2 troca) já existe — ver o mapa dessa pasta.
- **Próximo passo exato:** ticket **04** (carro dirigível, centrífuga, fora da pista) em `.scratch/fatia-vertical/issues/`.
- **Clipe de verificação visual** (Linux): `xvfb-run -a godot --path . --rendering-driver opengl3 --write-movie /tmp/mv/f.png --fixed-fps 60 --quit-after 600`.
- **Como trabalhar a partir do Claude (nuvem):** clonar o repo, rodar o GUT com o Godot 4.7.2 Linux headless (`-s addons/gut/gut_cmdln.gd -gexit`), commitar e dar push no clone; no Windows, `git pull`. O git da pasta local não tem credenciais no ambiente do Claude.
- **Emulação do original:** `tools/analise-original/` roda direto num Linux com `pip install stable-retro numpy pillow` (testado em 2026-11-13: estados de menu + corrida completa de Las Vegas em ~10 s, vídeo/áudio/telemetria batendo com a análise). A REA/Ghidra **não** abre a ROM: o processador 65816 do SNES não é suportado.

## Leia nesta ordem (e só o necessário)

1. `CLAUDE.md`: regras do projeto, decisões fechadas e fluxo.
2. `docs/PLANO_MESTRE.md`: visão, números-alvo, decisões, roadmap e tickets.
3. O ticket que for implementar, em `.scratch/fatia-vertical/issues/NN-*.md`, e a `spec.md` da mesma pasta.
4. Só quando o ticket pedir: `docs/referencia/analise-top-gear.md` (números do original), `docs/adr/*`, `GLOSSARY.md`.

## Skills sugeridas para a próxima sessão

- `implement` (por ticket). Ela chama `tdd` e, no fim, `code-review`.
- `godot-testing` (GUT headless) e `godot`, para a seção "Godot structure" dos tickets.
- `pseudo3d-road` (tickets 02, 03, 04, 07), `godot-genre-racing` (08–11; ignorar VehicleBody3D) e `rfxgen` (12).
- `handoff` ao encerrar uma sessão longa, para atualizar este arquivo.

## Como retomar numa conta nova (passo a passo)

1. **Abra o projeto.** Na mesma máquina, use `C:\Users\Jose\Documents\TOP_RACER`. Em outra máquina: `git clone https://github.com/josefralmeidaads/top-racer` (privado).
2. **Node da REA:** rode `nvm use 24.22.1`. A versão está no `.nvmrc`. Rode `nvm install 24.22.1` antes, se ainda não tiver essa versão.
3. **Skills no Claude Code**, rodando no PowerShell, na raiz do projeto:
   ```powershell
   New-Item -ItemType Directory -Force .claude\skills | Out-Null
   Copy-Item -Recurse -Force .agents\skills\* .claude\skills\
   ```
4. **REA na conta nova** (o registro MCP fica no seu usuário do Windows; refaça se a conta ou a máquina mudar):
   `npx rea-agents setup`. Marque Claude Code, VS Code e Copilot CLI, **sem** o Claude Desktop. Depois rode `npx rea-agents doctor`.
5. **Ghidra (opcional, só para análise nativa):** `powershell -ExecutionPolicy Bypass -File .\setup-ghidra.ps1`.
6. **Git:** depois do push inicial, confira com `git status`. O resultado deve ser "nothing to commit". Se a pasta local ainda não estiver ligada ao GitHub:
   ```powershell
   git remote add origin https://github.com/josefralmeidaads/top-racer.git
   git fetch origin
   git branch -u origin/main main
   ```
7. **Godot:** rode `. .\tools\godot-path.ps1; & $GodotBin --headless --path . --quit`. Deve terminar sem erro.
8. Abra o Claude Code na pasta e cole o **prompt de retomada** abaixo.

## Prompt de retomada (cole na conta nova)

```
Leia HANDOFF.md e CLAUDE.md do TOP_RACER e siga-os. Responda sempre em português do Brasil.
Rode /implement no ticket .scratch/fatia-vertical/issues/01-simulador-e-tuning-base.md
(teste primeiro com GUT headless). Ao terminar: code-review, marcar o ticket como done,
commit com a mensagem "ticket 01: ..." e push. Depois faça o mesmo com o ticket 02.
```

## Fora do git (só nesta máquina; não se perde, mas não viaja)

| Pasta | O que é | Se faltar em outra máquina |
|---|---|---|
| `referencia/original/` | 32 vídeos, 28 imagens, 32 CSV de telemetria (207 MB) | Refazer com `tools/analise-original/` + a sua ROM; os números já estão na análise |
| `tools/ghidra_12.2_PUBLIC`, `tools/jdk-25.0.5+8` | Ghidra + JDK portátil | Rodar `setup-ghidra.ps1` depois de baixar de novo |
| `Top_Gear_(USA).sfc`, `Top_Gear.zip` | a sua ROM | Nunca versionar (ADR-0002) |

## Cuidados para não causar bugs

- **Não versionar** a ROM, `referencia/original/`, `tools/ghidra_*`, `tools/jdk-*` nem `.godot/`. O `.gitignore` já cobre tudo isso.
- `tools/` e `referencia/original/` têm `.gdignore`, para o Godot não importar milhares de arquivos.
- **Não trocar o Node com `nvm use 22`**: o registro da REA aponta para `C:\nvm4w\nodejs`.
- O render deve suportar **altura variável**: a tela é sempre dividida, com 2 metades de 112 linhas (ADR-0005).
- Tuning **só** em `TuningData` (ADR-0003). Lógica **só** no simulador puro (ADR-0004).
- Arte e música **só** geradas por nós (ADR-0006/0007). Nada vindo do original.
