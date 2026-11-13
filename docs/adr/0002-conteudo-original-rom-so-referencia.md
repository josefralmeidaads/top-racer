# ADR-0002: Conteúdo 100% original; o jogo de referência só fornece medições

**Status:** aceita

## Contexto
O TOP_RACER é inspirado num jogo comercial de 1992. O projeto é privado, educacional e sem venda.

## Decisão
- Nada extraído da ROM entra no projeto: nem gráficos, sons, música, textos, traçados copiados ponto a ponto, nomes de pilotos ou marca.
- O que usamos do original são **regras e números medidos** (aceleração, consumo, tempos, estrutura de campanha), registrados em `docs/referencia/analise-top-gear.md`.
- As capturas (vídeos, imagens, telemetria) ficam em `referencia/original/`, **ignorada pelo git**, só para consulta local.

## Consequências
Arte, áudio e pistas são produzidos por nós (ver Q15, Q16 e Q19 no grill-me).

## Nota (2026-11-13, Q19)
Por decisão do usuário, as **cidades, os países, as distâncias por volta e o número de voltas** seguem os do original (fatos listados na análise §10). Os **traçados** são recriados por nós em `TrackData`, a partir da forma do mapa mostrada na tela de local. Sem dados extraídos da ROM, e o resto do conteúdo continua 100% próprio.
