# Ferramentas de análise do jogo original (privado, educacional)

Scripts Python usados em 2026-11-13 para medir o Top Gear (SNES) por **emulação**. Os números saíram daqui e estão em `docs/referencia/analise-top-gear.md`. **Nenhum resultado destes scripts entra no jogo** (ADR-0002).

## Requisitos
- Python 3.10+ com `pip install stable-retro numpy pillow` (traz o core snes9x) e `ffmpeg` no PATH.
- A ROM **sua**, fora do git (ex.: `Top_Gear_(USA).sfc` na raiz, ignorada pelo `.gitignore`).
- Os scripts foram escritos para rodar numa máquina Linux: ajuste o caminho da ROM em `emu.py` (`rom=`) e a pasta de saída (`out/`).

## Arquivos
| Script | O que faz |
|---|---|
| `emu.py` | Wrapper do emulador: passo, botões, screenshot, áudio, leitura/escrita de RAM, atalho de menu `new_race()` |
| `vis.py` / `vis2.py` | Piloto automático por visão (detecta o asfalto; `vis2` aprende as cores da pista na largada) |
| `race.py`, `race3.py` | Corrida com log de telemetria (velocidade, combustível, marcha, posição) |
| `campaign.py` | Encadeia corridas da campanha (largada → corrida → resultados) |
| `catalog.py` | Pula para cada uma das 32 pistas via `$7E1F06` e grava vídeo + áudio + telemetria |
| `cars.py` | Mede 0–100, trocas de marcha e consumo dos 4 carros |

Mapa de RAM usado: ver a análise, §11.

Para repetir o catálogo, gere antes os estados `st_menu.bin`/`st_opts_ready.bin` navegando os menus com `emu.py` (ver a análise, §3).
