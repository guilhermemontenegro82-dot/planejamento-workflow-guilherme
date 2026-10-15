CERTIFICADO DE COLETA — rodada 2026-10-15
Emitido por: rodar-rodada.ps1 em 15/10/2026 16:36

Fontes (exit do coletor | linhas no bruto | resumo do log):
- VIVAREAL: exit 0 | 5232 linhas | 2026-10-15 16:34:57   tipo_anunciante: Imobiliária=5220, Particular=12 / 2026-10-15 16:34:57   chamadas HTTP: 718 | respostas reaproveitadas do disco: 0 | baixado: 45,0 MB | tempo total: 845,4 s / 2026-10-15 16:34:57   CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-15\bruto-vivareal.csv / 2026-10-15 16:34:57 Cobertura completa. exit 0
- QUINTOANDAR: exit 0 | 100 linhas | 2026-10-15 16:26:07  com número: 93; com CEP: 100; com coordenada exata: 100 / 2026-10-15 16:26:07  tempo total: 316,0 s / 2026-10-15 16:26:07  CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-15\bruto-quintoandar.csv / 2026-10-15 16:26:07  RESULTADO: COMPLETO (exit 0)
- CHAVESNAMAO: exit 0 | 548 linhas | 16:29:42   Falhas de rede após 3 tentativas: 0 | escopos com cobertura truncada: 0 / 16:29:42   Tempo total: 531 s (busca 52 s, detalhes 465 s) / 16:29:42   CSV: D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados\2026-10-15\bruto-chavesnamao.csv / 16:29:42 RESULTADO: COMPLETO (exit 0)
Fontes indisponíveis: nenhuma

Consolidação: aceitos 2026 (CHAVESNAMAO brutos 548 / fora dos critérios 328 / aceitos 220; QUINTOANDAR brutos 100 / fora dos critérios 61 / aceitos 39; VIVAREAL brutos 5232 / fora dos critérios 3465 / aceitos 1767)
Área: SIM 246 | LIMITE 13 | A CONFIRMAR 9 | NAO 1758 | vão para a planilha: 268 | grupos de duplicata: 21
Arquivos: coleta.csv (2026 linhas, SHA256 83249AC3DE67), bruto-*.csv, coletar-*.log, consolidar.log, consolidar-resumo.json, json\<fonte>\
Premissas em vigor: ver CLAUDE.md (seção 'Premissas e decisões') e Skills\CONTRATO-DADOS.md (regras de área v2; IPTU pelo valor; VivaReal sem dedup da API; duplicatas D/P).
