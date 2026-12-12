# Orçamento — Casa Ipanema 180 m² (DG)

**Entregável:** `Orçamento Casa Ipanema 180m² - R00.xlsx` — previsão de custo, 3 abas: Orçamento (itens, mão de obra separada), Memória de cálculo (cada componente com quantidade, preço e fonte; editável) e Premissas (o que entrou, o que foi majorado, o que ficou fora).

**Gerador:** `_trabalho\gerar_orcamento.ps1` — lê a Base DG (`Base de dados Financeiros DG\_BASE DE DADOS`) e regrava a planilha. Para mudar preço ou quantidade sem rodar o script, editar direto a aba Memória de cálculo.

## Revisões

| Rev. | Data | Total | O que é |
|---|---|---|---|
| R00 | 11/12/2026 | R$ 855.502 (R$ 4.753/m²) | Primeira versão. Material pela Base DG de 14/11/2026 (5 concluídas + RAI601 + VIS509, ponderado por área, +12,3% de indiretos); MDO R$ 1.152,21/m² (média das 4 obras com contrato ajustada pela curva de área) + acréscimos de obra nova; itens sem histórico por referência de mercado +20%; telhado R$ 1.000/m² e marcenaria R$ 1.000/m² (valores DG). |

## Premissas adotadas sem perguntar (corrigir se discordar)

- 180 m² = 90 m² do 2º (reforma) + 90 m² do 3º (novo); paredes do 3º por perímetro estimado de 38 m e pé-direito de 2,80 m.
- A laje entre o 2º e o 3º é a existente, nivelada com contrapiso; a laje nova é só a de cobertura.
- Reforço estrutural: 16 peças (8 pilares × 2 pavimentos existentes), sem fundação.
- Itens que não estavam na lista e ficaram fora: esquadrias, portas, ar-condicionado, forro de gesso, granitos, iluminação, projetos, licenças, acompanhamento técnico, BDI.
