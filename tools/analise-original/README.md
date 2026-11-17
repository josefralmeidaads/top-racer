# Ferramentas de análise do jogo original (privado, educacional)

Scripts Python que mediram o Top Gear (SNES) por **emulação** em 2026-11-13. Os números estão em `docs/referencia/analise-top-gear.md`. **Nenhum resultado entra no jogo** (ADR-0002). A REA não lê o código do SNES (processador 65816); por isso a medição é feita assim: jogando no emulador e lendo a RAM.

## Rodar no Windows (VS Code + Claude Code) — pelo WSL

O emulador (`stable-retro` com o núcleo snes9x) roda em Linux. No Windows, trabalhe no **clone do WSL** (`~/top-racer`), aberto no VS Code pelo WSL: o passo a passo está em `docs/ambiente-wsl.md`. Depois do `bash tools/wsl/setup.sh`, no terminal do VS Code (que já é o Ubuntu):

```bash
cd ~/top-racer/tools/analise-original
PY=~/.venv-topracer/bin/python
$PY emu.py            # uma vez: cria out/st_menu.bin e out/st_opts_ready.bin
$PY catalog.py 0 1    # pista 0: vídeo + áudio + telemetria em out/cat/
$PY cars.py           # 0–100, trocas de marcha e consumo dos 4 carros
```

A ROM vem de `TG_ROM`: o setup usa `Top_Gear_(USA).sfc` na raiz do clone (`~/top-racer`, disco do Linux, mais rápido) se ela existir, senão a da pasta do Windows (`$TOPRACER_WIN`); sem a variável, o padrão é `../../Top_Gear_(USA).sfc`. A ROM e o `Top_Gear.zip` estão no `.gitignore` e nunca vão para o git (ADR-0002). As saídas vão para `tools/analise-original/out/`, ignorada pelo git. Uma corrida leva cerca de 15–30 s.

Do PowerShell, sem abrir o VS Code: `wsl -d Ubuntu bash -lc "cd ~/top-racer/tools/analise-original && ~/.venv-topracer/bin/python cars.py"`.

**No Claude Code:** peça, por exemplo, *"rode `catalog.py 0 1` como no README de tools/analise-original e me mostre o resumo"*. O agente roda os mesmos comandos no terminal do WSL e abre os PNG para comparar.

## Arquivos

| Script | O que faz |
|---|---|
| `emu.py` | Wrapper do emulador: passo, botões, screenshot, áudio, RAM (ler/`poke`), `new_race()`; `python emu.py` cria os estados de menu |
| `vis.py` / `vis2.py` | Piloto automático por visão (`vis2` aprende as cores do asfalto na largada) |
| `race.py`, `race3.py` | Corrida com log de telemetria |
| `campaign.py` | Largada → corrida (vídeo+áudio+log) → resultados |
| `catalog.py` | Pula para a pista N via `$7E1F06` e grava a corrida inteira |
| `cars.py` | Mede 0–100, trocas de marcha e consumo dos 4 carros |
| `setup_wsl.sh` | Atalho para `tools/wsl/setup.sh` (ambiente WSL completo, com este venv) |

Mapa de RAM: ver a análise, §11. Botões (controle tipo A): X acelera, Y freia, A nitro, R/L marcha.
