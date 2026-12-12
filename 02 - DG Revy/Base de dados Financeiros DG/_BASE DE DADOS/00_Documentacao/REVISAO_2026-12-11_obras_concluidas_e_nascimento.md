# Revisão de 11/12/2026 — Rainha 601 e Visconde 452 concluídas; Nascimento Silva 378/101 entra

## O que mudou na origem

- `Obra Rainha - Ipanema - 621 - 601` e `Obra Visconde - Ipanema - 452 -509` foram para **Obras Concluídas**
  (a Visconde chegou a ficar só em `Desatualizadas`, cópia de 06/11; o Guilherme repôs a pasta vigente,
  arquivo de 24/11, 177 lançamentos, K4 R$ 94.518,70).
- `Obra Nascimento - Ipanema - 378 - 101` entrou em **Obras em Andamento**: 26 lançamentos (04/11 a 04/12),
  K4 R$ 14.379,57, sem contrato no quadro, sem FxF, sem tabela na planilha do Diogo. Área: ART 60 m²
  (arredondado) × cronograma R00 57,23 m² (projeto executivo) → **57,23 m²**, critério PROJETO.
- FxF ainda os R09 de 14/11 (Leme, Prudente 614, Rainha, Visconde). Planilha do Diogo de 03/11.

## O que mudou nos scripts

| Script | Mudança |
|---|---|
| 01 | status vem da **pasta-pai** (Concluídas/Andamento), não do mapa; `caminho_arquivo` na conciliação; NAS101 no mapa |
| 01b | status da obra lido da conciliação; título "Nascimento" mapeado |
| 02 | padrão `*Nascimento*` (sem FxF → aviso, segue) |
| 04 | área da NAS101 |
| 10 | abre **todas** as obras pela conciliação (concluída com contrato mantém a MDO); material por obra para todas |
| 09, 13, 14, 06 | totais: concluída **com** contrato usa MDO real, **sem** contrato usa imputada; em andamento **sem FxF fica fora** dos totais; rótulos "5 concluídas / 4 em andamento" viraram dinâmicos |
| 09 | aba "Obras (cronológico)": total passa a ser `resumo.total_obra` (com planilha do Diogo), consistente com o R$/m² da mesma linha |

## Resultado (R$/m²)

| Indicador | 14/11 | 11/12 | Por quê |
|---|---|---|---|
| Material, concluídas (ponderado) | 1.874,14 (5 obras) | **2.396,45** (7 obras) | Rainha e Visconde 452 trazem marcenaria, esquadrias e projeto (planilha do Diogo); as 5 de 2025 não |
| Mão de obra (ponderada, obras com contrato) | 1.614,99 | 1.614,99 | mesmos 13 contratos |
| Histórico (material + MDO) | 3.489,13 | 4.011,45 | segue o material |
| **GERAL** | 4.144,88 (9) | **4.124,22** (9: 7 concluídas + Leme + Prudente 614) | Rainha/Visconde entram com MDO real; Nascimento fora até ter FxF |
| Só em andamento, projetado FxF | 4.597,87 (4) | **4.808,36** (2: Leme 5.448, Prudente 614 4.305) | saíram Rainha (4.023) e Visconde (6.146) |
| Só em andamento, realizado | 4.137,30 | 3.691,56 | idem |

Atenção ao ler o material das concluídas: a amostra ficou **mista** (2025 só aba LANÇAMENTO; 2026 com
planilha do Diogo). A correlação área × material passou de −0,99 para +0,32 — deixou de descrever escala e
passou a descrever escopo. Os textos das planilhas avisam.

Por obra concluída em 2026: Rainha 601 material R$ 530.951,70 + MDO R$ 220.897,12 = **R$ 4.005,09/m²**;
Visconde 452 material R$ 174.115,05 + MDO R$ 123.250,01 = **R$ 5.947,30/m²**.
