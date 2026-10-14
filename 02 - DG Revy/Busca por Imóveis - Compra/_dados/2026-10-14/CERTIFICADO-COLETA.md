CERTIFICADO DE COLETA — rodada 2026-10-14
Emitido por: rodar-rodada.ps1 em 14/10/2026 16:25

Fontes (exit do coletor | linhas no bruto | resumo do log):
- VIVAREAL: exit 0 | 5358 linhas | 2026-10-14 16:21:33   tipo_anunciante: Imobiliária=5346, Particular=12 / 2026-10-14 16:21:33   chamadas HTTP: 737 | respostas reaproveitadas do disco: 0 | baixado: 46,2 MB | tempo total: 863,4 s / 2026-10-14 16:21:33   CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-14\bruto-vivareal.csv / 2026-10-14 16:21:33 Cobertura completa. exit 0
- QUINTOANDAR: exit 0 | 100 linhas | 2026-10-14 16:11:12  com número: 91; com CEP: 100; com coordenada exata: 100 / 2026-10-14 16:11:12  tempo total: 241,6 s / 2026-10-14 16:11:12  CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-14\bruto-quintoandar.csv / 2026-10-14 16:11:12  RESULTADO: COMPLETO (exit 0)
- CHAVESNAMAO: exit 0 | 553 linhas | 16:17:15   Falhas de rede após 3 tentativas: 0 | escopos com cobertura truncada: 0 / 16:17:15   Tempo total: 605 s (busca 57 s, detalhes 532 s) / 16:17:15   CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-14\bruto-chavesnamao.csv / 16:17:15 RESULTADO: COMPLETO (exit 0)
Fontes indisponíveis: nenhuma

Consolidação: aceitos 6011 (CHAVESNAMAO brutos 553 / fora dos critérios 0 / aceitos 553; QUINTOANDAR brutos 100 / fora dos critérios 0 / aceitos 100; VIVAREAL brutos 5358 / fora dos critérios 0 / aceitos 5358)
Área: SIM 785 | LIMITE 42 | A CONFIRMAR 39 | NAO 5145 | vão para a planilha: 866 | grupos de duplicata: 74
Arquivos: coleta.csv (6011 linhas, SHA256 FA6C9940D414), bruto-*.csv, coletar-*.log, consolidar.log, consolidar-resumo.json, json\<fonte>\
Premissas em vigor: ver CLAUDE.md (seção 'Premissas e decisões') e Skills\CONTRATO-DADOS.md (regras de área v2; IPTU pelo valor; VivaReal sem dedup da API; duplicatas D/P).
