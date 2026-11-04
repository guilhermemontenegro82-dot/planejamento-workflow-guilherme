# Revisão de 04/11/2026 — planilha do Diogo, 18 etapas e os três totais por m²

Resumo, passo a passo, de como a base foi revisada depois dos FxF R08 (03–04/11/2026).

## O que mudou na origem

1. **FxF R08** das 4 obras em andamento acoplou a **planilha do Diogo** (`Custos a considerar\Custos Não
   Contabilizados pelo GM.xlsx`): 96 itens, R$ 791.155,48 — Rainha 53 itens (R$ 492.193,58), Visconde 26
   (R$ 161.846,35), Prudente 17 (R$ 137.115,55). O Leme não está nela.
2. O FxF passou a **18 etapas**: "5. Ar Condicionado" virou etapa própria e as seguintes subiram um número.
3. No controle financeiro do GM, as linhas de **acompanhamento técnico** das 3 obras ficaram zeradas
   (o valor passou a vir só pela planilha do Diogo). A K4 dessas obras diminuiu.

## Decisões do Guilherme (04/11/2026)

| Pergunta | Decisão |
|---|---|
| R$/m² só das 4 em andamento | **Custo projetado do FxF** (material extrapolado pelo avanço físico + contratos fechados cheios), não o realizado |
| Linha GERAL (5 entregues + 4 em andamento) | Entregues com **MDO imputada** (a MDO/m² ponderada das 4 em andamento × área) + em andamento pelo projetado |
| Ar Condicionado | **Seguir o FxF**: etapa própria, 18 etapas, nas 9 obras |
| Médias de material por disciplina | Só as entregues; **obra em andamento onde não há dado** nas entregues (marcenaria, última demão), marcado |

Premissas tomadas por mim e registradas: marcenaria do Junior e janelas/box do Julio entram na base como
**custo direto da disciplina** (fornecimento), não como contrato — é assim que as esquadrias do Julio já
estão nas obras concluídas; pagamentos a Bruno/Ivan/Tiago são **pago de contrato**, nunca custo a mais;
pago acima do quadro → **vale o pago** (regra do FxF), desvio anotado.

## Como cada item da planilha do Diogo foi apropriado

```
item do Diogo ──► classificação do FxF R08 (aba 5, bloco lilás "DG n") ──►
   │
   ├─ etapa (AC, elétrica, iluminação, última demão...)  → lançamento DIRETO da disciplina
   ├─ INDIRETO (projeto, ART, seguro, ferramenta, acomp.) → lançamento INDIRETO, entra no rateio
   ├─ CONTRATO PAGO — Bruno / Ivan / Tiago                → fato_pagamentos_contrato.csv (pago do contrato)
   └─ CONTRATO PAGO — Junior / Julio                      → lançamento DIRETO de 16. Marcenaria / 12. Esquadrias
```

Conferência: para cada obra, `alocado + pagamentos de contrato = lançado (GM + Diogo)`, diferença zero;
e o custo até a data bate centavo a centavo com a aba 1 do FxF R08 (Rainha 725.552,70; Prudente
223.822,61; Visconde 251.127,17).

## Passo a passo da execução

1. `01_extrair_lancamentos` — aba LANÇAMENTO das 9 obras: 1.680 lançamentos, K4 bate nas 9.
2. **`01b_extrair_custos_diogo`** (novo) — lê a planilha do Diogo, uma tabela por obra → `lancamentos_diogo.csv`.
3. `02_importar_classificacao_fxf` — importa a classificação dos FxF R08 (inclusive o bloco do Diogo),
   normaliza os nomes para as 18 etapas (`_servicos.ps1`) e lê os indicadores da aba Resumo
   (avanço físico, custo projetado) → `fxf_indicadores.csv`.
4. `03_classificar_lancamentos` — classifica GM + Diogo; separa os pagamentos de contrato; confere.
5. `04_montar_dim_obras` — áreas (sem mudança).
6. `10_importar_mao_de_obra` — contratos do quadro (13) + pago do Diogo + regra "vale o pago"
   (Tiago/Visconde: quadro 6.000 → 12.250). MDO contratada: R$ 613.697,10.
7. `05_ratear_e_consolidar` — rateio, resumo por obra com projetado do FxF, benchmark (concluídas; em
   andamento onde falta dado).
8. `11`, `08`, `06`, `09`, `12`, `13`, `14` — benchmarks, banheiros, BASE_DG.xlsx, RESUMO, preços, cliente.

## Resultado (R$/m²)

| Indicador | Antes (01/11) | Depois (04/11) |
|---|---|---|
| Material, 5 concluídas (ponderado) | 1.874,14 | 1.874,14 |
| Mão de obra, 4 em andamento (ponderada) | 1.598,54 | **1.614,99** |
| Histórico (material + MDO) | 3.472,68 | **3.489,13** |
| **GERAL, 9 obras** (entregues com MDO imputada + em andamento projetado) | — | **4.194,26** |
| **Só as 4 em andamento** (projetado FxF) | — | **4.681,35** |
| Só as 4 em andamento, realizado + contratos fechados | — | 4.119,81 |

Obras do GERAL: Ataulfo 630/603, Prudente 1757/103, Prudente 1757/104, Visconde 584/401, Visconde 584/803
(entregues) + Gustavo Sampaio 528/403 (65%), Prudente 614/103 (60%), Rainha 621/601 (90%), Visconde
452/509 (84%) (em andamento, projetado).

Por obra em andamento, projetado: Leme R$ 5.667,22/m² · Prudente 614 R$ 4.086,52 · Rainha R$ 4.159,23 ·
Visconde 452 R$ 6.343,64.

## Armadilhas que custaram tempo (já registradas no dicionário de armadilhas)

- `$t` / `$T`, `$acento` / `$ACENTO`: PowerShell não distingue caixa — 5ª e 6ª vez nesta base.
- `ToNum` sobre Double em memória (benchmark): "41.51" vira 4151. Usar `Num` (testa o tipo).
- Vírgula sobrando no último elemento de um array literal: "Expressão ausente após ','".
- `CopyPicture` → `Chart.Paste` sem pausa: imagem em branco. `Start-Sleep 300 ms` entre os passos.
