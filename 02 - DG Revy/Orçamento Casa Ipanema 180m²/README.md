# Orçamento — Casa Ipanema 180 m² (DG)

**Entregável:** `Orçamento Casa Ipanema 180m² - R02.xlsx` (anteriores em `Desatualizados`) — previsão de custo, 3 abas: Orçamento (16 itens em ordem de execução, mão de obra por último e separada), Memória de cálculo (cada componente com quantidade, preço e fonte; editável) e Resumo das premissas (a premissa de cada item e de onde veio).

**Gerador:** `_trabalho\gerar_orcamento.ps1` — lê a Base DG (`Base de dados Financeiros DG\_BASE DE DADOS`) e regrava a planilha. Para mudar preço ou quantidade sem rodar o script, editar direto a aba Memória de cálculo.

## Revisões

| Rev. | Data | Total | O que é |
|---|---|---|---|
| R02 | 11/12/2026 | R$ 964.211 (R$ 5.357/m²) | Premissas do Guilherme: revestimento cinza (item 10) em verba de R$ 6.000 (a base dava R$ 3.022); iluminação entra na elétrica, item 7 = R$ 21.950 (elétrica + iluminação, arredondado), e sai o item de luminárias (R$ 19.503). 16 itens: marcenaria 15, mão de obra 16. |
| R01 | 11/12/2026 | R$ 977.711 (R$ 5.432/m²) | Premissas item a item do Guilherme: ordem de execução; entram ar-condicionado (NF Leveros 03/08/2026 + instalação real da Rainha), cantarias, louças e metais (mediana das compras recentes; tirados 32,7% de louças da hidráulica para não contar duas vezes), luminárias; reforço R$ 750/m² × 180 (histórico de obra do Guilherme em Ipanema); laje R$ 400/m² só material; demolição = 15 caçambas + insumos; hidráulica +20% (prumadas, caixa provisória, manobras); impermeabilização de áreas molhadas retirada; MDO pelo valor da base, R$ 1.614,99/m² (ponderado), base de 11/12/2026. |
| R00 | 11/12/2026 | R$ 855.502 (R$ 4.753/m²) | Primeira versão. Material pela Base DG de 14/11/2026 (5 concluídas + RAI601 + VIS509, ponderado por área, +12,3% de indiretos); MDO R$ 1.152,21/m² (média das 4 obras com contrato ajustada pela curva de área) + acréscimos de obra nova; itens sem histórico por referência de mercado +20%; telhado R$ 1.000/m² e marcenaria R$ 1.000/m² (valores DG). |

## Pontos para o Guilherme conferir

- Louças e metais pelo kit de mediana dá R$ 8,3 mil; pela fatia da base (32,7% da hidráulica) daria ~R$ 14,9 mil.
- Não incluídos: esquadrias e box (~R$ 45 mil pela base), portas, forro de gesso, impermeabilização de áreas molhadas, projetos, licença, acompanhamento técnico, BDI.
