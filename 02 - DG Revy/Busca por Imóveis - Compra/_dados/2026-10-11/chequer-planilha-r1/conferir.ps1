# conferir.ps1 — chequer de planilha, rodada 2026-10-11, r1. Só leitura. Saída: relatório + dumps nesta pasta.
$ErrorActionPreference = 'Stop'
$raiz   = 'D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$dados  = "$raiz\_dados\2026-10-11"
$work   = "$dados\chequer-planilha-r1"
$xlsx   = "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$baseP  = "$raiz\_dados\base.csv"
$coletaP = "$dados\coleta.csv"
$resumoP = "$dados\resumo-rodada.json"
$rodada = '2026-10-11'
$rel = New-Object System.Collections.Generic.List[string]
function L([string]$s) { $rel.Add($s); Write-Host $s }
$inv = [System.Globalization.CultureInfo]::InvariantCulture
function ToNum($s) { $t = "$s".Trim(); if ($t -eq '') { return $null }; return [double]::Parse($t, $inv) }

# ---------------------------------------------------------------- base.csv
$base = @(Import-Csv -Path $baseP -Delimiter ';' -Encoding UTF8)
L "BASE linhas=$($base.Count) colunas=$(($base[0].PSObject.Properties | Measure-Object).Count)"
$baseIdx = @{}; foreach ($r in $base) { $baseIdx[$r.chave] = $r }
L "BASE chaves únicas=$($baseIdx.Count)"
$st = $base | Group-Object status | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "BASE status: $($st -join ' | ')"
$da = $base | Group-Object dentro_area | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "BASE dentro_area: $($da -join ' | ')"
$pc = $base | Group-Object primeira_captura | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "BASE primeira_captura: $($pc -join ' | ')"
$uv = $base | Group-Object ultima_verificacao | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "BASE ultima_verificacao: $($uv -join ' | ')"
L "BASE removido_em não vazio=$(@($base | Where-Object { "$($_.removido_em)".Trim() -ne '' }).Count) | preco_anterior não vazio=$(@($base | Where-Object { "$($_.preco_anterior)".Trim() -ne '' }).Count) | preco_alterado_em não vazio=$(@($base | Where-Object { "$($_.preco_alterado_em)".Trim() -ne '' }).Count)"
$histRuim = @($base | Where-Object { "$($_.historico_precos)" -ne "${rodada}:$($_.preco)" })
L "BASE historico_precos != '<rodada>:<preco>': $($histRuim.Count)"
if ($histRuim.Count -gt 0) { $histRuim | Select-Object -First 3 | ForEach-Object { L "   ex.: $($_.chave) hist='$($_.historico_precos)' preco=$($_.preco)" } }
L "BASE avaliacao_socios não vazio=$(@($base | Where-Object { "$($_.avaliacao_socios)".Trim() -ne '' }).Count) | observacoes não vazio=$(@($base | Where-Object { "$($_.observacoes)".Trim() -ne '' }).Count)"
$fo = $base | Group-Object fonte | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "BASE fonte: $($fo -join ' | ')"

# ---------------------------------------------------------------- coleta.csv (item 2)
$coleta = @(Import-Csv -Path $coletaP -Delimiter ';' -Encoding UTF8)
L "COLETA linhas=$($coleta.Count)"
$ca = $coleta | Group-Object dentro_area | ForEach-Object { "$($_.Name)=$($_.Count)" }; L "COLETA dentro_area: $($ca -join ' | ')"
$colIn = @($coleta | Where-Object { "$($_.dentro_area)".Trim().ToUpper() -ne 'NAO' })
L "COLETA chaves com dentro_area != NAO: $($colIn.Count)"
$faltam = New-Object System.Collections.Generic.List[string]; $statusErr = New-Object System.Collections.Generic.List[string]
foreach ($r in $colIn) {
  $k = $r.chave
  if (-not $baseIdx.ContainsKey($k)) { $faltam.Add($k); continue }
  $b = $baseIdx[$k]
  if ($b.status -ne 'ATIVO' -or $b.ultima_verificacao -ne $rodada) { $statusErr.Add("$k status=$($b.status) ultima=$($b.ultima_verificacao)") }
}
L "ITEM2 chaves da coleta (≠NAO) faltando na base: $($faltam.Count) | com status/ultima errados: $($statusErr.Count)"
$colInIdx = @{}; foreach ($r in $colIn) { $colInIdx[$r.chave] = 1 }
$baseExtra = @($base | Where-Object { -not $colInIdx.ContainsKey($_.chave) })
L "ITEM2 chaves da base que NÃO estão na coleta (≠NAO): $($baseExtra.Count)"
# coleta NAO que entrou na base?
$naoNaBase = @($coleta | Where-Object { "$($_.dentro_area)".Trim().ToUpper() -eq 'NAO' -and $baseIdx.ContainsKey($_.chave) })
L "ITEM2 chaves NAO da coleta presentes na base: $($naoNaBase.Count)"
# amostra: 3 chaves da coleta comparadas campo a campo com a base
$rngC = New-Object System.Random(20261011)
$amC = @($colIn | Sort-Object { $rngC.Next() } | Select-Object -First 3)
foreach ($r in $amC) { $b = $baseIdx[$r.chave]; L "ITEM2 amostra $($r.chave): coleta preco=$($r.preco) area=$($r.area_util) dentro=$($r.dentro_area) | base preco=$($b.preco) area=$($b.area_util) dentro=$($b.dentro_area) status=$($b.status) ultima=$($b.ultima_verificacao)" }

# ---------------------------------------------------------------- resumo-rodada.json (item 3)
Add-Type -AssemblyName System.Web.Extensions
$ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer; $ser.MaxJsonLength = [int]::MaxValue
$js = $ser.DeserializeObject((Get-Content $resumoP -Raw -Encoding UTF8))
L "RESUMO-JSON novos=$($js['novos']) removidos=$($js['removidos']) preco_alterado=$($js['preco_alterado']) reativados=$($js['reativados']) fora=$($js['fora_criterios']) nao_verif=$($js['nao_verificados']) total_base=$($js['total_base']) total_ativo=$($js['total_ativo']) limite=$($js['limite']) a_confirmar=$($js['a_confirmar'])"
L "RESUMO-JSON coletados: VIVAREAL=$($js['coletados']['VIVAREAL']) QUINTOANDAR=$($js['coletados']['QUINTOANDAR']) CHAVESNAMAO=$($js['coletados']['CHAVESNAMAO']) | observacao='$($js['observacao'])'"
$novosLista = @($js['listas']['novos'])
L "RESUMO-JSON listas.novos tamanho=$($novosLista.Count) removidos=$(@($js['listas']['removidos']).Count) preco_alterado=$(@($js['listas']['preco_alterado']).Count)"
$novosIdx = @{}; foreach ($k in $novosLista) { $novosIdx[$k] = 1 }
$novosForaBase = @($novosLista | Where-Object { -not $baseIdx.ContainsKey($_) })
$baseForaNovos = @($base | Where-Object { -not $novosIdx.ContainsKey($_.chave) })
L "ITEM3 listas.novos sem par na base: $($novosForaBase.Count) | base sem par em listas.novos: $($baseForaNovos.Count)"
$pcRod = @($base | Where-Object { $_.primeira_captura -eq $rodada }).Count
L "ITEM3 base com primeira_captura=$rodada : $pcRod (json novos=$($js['novos']))"

# ---------------------------------------------------------------- planilha via COM (itens 6-11)
$app = New-Object -ComObject Excel.Application
$app.Visible = $false; $app.DisplayAlerts = $false
$wb = $null
try {
  $wb = $app.Workbooks.Open($xlsx, 0, $true)
  $abas = @(); foreach ($s in $wb.Worksheets) { $abas += $s.Name }
  L "PLANILHA abas: $($abas -join ' | ') (ReadOnly=$($wb.ReadOnly))"
  $ws = $wb.Worksheets.Item('IMÓVEIS')
  L "IMÓVEIS A1='$($ws.Range('A1').Value2)' A2='$($ws.Range('A2').Value2)' D2(Value2)=$($ws.Range('D2').Value2) D2(Text)='$($ws.Range('D2').Text)' D2(fmt)='$($ws.Range('D2').NumberFormatLocal)' F2='$($ws.Range('F2').Value2)'"
  L "IMÓVEIS legenda G3='$($ws.Range('G3').Value2)' cor=$($ws.Range('G3').Interior.Color) | H3='$($ws.Range('H3').Value2)' cor=$($ws.Range('H3').Interior.Color) | J3='$($ws.Range('J3').Value2)' cor=$($ws.Range('J3').Interior.Color)"
  $ultLin = $ws.Cells.Item($ws.Rows.Count, 32).End(-4162).Row   # coluna AF = CHAVE
  $ultCol = $ws.Cells.Item(4, $ws.Columns.Count).End(-4159).Column
  L "IMÓVEIS cabeçalho linha 4, última coluna=$ultCol, última linha com CHAVE=$ultLin → linhas de dados=$($ultLin - 4)"
  $hdr = $ws.Range($ws.Cells.Item(4, 1), $ws.Cells.Item(4, $ultCol)).Value2
  $cab = @(); for ($j = 1; $j -le $ultCol; $j++) { $cab += "$($hdr[1, $j])" }
  L "IMÓVEIS cabeçalho: $($cab -join ' | ')"
  function ColDe([string]$nome) { for ($j = 0; $j -lt $cab.Count; $j++) { if ($cab[$j] -eq $nome) { return $j + 1 } }; return 0 }
  $cNUM = ColDe 'Nº'; $cSTATUS = ColDe 'STATUS'; $cAREAI = ColDe 'ÁREA DE INTERESSE'; $cLOCAL = ColDe 'LOCAL PESQUISA'; $cBAIRRO = ColDe 'BAIRRO'; $cEND = ColDe 'ENDEREÇO DO IMÓVEL'
  $cPRECO = ColDe 'PREÇO'; $cAREA = ColDe 'ÁREA (m²)'; $cM2 = ColDe 'VALOR/M²'; $cCOND = ColDe 'CONDOMÍNIO (R$/mês)'; $cIPTU = ColDe 'IPTU (R$/mês)'; $cCUSTO = ColDe 'CUSTO MENSAL'
  $cCAP = ColDe '1ª CAPTURA'; $cULT = ColDe 'ÚLTIMA VERIFICAÇÃO'; $cAVAL = ColDe 'AVALIAÇÃO (SÓCIOS)'; $cOBS = ColDe 'OBSERVAÇÕES'; $cLINK = ColDe 'LINK DE ACESSO DIRETO AO IMÓVEL'; $cZAP = ColDe 'LINK ZAP'; $cCHAVE = ColDe 'CHAVE'; $cREM = ColDe 'REMOVIDO EM'
  L "IMÓVEIS índices: Nº=$cNUM STATUS=$cSTATUS ÁREA.INT=$cAREAI BAIRRO=$cBAIRRO END=$cEND PREÇO=$cPRECO ÁREA=$cAREA M2=$cM2 COND=$cCOND IPTU=$cIPTU CUSTO=$cCUSTO 1ªCAP=$cCAP ÚLT=$cULT AVAL=$cAVAL OBS=$cOBS LINK=$cLINK ZAP=$cZAP CHAVE=$cCHAVE"
  if ($cCHAVE -ne 32) { L "AVISO: CHAVE não está na coluna 32; última linha recalculada" ; $ultLin = $ws.Cells.Item($ws.Rows.Count, $cCHAVE).End(-4162).Row }
  $L1 = 5; $L2 = $ultLin; $n = $L2 - $L1 + 1
  $vals = $ws.Range($ws.Cells.Item($L1, 1), $ws.Cells.Item($L2, $ultCol)).Value2
  $fM2 = $ws.Range($ws.Cells.Item($L1, $cM2), $ws.Cells.Item($L2, $cM2)).Formula
  $fCUSTO = $ws.Range($ws.Cells.Item($L1, $cCUSTO), $ws.Cells.Item($L2, $cCUSTO)).Formula
  $fLINK = $ws.Range($ws.Cells.Item($L1, $cLINK), $ws.Cells.Item($L2, $cLINK)).Formula
  $fZAP = $ws.Range($ws.Cells.Item($L1, $cZAP), $ws.Cells.Item($L2, $cZAP)).Formula
  $hfM2 = $ws.Range($ws.Cells.Item($L1, $cM2), $ws.Cells.Item($L2, $cM2)).HasFormula
  $hfCUSTO = $ws.Range($ws.Cells.Item($L1, $cCUSTO), $ws.Cells.Item($L2, $cCUSTO)).HasFormula
  L "ITEM7 HasFormula da coluna inteira: VALOR/M²=$hfM2 CUSTO MENSAL=$hfCUSTO (True = todas as $n células são fórmula)"
  # dump completo (valores) para auditoria
  $dump = New-Object System.Collections.Generic.List[string]
  $dump.Add('linha;' + ($cab -join ';'))
  for ($i = 1; $i -le $n; $i++) {
    $campos = @("$($L1 + $i - 1)")
    for ($j = 1; $j -le $ultCol; $j++) { $v = $vals[$i, $j]; $t = "$v" -replace '[\r\n]+', ' ' -replace ';', ','; $campos += $t }
    $dump.Add($campos -join ';')
  }
  [System.IO.File]::WriteAllLines("$work\imoveis-dump.csv", $dump, (New-Object System.Text.UTF8Encoding($true)))
  # chaves planilha × base
  $plIdx = @{}; $dupPl = 0; $ordemRuim = New-Object System.Collections.Generic.List[string]
  $ordemStatus = @{ 'ATIVO' = 0; 'NOVO' = 0; 'FORA DOS CRITÉRIOS' = 1; 'REMOVIDO' = 2 }
  $prevOrd = -1; $statusCont = @{}
  for ($i = 1; $i -le $n; $i++) {
    $k = "$($vals[$i, $cCHAVE])"; if ($plIdx.ContainsKey($k)) { $dupPl++ } else { $plIdx[$k] = $i }
    $s = "$($vals[$i, $cSTATUS])"; if (-not $statusCont.ContainsKey($s)) { $statusCont[$s] = 0 }; $statusCont[$s]++
    $o = 9; if ($ordemStatus.ContainsKey($s)) { $o = $ordemStatus[$s] }
    if ($o -lt $prevOrd) { $ordemRuim.Add("linha $($L1 + $i - 1) status $s depois de ordem $prevOrd") }; $prevOrd = $o
  }
  $plSemBase = @($plIdx.Keys | Where-Object { -not $baseIdx.ContainsKey($_) })
  $baseSemPl = @($baseIdx.Keys | Where-Object { -not $plIdx.ContainsKey($_) })
  L "ITEM6 planilha linhas=$n base=$($base.Count) | chaves duplicadas na planilha=$dupPl | planilha sem base=$($plSemBase.Count) | base sem planilha=$($baseSemPl.Count)"
  L "ITEM8 STATUS na planilha: $(($statusCont.Keys | ForEach-Object { "$_=$($statusCont[$_])" }) -join ' | ') | quebras de ordem=$($ordemRuim.Count)"
  # Nº sequencial
  $numRuim = 0; for ($i = 1; $i -le $n; $i++) { if ([double]$vals[$i, $cNUM] -ne $i) { $numRuim++ } }
  L "ITEM6 Nº fora de sequência: $numRuim"
  # ordenação dentro de ATIVO: bairro (Ipanema, Leblon, Arpoador) e R$/m² crescente
  $ordB = @{ 'Ipanema' = 0; 'Leblon' = 1; 'Arpoador (Copacabana)' = 2 }
  $quebraB = 0; $quebraM2 = 0; $pb = -1; $pm = -1.0
  for ($i = 1; $i -le $n; $i++) {
    $b = "$($vals[$i, $cBAIRRO])"; $ob = 9; if ($ordB.ContainsKey($b)) { $ob = $ordB[$b] }
    $p = $vals[$i, $cPRECO]; $a = $vals[$i, $cAREA]; $m = [double]::MaxValue; if ($p -is [double] -and $a -is [double] -and $a -gt 0) { $m = $p / $a }
    if ($ob -lt $pb) { $quebraB++; $pm = -1.0 } elseif ($ob -eq $pb -and $m -lt $pm - 0.0001) { $quebraM2++ }
    if ($ob -ne $pb) { $pm = -1.0 }
    $pb = $ob; if ($m -gt $pm) { $pm = $m }
  }
  L "ITEM8 ordem interna ATIVO: quebras de bairro=$quebraB | quebras de R\$/m² crescente dentro do bairro=$quebraM2"
  $bai = @{}; for ($i = 1; $i -le $n; $i++) { $b = "$($vals[$i, $cBAIRRO])"; if (-not $bai.ContainsKey($b)) { $bai[$b] = 0 }; $bai[$b]++ }
  L "PLANILHA bairros: $(($bai.Keys | Sort-Object | ForEach-Object { "$_=$($bai[$_])" }) -join ' | ')"
  $ai = @{}; for ($i = 1; $i -le $n; $i++) { $b = "$($vals[$i, $cAREAI])"; if (-not $ai.ContainsKey($b)) { $ai[$b] = 0 }; $ai[$b]++ }
  L "PLANILHA área de interesse: $(($ai.Keys | Sort-Object | ForEach-Object { "$_=$($ai[$_])" }) -join ' | ')"
  # colunas manuais vazias? (item 9)
  $avalNV = 0; $obsNV = 0
  for ($i = 1; $i -le $n; $i++) { if ("$($vals[$i, $cAVAL])".Trim() -ne '') { $avalNV++ }; if ("$($vals[$i, $cOBS])".Trim() -ne '') { $obsNV++ } }
  L "ITEM9 planilha AVALIAÇÃO (SÓCIOS) não vazias=$avalNV | OBSERVAÇÕES não vazias=$obsNV"
  # cores (item 8): coluna STATUS (B) verde NOVO; coluna ÁREA DE INTERESSE (C) amarelo em LIMITE/A CONFIRMAR; nenhuma linha cinza
  $verde = 198 + 239 * 256 + 206 * 65536; $amarelo = 255 + 235 * 256 + 156 * 65536; $cinza = 230 + 230 * 256 + 230 * 65536
  $nVerdeOk = 0; $nVerdeRuim = 0; $nAmOk = 0; $nAmRuim = 0; $nAmIndevido = 0; $nCinza = 0
  for ($i = 1; $i -le $n; $i++) {
    $lin = $L1 + $i - 1
    $s = "$($vals[$i, $cSTATUS])"; $a = "$($vals[$i, $cAREAI])"
    $cb = $ws.Cells.Item($lin, $cSTATUS).Interior.Color
    $cc = $ws.Cells.Item($lin, $cAREAI).Interior.Color
    $ca2 = $ws.Cells.Item($lin, 1).Interior.Color
    if ($s -eq 'NOVO') { if ($cb -eq $verde) { $nVerdeOk++ } else { $nVerdeRuim++ } }
    if ($a -eq 'LIMITE' -or $a -eq 'A CONFIRMAR') { if ($cc -eq $amarelo) { $nAmOk++ } else { $nAmRuim++ } } elseif ($cc -eq $amarelo) { $nAmIndevido++ }
    if ($ca2 -eq $cinza) { $nCinza++ }
  }
  L "ITEM8 cores: NOVO verde ok=$nVerdeOk ruim=$nVerdeRuim | LIMITE/A CONFIRMAR amarelo ok=$nAmOk ruim=$nAmRuim indevido=$nAmIndevido | linhas com A cinza (REMOVIDO)=$nCinza"
  $ex5 = $ws.Range("B5"); L "ITEM8 exemplo B5='$($ex5.Value2)' Interior.Color=$($ex5.Interior.Color) Font.Color=$($ex5.Font.Color) Bold=$($ex5.Font.Bold)"
  $primLim = 0; for ($i = 1; $i -le $n; $i++) { $a = "$($vals[$i, $cAREAI])"; if ($a -eq 'LIMITE' -or $a -eq 'A CONFIRMAR') { $primLim = $L1 + $i - 1; break } }
  if ($primLim -gt 0) { $exC = $ws.Cells.Item($primLim, $cAREAI); L "ITEM8 exemplo C$primLim='$($exC.Value2)' Interior.Color=$($exC.Interior.Color) Font.Color=$($exC.Font.Color)" }

  # ---- 8 linhas sorteadas (itens 6 e 7)
  $rng = New-Object System.Random(1011)
  $sorteio = @(); while ($sorteio.Count -lt 8) { $x = $rng.Next(1, $n + 1); if ($sorteio -notcontains $x) { $sorteio += $x } }
  $sorteio = @($sorteio | Sort-Object)
  $mapaFonte = @{ 'VIVAREAL' = 'VivaReal/Zap'; 'QUINTOANDAR' = 'QuintoAndar'; 'CHAVESNAMAO' = 'Chaves na Mão' }
  function BairroExib($r) {
    $bc = "$($r.bairro)".Trim()
    if ($bc -match '(?i)^ipanema\s*/\s*arpoador') { return 'Arpoador (Copacabana)' }
    if ($bc -match '(?i)^ipanema') { return 'Ipanema' }
    if ($bc -match '(?i)^leblon') { return 'Leblon' }
    $b = $bc; if ($b -eq '') { $b = "$($r.bairro_site)".Trim() }; if ($b -eq '') { $b = "$($r.poligono)".Trim() }
    if ($b -match '(?i)copacabana|arpoador') { return 'Arpoador (Copacabana)' }
    if ($b -match '(?i)^ipanema') { return 'Ipanema' }
    if ($b -match '(?i)^leblon') { return 'Leblon' }
    if ($b -eq '') { return '(não informado)' }
    return $b
  }
  function Igual($a, $b) { if ($null -eq $a -and $null -eq $b) { return $true }; if ($null -eq $a -or $null -eq $b) { return $false }; if ($a -is [double] -or $b -is [double]) { return ([math]::Abs([double]$a - [double]$b) -lt 0.005) }; return ("$a" -eq "$b") }
  $falhas6 = 0; $falhas7 = 0
  $am = New-Object System.Collections.Generic.List[string]
  $am.Add('linha;chave;campo;planilha;base;ok')
  foreach ($i in $sorteio) {
    $lin = $L1 + $i - 1; $k = "$($vals[$i, $cCHAVE])"; $b = $baseIdx[$k]
    if ($null -eq $b) { L "ITEM6 linha $lin chave $k NÃO EXISTE na base"; $falhas6++; continue }
    $rua = "$($b.rua)".Trim(); $num = "$($b.numero)".Trim()
    $endEsp = if ($rua -eq '') { '(endereço não informado)' } elseif ($num -eq '') { "$rua, s/nº" } else { "$rua, $num" }
    $stEsp = if ($b.status -eq 'ATIVO' -and $b.primeira_captura -eq $rodada) { 'NOVO' } else { $b.status }
    $capPl = $vals[$i, $cCAP]; $capPlD = ''; if ($capPl -is [double]) { $capPlD = [datetime]::FromOADate($capPl).ToString('yyyy-MM-dd') }
    $ultPl = $vals[$i, $cULT]; $ultPlD = ''; if ($ultPl -is [double]) { $ultPlD = [datetime]::FromOADate($ultPl).ToString('yyyy-MM-dd') }
    $fl = "$($fLINK[$i, 1])"; $urlPl = ''; if ($fl -match '^=HYPERLINK\("([^"]+)"') { $urlPl = $Matches[1] }
    $pares = @(
      @('PREÇO', $vals[$i, $cPRECO], (ToNum $b.preco)),
      @('ÁREA', $vals[$i, $cAREA], (ToNum $b.area_util)),
      @('CONDOMÍNIO', $vals[$i, $cCOND], (ToNum $b.condominio_mes)),
      @('IPTU', $vals[$i, $cIPTU], (ToNum $b.iptu_mes)),
      @('BAIRRO', "$($vals[$i, $cBAIRRO])", (BairroExib $b)),
      @('ENDEREÇO', "$($vals[$i, $cEND])", $endEsp),
      @('LINK', $urlPl, "$($b.link)".Trim()),
      @('STATUS', "$($vals[$i, $cSTATUS])", $stEsp),
      @('1ª CAPTURA', $capPlD, "$($b.primeira_captura)"),
      @('ÚLTIMA VERIFICAÇÃO', $ultPlD, "$($b.ultima_verificacao)"),
      @('LOCAL PESQUISA', "$($vals[$i, $cLOCAL])", $mapaFonte["$($b.fonte)"]),
      @('ÁREA DE INTERESSE', "$($vals[$i, $cAREAI])", "$($b.dentro_area)")
    )
    foreach ($p in $pares) { $ok = Igual $p[1] $p[2]; if (-not $ok) { $falhas6++ }; $am.Add("$lin;$k;$($p[0]);$($p[1]);$($p[2]);$ok") }
    # fórmulas (item 7)
    $preco = $vals[$i, $cPRECO]; $area = $vals[$i, $cAREA]; $cond = $vals[$i, $cCOND]; $iptu = $vals[$i, $cIPTU]
    $m2Esp = $null; if ($preco -is [double] -and $area -is [double] -and $area -gt 0) { $m2Esp = $preco / $area }
    $custoEsp = $null; $cnt = 0; $soma = 0.0; if ($cond -is [double]) { $cnt++; $soma += $cond }; if ($iptu -is [double]) { $cnt++; $soma += $iptu }; if ($cnt -gt 0) { $custoEsp = $soma }
    $m2Pl = $vals[$i, $cM2]; if ("$m2Pl" -eq '') { $m2Pl = $null }
    $custoPl = $vals[$i, $cCUSTO]; if ("$custoPl" -eq '') { $custoPl = $null }
    $okM2 = (("$($fM2[$i, 1])").StartsWith('=')) -and (Igual $m2Pl $m2Esp)
    $okCu = (("$($fCUSTO[$i, 1])").StartsWith('=')) -and (Igual $custoPl $custoEsp)
    if (-not $okM2) { $falhas7++ }; if (-not $okCu) { $falhas7++ }
    $am.Add("$lin;$k;VALOR/M² fórmula;$($fM2[$i, 1]) → $m2Pl;$m2Esp;$okM2")
    $am.Add("$lin;$k;CUSTO MENSAL fórmula;$($fCUSTO[$i, 1]) → $custoPl;$custoEsp;$okCu")
  }
  [System.IO.File]::WriteAllLines("$work\amostra-8-linhas.csv", $am, (New-Object System.Text.UTF8Encoding($true)))
  L "ITEM6 linhas sorteadas (planilha): $(($sorteio | ForEach-Object { $L1 + $_ - 1 }) -join ', ') | campos divergentes=$falhas6"
  L "ITEM7 fórmulas divergentes nas 8 linhas=$falhas7"
  # fórmulas em TODAS as linhas (bônus): quantas células de M2/CUSTO não começam com '='
  $semF = 0; for ($i = 1; $i -le $n; $i++) { if (-not ("$($fM2[$i, 1])").StartsWith('=')) { $semF++ }; if (-not ("$($fCUSTO[$i, 1])").StartsWith('=')) { $semF++ } }
  L "ITEM7 células de VALOR/M² + CUSTO MENSAL sem fórmula (todas as linhas): $semF de $($n * 2)"
  # M2 fórmula exemplo
  L "ITEM7 exemplo linha 5: M2 fórmula='$($fM2[1, 1])' valor=$($vals[1, $cM2]) | CUSTO fórmula='$($fCUSTO[1, 1])' valor=$($vals[1, $cCUSTO]) | PREÇO=$($vals[1, $cPRECO]) ÁREA=$($vals[1, $cAREA]) COND=$($vals[1, $cCOND]) IPTU=$($vals[1, $cIPTU])"
  # ---- links (item 11): 5 sorteados entre linhas ATIVO/NOVO; conferir formato HYPERLINK em todas
  $linkVazio = 0; $linkNaoHyper = 0; $linkDiverge = 0
  for ($i = 1; $i -le $n; $i++) {
    $fl = "$($fLINK[$i, 1])"; $k = "$($vals[$i, $cCHAVE])"; $b = $baseIdx[$k]
    if ($fl -eq '') { $linkVazio++; continue }
    if ($fl -notmatch '^=HYPERLINK\("([^"]+)"') { $linkNaoHyper++; continue }
    if ($null -ne $b -and $Matches[1] -ne "$($b.link)".Trim()) { $linkDiverge++ }
  }
  L "ITEM11 LINK: vazios=$linkVazio não-HYPERLINK=$linkNaoHyper URL diferente da base=$linkDiverge (de $n)"
  $rng2 = New-Object System.Random(7)
  $sorteioL = @(); while ($sorteioL.Count -lt 5) { $x = $rng2.Next(1, $n + 1); if ($sorteioL -notcontains $x) { $sorteioL += $x } }
  $links = New-Object System.Collections.Generic.List[string]
  foreach ($i in $sorteioL) { $fl = "$($fLINK[$i, 1])"; if ($fl -match '^=HYPERLINK\("([^"]+)"') { $links.Add("$($L1 + $i - 1);$($vals[$i, $cCHAVE]);$($vals[$i, $cSTATUS]);$($Matches[1])") } else { $links.Add("$($L1 + $i - 1);$($vals[$i, $cCHAVE]);$($vals[$i, $cSTATUS]);SEM-LINK") } }
  [System.IO.File]::WriteAllLines("$work\links-sorteados.csv", $links, (New-Object System.Text.UTF8Encoding($true)))
  L "ITEM11 links sorteados gravados: $($links.Count)"

  # ---- RESUMO (item 10)
  $wsR = $wb.Worksheets.Item('RESUMO')
  $ur = $wsR.UsedRange; $rv = $ur.Value2; $nr = $ur.Rows.Count; $ncR = $ur.Columns.Count
  L "RESUMO UsedRange=$($ur.Address($false, $false)) A2='$($wsR.Range('A2').Value2)' B2(Text)='$($wsR.Range('B2').Text)' A3='$($wsR.Range('A3').Value2)'"
  $resDump = New-Object System.Collections.Generic.List[string]
  for ($i = 1; $i -le $nr; $i++) { $campos = @(); for ($j = 1; $j -le $ncR; $j++) { $campos += ("$($rv[$i, $j])" -replace ';', ',') }; $resDump.Add("$i;" + ($campos -join ';')) }
  [System.IO.File]::WriteAllLines("$work\resumo-dump.csv", $resDump, (New-Object System.Text.UTF8Encoding($true)))
  # bloco bairro × status
  $tit = 0; for ($i = 1; $i -le $nr; $i++) { if ("$($rv[$i, 1])" -eq 'IMÓVEIS POR BAIRRO E STATUS') { $tit = $i; break } }
  $linCab = $tit + 1; $cabRes = @(); for ($j = 1; $j -le 6; $j++) { $cabRes += "$($rv[$linCab, $j])" }
  L "RESUMO bloco 'IMÓVEIS POR BAIRRO E STATUS' na linha $tit; cabeçalho linha ${linCab}: $($cabRes -join ' | ')"
  $recon = @{}; foreach ($r in $base) { $bb = BairroExib $r; if (-not $recon.ContainsKey($bb)) { $recon[$bb] = @{ A = 0; N = 0; F = 0; R = 0; T = 0 } }; $recon[$bb].T++; if ($r.status -eq 'ATIVO') { $recon[$bb].A++; if ($r.primeira_captura -eq $rodada) { $recon[$bb].N++ } }; if ($r.status -eq 'FORA DOS CRITÉRIOS') { $recon[$bb].F++ }; if ($r.status -eq 'REMOVIDO') { $recon[$bb].R++ } }
  $divRes = 0; $i = $tit + 2
  while ($i -le $nr -and "$($rv[$i, 1])" -ne '') {
    $bb = "$($rv[$i, 1])"; $va = $rv[$i, 2]; $vn = $rv[$i, 3]; $vf = $rv[$i, 4]; $vr = $rv[$i, 5]; $vt = $rv[$i, 6]
    if ($bb -eq 'TOTAL') { $ea = @($base | Where-Object status -eq 'ATIVO').Count; $en = $pcRod; $ef = @($base | Where-Object status -eq 'FORA DOS CRITÉRIOS').Count; $er = @($base | Where-Object status -eq 'REMOVIDO').Count; $et = $base.Count }
    elseif ($recon.ContainsKey($bb)) { $ea = $recon[$bb].A; $en = $recon[$bb].N; $ef = $recon[$bb].F; $er = $recon[$bb].R; $et = $recon[$bb].T }
    else { $ea = -1; $en = -1; $ef = -1; $er = -1; $et = -1 }
    $ok = ([double]$va -eq $ea -and [double]$vn -eq $en -and [double]$vf -eq $ef -and [double]$vr -eq $er -and [double]$vt -eq $et)
    if (-not $ok) { $divRes++ }
    L "ITEM10 RESUMO linha ${i}: '$bb' planilha A=$va N=$vn F=$vf R=$vr T=$vt | base A=$ea N=$en F=$ef R=$er T=$et | ok=$ok"
    $i++
  }
  L "ITEM10 RESUMO bairro×status divergências=$divRes"
  # bloco movimentos
  $tm = 0; for ($i = 1; $i -le $nr; $i++) { if ("$($rv[$i, 1])" -like 'MOVIMENTOS DA RODADA*') { $tm = $i; break } }
  if ($tm -gt 0) { $i = $tm + 2; while ($i -le $nr -and "$($rv[$i, 1])" -ne '') { L "ITEM10 RESUMO movimentos: '$($rv[$i, 1])' = $($rv[$i, 2])"; $i++ } }
  $limB = @($base | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'LIMITE' }).Count; $acB = @($base | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'A CONFIRMAR' }).Count; $simB = @($base | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM' }).Count
  $dupB = @($base | Where-Object { "$($_.duplicata_grupo)".Trim() -ne '' }).Count
  L "ITEM10 base recalculada: ATIVO em SIM=$simB LIMITE=$limB A CONFIRMAR=$acB | com duplicata_grupo=$dupB"
  # bloco por fonte
  $tf = 0; for ($i = 1; $i -le $nr; $i++) { if ("$($rv[$i, 1])" -eq 'IMÓVEIS POR FONTE') { $tf = $i; break } }
  if ($tf -gt 0) { $i = $tf + 2; while ($i -le $nr -and "$($rv[$i, 1])" -ne '') { L "ITEM10 RESUMO fonte: '$($rv[$i, 1])' A=$($rv[$i, 2]) N=$($rv[$i, 3]) F=$($rv[$i, 4]) R=$($rv[$i, 5]) T=$($rv[$i, 6])"; $i++ } }

  # ---- HISTÓRICO RODADAS (item 10)
  $wsH = $wb.Worksheets.Item('HISTÓRICO RODADAS')
  $uh = $wsH.UsedRange; $hv = $uh.Value2; $nh = $uh.Rows.Count; $nch = $uh.Columns.Count
  L "HISTÓRICO UsedRange=$($uh.Address($false, $false))"
  for ($i = 1; $i -le $nh; $i++) { $campos = @(); for ($j = 1; $j -le $nch; $j++) { $v = $hv[$i, $j]; if ($i -ge 5 -and $j -eq 1 -and $v -is [double]) { $v = [datetime]::FromOADate($v).ToString('yyyy-MM-dd') }; $campos += "$v" }; L "HISTÓRICO linha ${i}: $($campos -join ' | ')" }
  L "HISTÓRICO A5 Text='$($wsH.Range('A5').Text)' fmt='$($wsH.Range('A5').NumberFormatLocal)'"
  # ---- CRITÉRIOS existe
  $wsC = $wb.Worksheets.Item('CRITÉRIOS'); L "CRITÉRIOS A1='$($wsC.Range('A1').Value2)' UsedRange=$($wsC.UsedRange.Address($false, $false))"
  # ---- tipos: números como texto? (item 12 apoio)
  $txtNum = 0; foreach ($cc in @($cPRECO, $cAREA, $cCOND, $cIPTU)) { for ($i = 1; $i -le $n; $i++) { $v = $vals[$i, $cc]; if ($v -is [string] -and $v -ne '') { $txtNum++ } } }
  L "ITEM12 células numéricas (PREÇO/ÁREA/COND/IPTU) armazenadas como texto: $txtNum"
  $fmtP = $ws.Cells.Item(5, $cPRECO).NumberFormatLocal; $fmtD = $ws.Cells.Item(5, $cCAP).NumberFormatLocal
  L "ITEM12 formatos: PREÇO='$fmtP' Text='$($ws.Cells.Item(5, $cPRECO).Text)' | 1ª CAPTURA='$fmtD' Text='$($ws.Cells.Item(5, $cCAP).Text)' | LINK Text='$($ws.Cells.Item(5, $cLINK).Text)'"
  # larguras
  $larg = @(); for ($j = 1; $j -le $ultCol; $j++) { $larg += ("{0}={1}" -f $cab[$j - 1], [math]::Round($ws.Columns.Item($j).ColumnWidth, 1)) }
  L "ITEM12 larguras: $($larg -join '; ')"
  L "PLANILHA painéis: FreezePanes=$($wb.Windows.Item(1).FreezePanes) SplitRow=$($wb.Windows.Item(1).SplitRow) SplitColumn=$($wb.Windows.Item(1).SplitColumn) | AutoFilterMode=$($ws.AutoFilterMode)"
} finally {
  if ($null -ne $wb) { $wb.Close($false) }
  $app.Quit()
  foreach ($o in @($ws, $wsR, $wsH, $wsC, $wb, $app)) { if ($null -ne $o) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($o) } }
  [GC]::Collect(); [GC]::WaitForPendingFinalizers()
}
[System.IO.File]::WriteAllLines("$work\relatorio-conferencia.txt", $rel, (New-Object System.Text.UTF8Encoding($true)))
Write-Host "FIM"
