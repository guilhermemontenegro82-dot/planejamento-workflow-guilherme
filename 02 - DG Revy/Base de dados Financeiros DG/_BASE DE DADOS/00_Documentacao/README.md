# Base Histórica de Custos DG

Banco histórico de custos das obras de reforma da DG. Nasceu para que perguntas como
"qual nosso custo médio por m²?" ou "quanto custa um banheiro?" sejam respondidas a partir de uma
base já destrinchada, em vez de reabrir planilhas e projetos a cada pergunta.

**Comece por:** `RESUMO - Custos de Obras DG.xlsx` (raiz da pasta do projeto), aba *1. Resumo*.
A base completa está em `04_Saidas\BASE_DG.xlsx`, aba *1. Leia-me*. A planilha para a Maré Capital é
`DG - Base de Custos para Mare Capital.xlsx`, também na raiz.

Estado em **04/11/2026**. Histórico das revisões em `REVISAO_*.md` nesta pasta.

---

## Antes de usar qualquer número

A base tem **duas metades que não se somam**:

- **5 obras concluídas** — só material e serviços de terceiros. A mão de obra da equipe não está
  nas planilhas de origem dessas obras.
- **4 obras em andamento** (Gustavo Sampaio 403, Prudente 614, Rainha 601, Visconde 452) — têm os
  contratos de mão de obra (células laranja da aba `QUADRO FECHAMENTOS`) e, desde 04/11/2026, a
  **planilha do Diogo**: os gastos que o Diogo paga fora do controle do GM (pagamentos de mão de obra,
  marcenaria, esquadrias, projeto, ART, seguro, ferramentas e acompanhamento técnico).

Por isso o R$/m² de material das concluídas **não é comparável** com um R$/m² que inclua mão de
obra, e na tabela de custo por serviço a MDO fica em **coluna própria**, nunca somada ao material.

### Os três totais por m² (aba Resumo)

| Total | Como é feito | 04/11/2026 |
|---|---|---|
| **Histórico** | material ponderado das 5 concluídas (1.874,14) + MDO ponderada das 4 em andamento (1.614,99) | **R$ 3.489,13/m²** |
| **Geral, 9 obras** | entregues com material real + MDO *imputada* (MDO/m² ponderada das 4 × área) + em andamento pelo custo **projetado** do FxF; ÷ área das 9 (642,5 m²) | **R$ 4.194,26/m²** |
| **Só as 4 em andamento** | custo projetado do FxF R08 (material extrapolado pelo avanço físico + contratos fechados cheios) ÷ 380 m² | **R$ 4.681,35/m²** |

Linha de apoio: as 4 em andamento pelo realizado + contratos fechados dão R$ 4.119,81/m² — subestima,
porque as obras estão entre 60% e 90% de execução. A base **não recalcula a projeção**: lê a do FxF
(`02_Base\fxf_indicadores.csv`), que é quem acompanha o cronograma.

---

## O que tem dentro

9 obras — 5 concluídas, 4 em andamento. 1.742 lançamentos únicos (1.680 da aba LANÇAMENTO + 96 da
planilha do Diogo − 34 pagamentos de contrato, que ficam à parte), R$ 1.523.399,02 em
`fato_lancamentos`; mais R$ 380.421,62 de pagamentos de contrato e R$ 613.697,10 de MDO contratada.

| Obra | Status | Lanç. | Total (material) | Área | R$/m² material | R$/m² c/ MDO | Projetado R$/m² |
|---|---|---|---|---|---|---|---|
| ATA603 Ataulfo de Paiva 630/603 | Concluída | 189 | 99.175,06 | 54 m² | 1.836,58 | — | — |
| PRU103 Prudente de Morais 1757/103 | Concluída | 159 | 94.090,55 | 55 m² | 1.710,74 | — | — |
| PRU104 Prudente de Morais 1757/104 | Concluída | 197 | 93.142,37 | 55 m² | 1.693,50 | — | — |
| VIS803 Visconde de Pirajá 584/803 | Concluída | 176 | 107.159,71 | 43,5 m² | 2.463,44 | — | — |
| VIS401 Visconde de Pirajá 584/401 | Concluída | 190 | 98.394,08 | 55 m² | 1.788,98 | — | — |
| GUS403 Gustavo Sampaio 528/403 | 65% | 210 | 211.356,39 | 63 m² | 3.354,86 | 4.495,18 | 5.667,22 |
| PRU614 Prudente de Morais 614/103 | 60% | 107+17 | 122.572,61 | 80 m² | 1.532,16 | 3.044,66 | 4.086,52 |
| RAI601 Rainha da Bélgica 621/601 | 90% | 301+53 | 528.631,08 | 187 m² | 2.826,90 | 3.992,68 | 4.159,23 |
| VIS509 Visconde de Pirajá 452/509 | 84% | 151+26 | 168.877,17 | 50 m² | 3.377,54 | 5.842,54 | 6.343,64 |

"Lanç." das obras em andamento: aba LANÇAMENTO + planilha do Diogo. Obra em andamento tem desembolso
incompleto: não entra nas médias de material por disciplina (exceto onde as concluídas não têm dado
nenhum — marcenaria, última demão — marcado `base_amostra`). O campo `status_obra` separa tudo.

Material ponderado das 5 concluídas (262,5 m²): **R$ 1.874,14/m²**; média 1.898,65; mediana 1.788,98.

---

## Estrutura de pastas

```
_BASE DE DADOS\
├── 00_Documentacao\   este README, dicionário de dados, revisões, logs
├── 01_Extracao_Bruta\ extração fiel das planilhas (GM e Diogo), sem interpretação
├── 02_Base\           as tabelas da base
├── 03_Pendencias\     o que precisa da conferência do Guilherme
├── 04_Saidas\         BASE_DG.xlsx e os CSVs de resultado
├── 99_Scripts\        os .ps1, reexecutáveis; _servicos.ps1 = lista única das 18 etapas
└── _trabalho\         logs de execução e scripts temporários
```

### Fontes lidas (nunca alteradas)

- `Obras Concluídas\*\Controle Financeiro\*.xlsx` e `Obras em Andamento\*\Controle Financeiro\*.xlsx`
  (abas LANÇAMENTO, K4 = total; QUADRO FECHAMENTOS). Só o arquivo da raiz; subpastas "Desatualizada" ficam fora.
- `Custos a considerar\Custos Não Contabilizados pelo GM.xlsx` — planilha do Diogo (uma tabela por obra).
- `Cronograma\Físico x Financeiro\FxF - *.xlsx` — a classificação conferida e os indicadores (avanço, projetado).
  Raiz primeiro; `Desatualizados` só em último caso, com aviso.

### Como atualizar

Primeiro o FxF (a base consome o FxF, nunca o contrário), depois, de `99_Scripts`, nesta ordem:

```powershell
.\01_extrair_lancamentos.ps1        # aba LANCAMENTO, concilia com K4
.\01b_extrair_custos_diogo.ps1      # planilha do Diogo
.\02_importar_classificacao_fxf.ps1 # classificacao do FxF + indicadores (projetado)
.\03_classificar_lancamentos.ps1    # classifica GM + Diogo; separa pagamentos de contrato
.\04_montar_dim_obras.ps1           # areas e sanidade de R$/m2
.\10_importar_mao_de_obra.ps1       # contratos (laranja) + pago do Diogo + "vale o pago"
.\05_ratear_e_consolidar.ps1        # rateio, resumo por obra, benchmark
.\11_benchmark_mao_de_obra.ps1      # MDO por m2 + grau de confianca
.\08_analisar_banheiros.ps1         # areas molhadas
.\06_gerar_planilha.ps1             # BASE_DG.xlsx
.\09_gerar_resumo_raiz.ps1          # RESUMO na raiz
.\12_extrair_precos_unitarios.ps1   # precos por item
.\13_gerar_base_cliente.ps1         # CSVs do cliente
.\14_montar_planilha_cliente.ps1    # planilha da Mare Capital
```

Idempotentes: rodar de novo regenera tudo a partir das origens, abertas só em leitura. Não rodar em
paralelo com o gerador do FxF — os dois disputam o Excel por COM.

---

## Rastreabilidade

Todo lançamento carrega `origem_arquivo`, `origem_aba`, `origem_linha` e `fonte_pagamento` (GM ou
DIOGO): de qualquer número se chega à célula exata que o originou. `nf_arquivo` aponta a foto da nota
fiscal (as notas são nomeadas pelo número do item do lançamento).

---

## Grau de confiança

**Financeiro: exato.** A soma da aba LANÇAMENTO bate com a célula K4 nas 9 obras, diferença zero. Para
as obras com planilha do Diogo, `alocado + pagamentos de contrato = lançado GM + Diogo` e o custo até a
data bate centavo a centavo com a aba 1 do FxF R08. O rateio fecha com o lançado (arredondamento de centavos).

**Classificação.** Onde o FxF já classificou, ele prevalece (927 alocações, 4 obras, inclusive os 96 itens
do Diogo). O restante vem de regras de palavra-chave (`99_Scripts\dicionario_classificacao.csv`),
aferidas contra o gabarito do FxF: 588 de 776 (75,8%). Divergências em
`03_Pendencias\revisar_divergencia_regra.csv`. **Não classificado: 0,8% do valor** (147 lançamentos),
em `03_Pendencias\revisar_nao_identificado.csv` — concentrado em PRU104 (5,3%) e VIS401 (5,1%), obras
concluídas que não melhoram sozinhas.

**Áreas: as 9 preenchidas**, das ARTs do CREA, cronogramas, quadros de carga e plantas. Critério
(20/09/2026): vale a área de projeto; não havendo, a média das fontes. `criterio_area` registra cada caso.

| Obra | Fontes | Adotado | Critério |
|---|---|---|---|
| PRU103 | planta geminada do 104 (ART trazia 100 m² — descartado em 07/10/2026) | 55 m² | GEMINADA_104 |
| PRU104 | ART: campo 50 m², observações 60 m² | 55 m² | média das fontes |
| VIS803 | ART 42 m²; quadro de cargas 45 m² | 43,5 m² | média das fontes |

---

## As 18 etapas (desde 04/11/2026)

A base segue a numeração do cronograma (FxF R07/R08): `5. Ar Condicionado` é etapa própria (aparelho,
infra frigorígena, gás e instalador) e tudo abaixo subiu um número — Hidráulica é 6, Impermeabilização 8,
Revestimentos 10, Esquadrias (vidros) 12, Pintura 13, Portas 14, Iluminação 15, Marcenaria 16, Última
demão 17, Limpeza 18. A lista única está em `99_Scripts\_servicos.ps1`; nenhum script escreve nome de
etapa à mão.

---

## Mão de obra

Fonte: as células **laranja** da aba `QUADRO FECHAMENTOS` das obras em andamento — 13 contratos. São
valores **fechados**; onde a planilha do Diogo mostra pago acima do quadro, **vale o pago** (desvio anotado).

| Obra | Bruno (civil) | Ivan (pintura) | Tiago (revest./portas) | Outros | Total | Área | MDO R$/m² |
|---|---|---|---|---|---|---|---|
| Gustavo Sampaio 403 | 123.800 | 15.000 | 9.750 | — | 148.550 | 63 m² | 2.357,94 |
| Prudente 614 | 93.000 | 15.000 | 13.000 | — | 121.000 | 80 m² | 1.512,50 |
| Rainha 601 | 173.000 | 20.000 | 24.000 | Ronaldo AC 3.897,11 | 220.897,11 | 187 m² | 1.181,27 |
| Visconde 452 | 96.000 | 15.000 | **12.250** (quadro: 6.000) | — | 123.250 | 50 m² | 2.465,00 |

Ponderado por área (380 m²): **R$ 1.614,99/m²**. Pago: R$ 76.710 pela aba LANÇAMENTO (equipe do Bruno,
Leme) + R$ 2.897,11 (Ronaldo) + R$ 380.421,62 pelo Diogo.

Cada contrato é distribuído entre os serviços do seu escopo proporcionalmente ao material da obra
(critério de 29/09/2026); `benchmark_mao_de_obra.csv` diz quanto confiar em cada serviço (CV entre obras;
serviço com uma obra só sai PROVISORIO). ADM diluída nas disciplinas; marcenaria e esquadrias de vidro
ficam fora dos contratos (MDO embutida no fornecedor).

### Dupla contagem, os dois casos

- **Gustavo Sampaio**: os pagamentos semanais à equipe do Bruno já lançados (R$ 76.710) são parcelas do
  contrato civil. `total_com_mdo = lançado − MDO já paga no lançado + MDO contratada`.
- **Planilha do Diogo**: os pagamentos a Bruno/Ivan/Tiago **não estão** na aba LANÇAMENTO, então não há
  o que descontar — entram só como pago do contrato (`valor_pago_diogo`).

---

## Armadilhas conhecidas desta base

**`QUADRO FECHAMENTOS` não é fonte de custo** (espelha parcelas já lançadas; só as células laranja são
contratos). **A coluna MAT/MDO da origem não é confiável.** **Ferramenta não é material.** **Os FxF ganham
sufixo de revisão** — o script 02 busca por padrão e usa a mais recente. **A planilha do Diogo tem nome em
Unicode decomposto** — resolver por listagem, nunca por literal. As armadilhas de PowerShell/COM estão
na memória do assistente e nos cabeçalhos dos scripts.
