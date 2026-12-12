# Base Histórica de Custos DG

Banco histórico de custos das obras de reforma da DG. Nasceu para que perguntas como
"qual nosso custo médio por m²?" ou "quanto custa um banheiro?" sejam respondidas a partir de uma
base já destrinchada, em vez de reabrir planilhas e projetos a cada pergunta.

**Comece por:** `RESUMO - Custos de Obras DG.xlsx` (raiz da pasta do projeto), aba *1. Resumo*.
A base completa está em `04_Saidas\BASE_DG.xlsx`, aba *1. Leia-me*. A planilha para a Maré Capital é
`DG - Base de Custos para Mare Capital.xlsx`, também na raiz.

Estado em **11/12/2026**. Histórico das revisões em `REVISAO_*.md` nesta pasta.

---

## Antes de usar qualquer número

As obras não são todas iguais quanto ao que registram:

- **5 concluídas em 2025** (Ataulfo 603, Prudente 1757/103 e 104, Visconde 584/401 e 803) — só material e
  serviços de terceiros da aba LANÇAMENTO. A mão de obra da equipe não está nas planilhas de origem.
- **2 concluídas em 2026** (Rainha 601, Visconde 452) e **as em andamento** (Gustavo Sampaio 403, Prudente 614,
  Nascimento Silva 101) — material do controle GM **+ planilha do Diogo** (o que o Diogo paga fora do
  controle: mão de obra, marcenaria, esquadrias, projeto, ART, seguro, acompanhamento) **+ contratos de mão
  de obra** (células laranja do QUADRO FECHAMENTOS). A Nascimento ainda não tem contrato, FxF nem tabela
  na planilha do Diogo.

Por isso um R$/m² de material de 2025 **não é comparável** com um de 2026 sem olhar a coluna de MDO e a
coluna `custo_planilha_diogo`; na tabela de custo por serviço a MDO fica em **coluna própria**.

### Os três totais por m² (aba Resumo)

| Total | Como é feito | 11/12/2026 |
|---|---|---|
| **Histórico** | material ponderado das 7 concluídas (2.396,45) + MDO ponderada das 4 obras com contrato (1.614,99) | **R$ 4.011,45/m²** |
| **Geral** | concluídas com material real — as sem contrato recebem MDO *imputada* (1.614,99 × área), as com contrato entram com a MDO real — + em andamento com FxF pelo custo **projetado**; ÷ área dessas obras | **R$ 4.124,22/m²** (9 obras) |
| **Só em andamento** | custo projetado do FxF (material extrapolado pelo avanço físico + contratos cheios) ÷ área | **R$ 4.808,36/m²** (Leme 5.448; Prudente 614 4.305) |

Obra em andamento **sem FxF** (Nascimento Silva) fica fora dos dois últimos até ter o primeiro projetado.
Linha de apoio: realizado + contratos fechados das mesmas em andamento, R$ 3.691,56/m² (subestima).
A base **não recalcula a projeção**: lê a do FxF (`02_Base\fxf_indicadores.csv`).

---

## O que tem dentro

10 obras — 7 concluídas, 3 em andamento. 1.826 lançamentos únicos (aba LANÇAMENTO + planilha do Diogo,
menos os 34 pagamentos de contrato, que ficam à parte), R$ 1.554.896,20 em `fato_lancamentos`; mais
R$ 380.421,62 de pagamentos de contrato e R$ 613.697,12 de MDO contratada (13 contratos).

| Obra | Status | Lanç. | Material (c/ Diogo) | Área | R$/m² material | R$/m² c/ MDO | Projetado R$/m² |
|---|---|---|---|---|---|---|---|
| ATA603 Ataulfo de Paiva 630/603 | Concluída 2025 | 189 | 99.175,06 | 54 m² | 1.836,58 | — | — |
| PRU103 Prudente de Morais 1757/103 | Concluída 2025 | 159 | 94.090,55 | 55 m² | 1.710,74 | — | — |
| PRU104 Prudente de Morais 1757/104 | Concluída 2025 | 197 | 93.142,37 | 55 m² | 1.693,50 | — | — |
| VIS803 Visconde de Pirajá 584/803 | Concluída 2025 | 176 | 107.159,71 | 43,5 m² | 2.463,44 | — | — |
| VIS401 Visconde de Pirajá 584/401 | Concluída 2025 | 190 | 98.394,08 | 55 m² | 1.788,98 | — | — |
| RAI601 Rainha da Bélgica 621/601 | Concluída 11/2026 | 323+53 | 530.951,70 | 187 m² | 2.839,31 | 4.005,09 | — |
| VIS509 Visconde de Pirajá 452/509 | Concluída 11/2026 | 177+26 | 174.115,05 | 50 m² | 3.482,30 | 5.947,30 | — |
| GUS403 Gustavo Sampaio 528/403 | 69% | 216 | 219.927,22 | 63 m² | 3.490,91 | 4.497,34 | 5.448,18 |
| PRU614 Prudente de Morais 614/103 | 55% | 111+17 | 123.560,89 | 80 m² | 1.544,51 | 3.057,01 | 4.304,50 |
| NAS101 Nascimento Silva 378/101 | início 17/11/2026 | 26 | 14.379,57 | 57,23 m² | 251,26 | — | sem FxF |

"Lanç." = aba LANÇAMENTO + itens da planilha do Diogo. Obra em andamento não entra nas médias de material
por disciplina (exceto onde as concluídas não têm dado nenhum, marcado `base_amostra`).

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
  (abas LANÇAMENTO, K4 = total; QUADRO FECHAMENTOS). **O status da obra é a pasta-pai**: mover a pasta de
  "Obras em Andamento" para "Obras Concluídas" basta. Só o arquivo da raiz de `Controle Financeiro`;
  `Desatualizadas` fica fora.
- `Custos a considerar\Custos Não Contabilizados pelo GM.xlsx` — planilha do Diogo (uma tabela por obra).
- `Cronograma\Físico x Financeiro\FxF - *.xlsx` — a classificação conferida e os indicadores (avanço,
  projetado). Raiz primeiro; `Desatualizados` só em último caso, com aviso.

### Obra nova

1. Linha no `$MAPA_OBRAS` do script 01 (nome da pasta → id).
2. Entrada de área no script 04 (ART em `Documentos Condomínio\ART`, cronograma em `Cronograma\Cronograma Físico`).
3. Padrão do nome do FxF no script 02 e título da tabela do Diogo no script 01b (quando existirem).

### Como atualizar

Primeiro o FxF (a base consome o FxF, nunca o contrário), depois, de `99_Scripts`, nesta ordem:

```powershell
.\01_extrair_lancamentos.ps1        # aba LANCAMENTO, concilia com K4; status pela pasta
.\01b_extrair_custos_diogo.ps1      # planilha do Diogo
.\02_importar_classificacao_fxf.ps1 # classificacao do FxF + indicadores (projetado)
.\03_classificar_lancamentos.ps1    # classifica GM + Diogo; separa pagamentos de contrato
.\04_montar_dim_obras.ps1           # areas e sanidade de R$/m2
.\10_importar_mao_de_obra.ps1       # contratos (laranja) de TODAS as obras + pago do Diogo + "vale o pago"
.\05_ratear_e_consolidar.ps1        # rateio, resumo por obra, benchmark
.\11_benchmark_mao_de_obra.ps1      # MDO por m2 + grau de confianca
.\08_analisar_banheiros.ps1         # areas molhadas (as 5 obras medidas)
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

**Financeiro: exato.** A soma da aba LANÇAMENTO bate com a célula K4 nas 10 obras, diferença zero. Para
as obras com planilha do Diogo, `alocado + pagamentos de contrato = lançado GM + Diogo`, e o custo até a
data bate com a aba 1 do FxF (diferença de R$ 1.000 na Rainha = contrato Ronaldo AC, que no FxF é custo
direto). O rateio fecha com o lançado (arredondamento de centavos).

**Classificação.** Onde o FxF já classificou, ele prevalece (inclusive os itens do Diogo). O restante vem
de regras de palavra-chave (`99_Scripts\dicionario_classificacao.csv`), aferidas contra o gabarito do FxF
(605 de 816, 74,1%). **Não classificado: 0,8% do valor** (155 lançamentos), em
`03_Pendencias\revisar_nao_identificado.csv` — concentrado em PRU104 (5,3%) e VIS401 (5,1%).

**Áreas: as 10 preenchidas**, das ARTs do CREA, cronogramas, quadros de carga e plantas. Critério
(20/09/2026): vale a área de projeto; não havendo, a média das fontes. `criterio_area` registra cada caso.

| Obra | Fontes | Adotado | Critério |
|---|---|---|---|
| PRU103 | planta geminada do 104 (ART trazia 100 m² — descartado em 07/10/2026) | 55 m² | GEMINADA_104 |
| PRU104 | ART: campo 50 m², observações 60 m² | 55 m² | média das fontes |
| VIS803 | ART 42 m²; quadro de cargas 45 m² | 43,5 m² | média das fontes |
| NAS101 | ART 60 m² (redondo); cronograma R00 57,23 m² (projeto executivo) | 57,23 m² | PROJETO |

---

## As 18 etapas (desde 04/11/2026)

A base segue a numeração do cronograma (FxF R07+): `5. Ar Condicionado` é etapa própria e tudo abaixo subiu
um número — Hidráulica 6, Impermeabilização 8, Revestimentos 10, Esquadrias (vidros) 12, Pintura 13,
Portas 14, Iluminação 15, Marcenaria 16, Última demão 17, Limpeza 18. Lista única em
`99_Scripts\_servicos.ps1`; nenhum script escreve nome de etapa à mão.

---

## Mão de obra

Fonte: as células **laranja** da aba `QUADRO FECHAMENTOS` de cada obra, concluída ou não — 13 contratos em
4 obras. Valores **fechados**; onde a planilha do Diogo mostra pago acima do quadro, **vale o pago**.

| Obra | Bruno (civil) | Ivan (pintura) | Tiago (revest./portas) | Outros | Total | Área | MDO R$/m² |
|---|---|---|---|---|---|---|---|
| Gustavo Sampaio 403 (andamento) | 123.800 | 15.000 | 9.750 | — | 148.550 | 63 m² | 2.357,94 |
| Prudente 614 (andamento) | 93.000 | 15.000 | 13.000 | — | 121.000 | 80 m² | 1.512,50 |
| Rainha 601 (concluída) | 173.000 | 20.000 | 24.000 | Ronaldo AC 3.897,11 | 220.897,11 | 187 m² | 1.181,27 |
| Visconde 452 (concluída) | 96.000 | 15.000 | **12.250** (quadro: 6.000) | — | 123.250 | 50 m² | 2.465,00 |

Ponderado por área (380 m²): **R$ 1.614,99/m²**. Cada contrato é distribuído entre os serviços do seu escopo
proporcionalmente ao material da obra (critério de 29/09/2026); `benchmark_mao_de_obra.csv` diz quanto
confiar em cada serviço. ADM diluída; marcenaria e esquadrias de vidro fora dos contratos (entram como
fornecimento da disciplina).

### Dupla contagem, os dois casos

- **Gustavo Sampaio**: pagamentos semanais à equipe do Bruno já lançados (R$ 85.145) são parcelas do contrato.
  `total_com_mdo = lançado − MDO já paga no lançado + MDO contratada`.
- **Planilha do Diogo**: os pagamentos a Bruno/Ivan/Tiago **não estão** na aba LANÇAMENTO — entram só como
  pago do contrato (`valor_pago_diogo`).

---

## Armadilhas conhecidas desta base

**`QUADRO FECHAMENTOS` não é fonte de custo** (só as células laranja são contratos). **A coluna MAT/MDO da
origem não é confiável.** **Ferramenta não é material.** **Os FxF ganham sufixo de revisão** — o script 02
busca por padrão e usa a mais recente. **A planilha do Diogo tem nome em Unicode decomposto** — resolver por
listagem. **Pasta de obra pode sumir das vigentes numa reorganização** (Visconde 452, 12/2026): o script 01
avisa "Pasta nao encontrada" — não seguir sem resolver. As armadilhas de PowerShell/COM estão na memória do
assistente e nos cabeçalhos dos scripts.
