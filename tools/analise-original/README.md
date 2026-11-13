# Ferramentas de análise do jogo original (privado, educacional)

Scripts Python que mediram o Top Gear (SNES) por **emulação** em 2026-11-13. Os números estão em `docs/referencia/analise-top-gear.md`. **Nenhum resultado entra no jogo** (ADR-0002). A REA não lê o código do SNES (processador 65816); por isso a medição é feita assim: jogando no emulador e lendo a RAM.

## Rodar no Windows (VS Code / Claude Code) — via WSL

O emulador (`stable-retro` com o núcleo snes9x) roda em Linux. No Windows, use o **WSL**.

1. **Instalar o WSL** (uma vez, PowerShell como Administrador, depois reinicie):
   ```powershell
   wsl --install -d Ubuntu
   ```
2. **Preparar o ambiente** (uma vez, no PowerShell, na raiz do TOP_RACER):
   ```powershell
   wsl -d Ubuntu bash tools/analise-original/setup_wsl.sh
   ```
3. **Criar os estados de menu** (uma vez; gera `out/st_menu.bin` e `out/st_opts_ready.bin`):
   ```powershell
   wsl -d Ubuntu bash -lc "cd tools/analise-original && ~/.venv-topracer/bin/python emu.py"
   ```
4. **Medir**. Exemplos:
   ```powershell
   # catálogo de pistas (índice inicial, índice final exclusivo): vídeo + áudio + telemetria em out/cat/
   wsl -d Ubuntu bash -lc "cd tools/analise-original && ~/.venv-topracer/bin/python catalog.py 0 1"
   # 0–100, trocas de marcha e consumo dos 4 carros
   wsl -d Ubuntu bash -lc "cd tools/analise-original && ~/.venv-topracer/bin/python cars.py"
   ```

A ROM é lida de `Top_Gear_(USA).sfc` na raiz do projeto (variável `TG_ROM` muda o caminho). As saídas vão para `tools/analise-original/out/`, ignorada pelo git. Uma corrida leva cerca de 15–30 s.

**No Claude Code:** peça, por exemplo, *"rode no WSL `catalog.py 0 1` como no README de tools/analise-original e me mostre o resumo"*. O agente usa os mesmos comandos `wsl -d Ubuntu bash -lc ...`.

## Arquivos

| Script | O que faz |
|---|---|
| `emu.py` | Wrapper do emulador: passo, botões, screenshot, áudio, RAM (ler/`poke`), `new_race()`; `python emu.py` cria os estados de menu |
| `vis.py` / `vis2.py` | Piloto automático por visão (`vis2` aprende as cores do asfalto na largada) |
| `race.py`, `race3.py` | Corrida com log de telemetria |
| `campaign.py` | Largada → corrida (vídeo+áudio+log) → resultados |
| `catalog.py` | Pula para a pista N via `$7E1F06` e grava a corrida inteira |
| `cars.py` | Mede 0–100, trocas de marcha e consumo dos 4 carros |
| `setup_wsl.sh` | Instala Python, ffmpeg e `stable-retro` num venv do WSL |

Mapa de RAM: ver a análise, §11. Botões (controle tipo A): X acelera, Y freia, A nitro, R/L marcha.
