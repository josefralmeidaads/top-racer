# Experimento — nova identidade visual em alta fidelidade (pixel art HD)

> **Atualização 2026-11-15, 15h:** esta primeira versão (arte reinterpretada por script) foi
> **rejeitada** pelo usuário por perder a qualidade dos painéis. O caminho atual é usar os
> próprios painéis 1:1 — ver `HANDOFF.md` ("Experimento em andamento"),
> `docs/grill-me/2026-11-15-identidade-paineis.md` e `referencia_hd/README.md`.

Branch `experiment/high-fidelity-pixel-art` (base `main` @ `87183df`). Ticket 10 **pausado**:
nada do HUD foi feito aqui. Estado: **fatia vertical (Fase D) pronta para aprovação visual**;
produção em massa (outros 3 carros, todos os climas, pit completo) só depois da aprovação.

## Ligar e desligar (reversível, sem duplicar simulador ou regras)

- Linha de comando: `godot --path . -- --art=hd` (ou `--art=classic`). Vale também nas prévias
  (`tools/preview_*.gd ... -- --art=hd`).
- Project Settings: `top_racer/art/identity` = `hd` ou `classic`. Padrão: **classic** (nada muda
  para quem não liga a chave).
- Código: `ArtIdentity` (`scripts/art/art_identity.gd`). Troca só arquivos de arte: a folha do
  carro (`resources/cars_hd/<id>.tres`) e as texturas do pit com o mesmo nome em
  `assets/sprites/hd/`. Carro sem arte HD continua com a original no modo HD.

## Gerar e validar

```bash
GODOT=godot tools/art/generate_hd.sh --verify   # PNGs, importação, folhas, determinismo, paleta
```
Prévias: `tools/art/preview_hd.gd` (vista de trás) e `tools/art/preview_hd_top.gd` (de cima).
Testes: `tests/unit/test_hd_identity.gd` (10). A arte original continua byte a byte igual.

## Decisões técnicas (medidas, não suposições)

1. **Tamanho do carro.** O carro do jogo tem ~50×29 px (o Top Gear original ~48×30). A F40 das
   referências tem ~95×60 px de arte: lanternas de ~12 px de diâmetro não cabem em 50 px. A HD
   usa **2 px por unidade do modelo**: carro ~100×60 px, quadro **176×80** com o pé em **(88, 74)**
   (era 88×44 / (44, 41)). Quadro e âncora são dados da `CarSheet`: câmera, colisão, física e
   tuning **não mudaram**. Efeito colateral para julgar no vídeo: o carro maior cobre mais pista
   logo à frente (como nos painéis "Deserto dia/Noite" das referências).
2. **Mesmo pipeline (ADR-0006).** Modelo 3D nosso renderizado por script, determinístico
   (`tools/art/car_hd.gd`), com passes de acabamento: rampa de 8 tons, volume "almofada" por
   painel, filete especular, reflexo diagonal, oclusão sob o aerofólio, e os detalhes da traseira
   como **decalques vetoriais no plano da traseira** (lanternas redondas com aro/lente/anel/miolo,
   tela, placa, refletores, aletas, escapes cromados), que ficam redondos em todos os quadros.
   Câmera 10° (era 7°) para aparecer o topo do aerofólio e a persiana do vidro.
3. **Paleta.** +5 cores **no fim** (92 → 97): `hd_red_deep`, `hd_red_mid`, `hd_red_spec`,
   `hd_lamp_core`, `hd_tail_core`. Nenhum índice antigo mudou; os mapas de clima foram
   regenerados e as 92 primeiras entradas de todos os mapas ficaram iguais (verificado).
   O miolo da lanterna (`hd_tail_core`) acende pelo clima junto com as lanternas.
4. **Faróis.** O facho nasce acima do teto do carro HD (lição do HANDOFF); por isso começa mais
   alto na tela.
5. **Pit.** Vista de cima HD a 0,9 px/unidade com o comprimento esticado 1,2× (a F40 de cima é
   longa e baixa) — quadro 100×54; a `PitCrew` já lê metades e rodas da folha. Mecânico HD 20×24
   (corpo em 10,15; a cena desloca −3 px), 9 poses na ordem de `PitCrew.Pose`.
6. **Sem marcas.** Nenhum logotipo ou nome de marca na arte; a identificação vem da silhueta e
   dos detalhes. Para um lançamento comercial, o uso do desenho de carros reais (trade dress)
   precisaria de avaliação jurídica — risco registrado, não resolvido aqui.

## Cobertura da fatia (Fase D)

| Item do gate | Estado | Onde ver |
|---|---|---|
| F40 traseira normal | feito (5 viradas × 3 inclinações × 3 fases × 4 variações) | auditoria01 |
| F40 freando com halo forte | feito (núcleo branco-amarelo, lente laranja, anel vermelho) | auditoria01 |
| F40 à noite (lanternas, halo, facho) | feito | auditoria01 |
| F40 nitro, 2 chamas (1 por par) + reflexo | feito (efeitos HD próprios) | auditoria01 |
| F40 vista de cima no pit (16 máscaras de roda) | feito (v1, refinar volume) | auditoria02 |
| Mecânico HD: parado, pegar/carregar pneu, instalar (parafusadeira), abastecer | feito | auditoria02 |
| Pneu normal e com cravos | feito | auditoria02 (gelo) |
| Pit noturno com postes e luz no chão | feito (postes HD duplos; poça de luz do shader existente) | auditoria02 |
| F40 de longe (adversário) | gerado, não revisado em vídeo | — |

## Lacunas conhecidas (para depois da aprovação)

- **Carros branco, roxo, azul**: sem arte HD (o modo HD usa a original para eles). Mistura de
  tamanhos se um rival não-HD aparecer ao lado da F40 HD.
- **Pit**: tanque/bomba de combustível, mesa e garrafas N2O, bico e mangueira ainda são da arte
  original; faltam poses novas pedidas (correr, agachar, retirar pneu, limpar cubo, sinalizar,
  manipular nitro) — a coreografia atual só usa as 9 poses existentes.
- **Partículas** (fumaça, areia, água, neve) continuam no tamanho original: pequenas perto do
  carro 2×.
- **Vista de cima**: volume ainda simples comparado à referência.
- **Climas**: revisados só árido, noite (corrida) e árido/noite/gelo (pit). Faltam chuva,
  tempestade, gelo noite, escuro, túnel e tarde (tarde não é preset aprovado).
- Câmera do pit: mecânicos da fileira de cima ficam colados na linha do muro.

## Inventário dos pacotes recebidos

**Pacote novo** (`TOP_RACER_IDENTIDADE_VISUAL_ALTA_FIDELIDADE.zip`): `referencias/*.png` (4 painéis
1536×1024 / 1672×941) → **referência visual** (pôsteres com texto, molduras e logotipos; não
importáveis); `crew_reference_9x16_referencia.png` → **placeholder antigo**, substituído pelo
mecânico HD; `arte_gerada/carros_sprite_sheet_CONCEITO_ALTA_QUALIDADE.png` (1199×1312, RGB sem
transparência, fundo branco) → **incompatível** como folha, usado só como direção; prompt,
LEIA-ME e MANIFESTO → **documentação**; ZIP do pacote anterior → auditado abaixo.

**Pacote anterior** (`PACK_ANTERIOR_COMO_REFERENCIA_NAO_IMPORTAR_CEGO.zip`, 53 arquivos):
`referencias_visuais/*` → **duplicados** dos painéis acima (versão RGB); `effects/*_4frames_16x16`
(5) → **efeito**, baixa resolução, não importados; `pit/weather_*.png` (9, 704×112) →
**overlay/prévia** de clima pintada, **incompatível** com a troca de paleta do projeto (o clima é
por tabela, sem arte duplicada); `pit/addons/overlay_*` (16) → **overlay**, idem; `addons/*_8f_*`
(rastros, gotas, mangueira, bico, cravos, cubo) → **efeito/animação** 16×16 e 64×16, abaixo do
padrão da referência, servem de lista do que falta; `crew_reference_9x16`, `tire_studded_12x6` →
**placeholders**; `PREVIA_PIT_CLIMAS.png` → **prévia**; `*.md`, `manifest.json` →
**documentação**. Nenhum PNG dos pacotes foi importado no jogo.

## Vídeos (pasta do usuário, fora do git)

`previas/experiment_visual_identity/`: `auditoria01_f40_corrida_atual_x_hd.mp4` (dia e noite,
freadas e nitro) e `auditoria02_pit_atual_x_hd.mp4` (dia, noite, gelo). Mesma prévia, mesma
câmera e mesma linha do tempo nos dois lados; velocidade normal e depois câmera lenta 1/2.
Refazer: `tools/preview_drive.gd` / `tools/preview_pit.gd` com `-- --art=hd` e `--art=classic`.

## Voltar ao ticket 10

O experimento não toca no fluxo da fatia. Para voltar: `git switch main` (ou a branch do
ticket 10) e seguir o "Prompt de retomada" do HANDOFF. A chave tem padrão `classic`; se a
identidade HD for aprovada, ela entra na `main` por merge **só com aprovação explícita**.
