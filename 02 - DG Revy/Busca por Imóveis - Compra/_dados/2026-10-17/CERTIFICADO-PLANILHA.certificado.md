VEREDITO: REPROVADO
Chequer: agente-chequer-planilha
Alvo: Apartamentos Pesquisados - Ipanema e Leblon.xlsx (SHA256 9317963ED17D…, 339.371 bytes) · base.csv (965 linhas, SHA256 28335AA1C9BF…)
Data: 2026-10-17 · Rodada: 1 (chequer) / rodada de dados 2026-10-17
Método: planilha aberta só para leitura via Excel COM (fechada sem salvar); dump em `chequer-planilha-r1\planilha-dump.csv` e `planilha-cores.csv`; todas as 903 linhas comparadas com a base (não só 8).

| # | Item | Resultado | Evidência |
|---|---|---|---|
| 1 | Nenhuma linha sumiu | PASS | base-anterior 964 chaves, todas em base.csv (965); 0 perdidas; 0 chaves duplicadas na base |
| 2 | Coleta entrou na base | PASS | coleta.csv: 252 chaves com dentro_area ≠ NAO; todas em base.csv com status ATIVO e ultima_verificacao = 2026-10-17; 0 falhas |
| 3 | Novos | PASS | 1 chave nova (VIVAREAL_2917941835) = 1 chave com primeira_captura = rodada = `novos` do resumo (1); 0 divergência |
| 4 | Removidos / fora dos critérios | PASS | verificacao.csv: 21 INATIVO/NAO_ENCONTRADO, todos REMOVIDO com removido_em = rodada; 21 removidos hoje na base, 0 sem evidência; 0 ERRO; 5 verificados ATIVO estão FORA DOS CRITÉRIOS (uv = rodada). fora-criterios.csv: 496 chaves já na base, 0 ATIVO, 0 removidas hoje; união (496 + 59 NAO da coleta + 5 verificadas ATIVO) = 560, menos 2 já REMOVIDO antes = 558 = `fora_criterios` do resumo = 558 FDC na base (todos com uv = rodada) |
| 5 | Preço alterado | PASS | 10 chaves da lista (todas conferidas, não só 3): preco_anterior = preço da base-anterior, preco_alterado_em = 2026-10-17, historico_precos termina em 2026-10-17:<preço atual>; 10 = 10 no resumo |
| 6 | Planilha × base | PASS | IMÓVEIS: 903 linhas de dados = 903 chaves da base com dentro_area ≠ NAO (62 NAO só na base); 0 chaves fora da base, 0 ausentes, 0 duplicadas; nas 903 linhas: STATUS, PREÇO, ÁREA, CONDOMÍNIO, IPTU, BAIRRO, ENDEREÇO, LINK, ÁREA DE INTERESSE, 1ª CAPTURA, ÚLTIMA VERIFICAÇÃO, REMOVIDO EM, PREÇO ANTERIOR e MUDANÇA DE PREÇO EM batem. Únicas diferenças, esperadas: 29 endereços vazios na base exibidos como "(endereço não informado)" e 1 STATUS "NOVO" (base ATIVO) |
| 7 | Fórmulas | PASS | VALOR/M² (L), CUSTO MENSAL (O), FILTRO (S) e LINK são fórmulas nas 903 linhas; L = J/K recalculado em todas (0 erro); O = soma cond+IPTU em todas (0 erro); com J1/L1/N1/P1/R1/T1/W1 vazios, FILTRO = ✓ em todas as linhas com preço, área e R$/m² numéricos (0 desvio); FAIXAS coerentes nas 903 linhas (convenção [inferior, superior): 25.000 R$/m² exato cai em "acima de 25 mil", igual à regra das demais faixas) |
| 8 | Ordem e marcação | PASS | ordem ATIVO/NOVO (252) → FORA DOS CRITÉRIOS (499) → REMOVIDO (152), 0 violação; REMOVIDO cinza (15132390) nas 152; NOVO verde (13561798) na linha 138; ÁREA DE INTERESSE amarela (10284031) em todas as linhas LIMITE/A CONFIRMAR; FDC rosa na coluna STATUS; preço caiu verde / subiu vermelho conforme legenda |
| 9 | Colunas manuais | PASS | manuais-backup-2026-10-17.csv só com cabeçalho (0 linhas); backups de 11, 14, 15 e 16/10 idênticos (39 bytes); base-anterior e base sem nenhum avaliacao_socios/observacoes; planilha sem valor nas colunas AVALIAÇÃO/OBSERVAÇÕES: nada a perder. Sem teste real de preservação nesta rodada |
| 10 | Cabeçalho e abas | PASS | D2 = 46312 = 17/10/2026; abas IMÓVEIS, RESUMO, HISTÓRICO RODADAS, CRITÉRIOS existem; HISTÓRICO tem 5 linhas (11, 14, 15, 16, 17/10); a de 17/10 = 186/8/58, total 252, novos 1, removidos 21, preço alterado 10, ativo 252 = resumo-rodada.json; RESUMO por bairro × status e por fonte recalculados da base (115/294/80, 3/58/11, 134/147/61; VIVAREAL 186/374/122, QA 8/5/1, CNM 58/120/29) e medianas/mín/máx por bairro recalculadas: batem; 10 menores R$/m² conferidos; duplicatas 592 = membros de grupos com ≥ 2 itens. Observação: RESUMO mostra "removidos 19 / preço alterado 8" (só linhas da planilha; 2 removidos e 2 preços alterados são NAO) e HISTÓRICO 21 / 10 (total da base) |
| 11 | Links | PASS | 0 linhas sem hyperlink em 903; 6 testados com curl.exe: CNM 28563888 = 200, CNM 47451313 = 200, QA 895693847 = 200, VivaReal 2757200717 = 403, VivaReal 2914863379 = 403, VivaReal novo 2917941835 = 403 (Cloudflare, aceitável) |
| 12 | Visual | FAIL | PNG imoveis-A-P: linha Nº 2 (planilha linha 6, VIVAREAL_2916525719) mostra CONDOMÍNIO R$ 1, IPTU R$ 1 e CUSTO MENSAL R$ 2; idem planilha linha 255 (VIVAREAL_2751624736). R$ 1 é o marcador de "não informado" do contrato, mas aparece como valor e gera custo mensal falso. Colunas e datas ok, número não vira texto; coluna POSSÍVEL DUPLICATA corta o texto (cosmético) |
| 13 | Certificado × arquivos | PASS | xlsx SHA256 9317963ED17D…, 339.371 bytes; base.csv 965 linhas, SHA256 28335AA1C9BF…; base-anterior 964 linhas, SHA256 031AF081C0E0…; verificacao.csv 26 linhas; contagens do resumo (novos 1, reativados 2, removidos 21, preço 10, FDC 558, ativo 252, LIMITE 14, A CONFIRMAR 9) batem com a base |

Falhas a corrigir:
1. Item 12: nas linhas 6 e 255 da aba IMÓVEIS, CONDOMÍNIO = 1 e IPTU = 1 (marcador de "não informado") aparecem como R$ 1 e geram CUSTO MENSAL = R$ 2. O gerador deve tratar condomínio/IPTU ≤ 1 como vazio ao escrever a planilha (a base pode manter o valor bruto), para que CUSTO MENSAL fique vazio.

Observações:
- Fora o item 12, a planilha é fiel à base em todas as 903 linhas.
- Divergência explicável entre abas: RESUMO (19 removidos, 8 preços alterados, só linhas da planilha) × HISTÓRICO (21, 10, base inteira). Convém uma nota no RESUMO.
- Colunas manuais vazias nesta e em todas as rodadas anteriores: a preservação ainda não foi testada com dado real.
