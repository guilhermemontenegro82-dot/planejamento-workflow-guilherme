# Chequer de planilha r1 — itens 6 a 10 (Excel COM, só leitura)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$raiz = "D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra"
$dados = "$raiz\_dados\2026-10-15"
$out = "$dados\chequer-planilha-r1"
$rodada = "2026-10-15"
$xlsx = "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$inv = [System.Globalization.CultureInfo]::InvariantCulture

$base = @(Import-Csv "$raiz\_dados\base.csv" -Delimiter ';' -Encoding UTF8)
$bi = @{}; foreach ($r in $base) { $bi[$r.chave] = $r }
$esperadas = @($base | Where-Object { $_.dentro_area -ne 'NAO' })
$naoRows = @($base | Where-Object { $_.dentro_area -eq 'NAO' })
"base: $($base.Count) | dentro_area!=NAO (esperadas na planilha): $($esperadas.Count) | NAO: $($naoRows.Count)"
$naoRows | Group-Object status | ForEach-Object { "  NAO com status $($_.Name): $($_.Count)" }

function Num($s) { if ($null -eq $s -or "$s" -eq '') { return $null }; return [double]::Parse("$s", $inv) }
function BairroPlan($b) { switch ($b) { 'Ipanema/Arpoador' { 'Arpoador (Copacabana)' } default { $b } } }
function EndBase($r) { $rua = $r.rua; $n = $r.numero; if ($rua -eq '') { return '' }; if ($n -eq '') { return "$rua, s/nº" } else { return "$rua, $n" } }

$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
$falhas = @()
try {
  $wb = $xl.Workbooks.Open($xlsx, 0, $true)
  $ws = $wb.Worksheets.Item('IMÓVEIS')
  $ur = $ws.UsedRange
  $lastRow = $ur.Row + $ur.Rows.Count - 1
  $nCols = $ur.Columns.Count
  $hdrRow = 4; $first = 5
  $vals = $ws.Range($ws.Cells.Item(1,1), $ws.Cells.Item($lastRow, $nCols)).Value2
  $forms = $ws.Range($ws.Cells.Item(1,1), $ws.Cells.Item($lastRow, $nCols)).Formula
  # mapa de colunas pelo cabeçalho
  $col = @{}
  for ($c = 1; $c -le $nCols; $c++) { $h = "$($vals[$hdrRow,$c])"; if ($h -ne '') { $col[$h] = $c } }
  "colunas: " + (($col.GetEnumerator() | Sort-Object Value | ForEach-Object { "$($_.Value)=$($_.Key)" }) -join ' | ')
  $cChave = $col['CHAVE']; $cStatus = $col['STATUS']; $cPreco = $col['PREÇO']; $cArea = $col['ÁREA (m²)']; $cCond = $col['CONDOMÍNIO (R$/mês)']; $cIptu = $col['IPTU (R$/mês)']
  $cBairro = $col['BAIRRO']; $cEnd = $col['ENDEREÇO DO IMÓVEL']; $cLink = $col['LINK DE ACESSO DIRETO AO IMÓVEL']; $cPc = $col['1ª CAPTURA']
  $cVm2 = $col['VALOR/M²']; $cCusto = $col['CUSTO MENSAL']; $cFiltro = $col['FILTRO']; $cFxM2 = $col['FAIXA R$/M²']; $cFxP = $col['FAIXA PREÇO']; $cFxA = $col['FAIXA ÁREA']
  $cAreaInt = $col['ÁREA DE INTERESSE']; $cRua = $col['RUA']; $cMud = $col['MUDANÇA DE PREÇO EM']; $cPrecoAnt = $col['PREÇO ANTERIOR']; $cAval = $col['AVALIAÇÃO (SÓCIOS)']; $cObs = $col['OBSERVAÇÕES']; $cNum = $col['Nº']

  # ---------- ITEM 6 ----------
  $dataRows = $lastRow - $first + 1
  "ITEM6 linhas de dados (r$first..r$lastRow): $dataRows | esperadas: $($esperadas.Count) | base total: $($base.Count)"
  $plChaves = @{}; $dup = @()
  for ($r = $first; $r -le $lastRow; $r++) { $k = "$($vals[$r,$cChave])"; if ($k -eq '') { $falhas += "r${r}: CHAVE vazia"; continue }; if ($plChaves.ContainsKey($k)) { $dup += $k } else { $plChaves[$k] = $r } }
  "  chaves na planilha: $($plChaves.Count) | duplicadas: $($dup.Count) $($dup -join ',')"
  $naBaseNao = @($plChaves.Keys | Where-Object { -not $bi.ContainsKey($_) })
  "  chaves da planilha ausentes da base: $($naBaseNao.Count) $(($naBaseNao | Select-Object -First 5) -join ',')"
  $faltam = @($esperadas | Where-Object { -not $plChaves.ContainsKey($_.chave) } | ForEach-Object { $_.chave })
  "  chaves esperadas ausentes da planilha: $($faltam.Count) $(($faltam | Select-Object -First 5) -join ',')"
  $naoNaPl = @($naoRows | Where-Object { $plChaves.ContainsKey($_.chave) })
  "  chaves dentro_area=NAO presentes na planilha: $($naoNaPl.Count)"
  if ($naBaseNao.Count -or $faltam.Count -or $dup.Count -or $naoNaPl.Count) { $falhas += "ITEM6 conjunto de chaves diverge" }

  # sorteio de 8 linhas (semente fixa para reprodutibilidade)
  $rng = New-Object System.Random(20261015)
  $sorteio = @(); while ($sorteio.Count -lt 8) { $x = $rng.Next($first, $lastRow + 1); if ($sorteio -notcontains $x) { $sorteio += $x } }
  # garantir diversidade de status: substituir as duas últimas por uma FORA e uma REMOVIDO se não houver
  $statusRows = @{}; for ($r = $first; $r -le $lastRow; $r++) { $s = "$($vals[$r,$cStatus])"; if (-not $statusRows.ContainsKey($s)) { $statusRows[$s] = @() }; $statusRows[$s] += $r }
  "  status na planilha: " + (($statusRows.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value.Count)" }) -join ' | ')
  foreach ($s in @('FORA DOS CRITÉRIOS','REMOVIDO')) { if (-not ($sorteio | Where-Object { "$($vals[$_,$cStatus])" -eq $s })) { $sorteio[$sorteio.Count-1] = $statusRows[$s][$rng.Next(0,$statusRows[$s].Count)]; $sorteio = @($sorteio | Select-Object -Unique) } }
  while ($sorteio.Count -lt 8) { $x = $rng.Next($first, $lastRow + 1); if ($sorteio -notcontains $x) { $sorteio += $x } }
  "  linhas sorteadas: $($sorteio -join ', ')"
  "ITEM6 comparação das 8 linhas:"
  foreach ($r in $sorteio) {
    $k = "$($vals[$r,$cChave])"; $b = $bi[$k]
    $difs = @()
    $pP = $vals[$r,$cPreco]; $pB = Num $b.preco; if ($pP -ne $pB) { $difs += "PREÇO pl=$pP base=$($b.preco)" }
    $aP = $vals[$r,$cArea]; $aB = Num $b.area_util; if ($aP -ne $aB) { $difs += "ÁREA pl=$aP base=$($b.area_util)" }
    $cP = $vals[$r,$cCond]; $cB = Num $b.condominio_mes; if ("$cP" -ne "$cB") { $difs += "CONDOMÍNIO pl=[$cP] base=[$($b.condominio_mes)]" }
    $iP = $vals[$r,$cIptu]; $iB = Num $b.iptu_mes; if ("$iP" -ne "$iB") { $difs += "IPTU pl=[$iP] base=[$($b.iptu_mes)]" }
    $bP = "$($vals[$r,$cBairro])"; $bB = BairroPlan $b.bairro; if ($bP -ne $bB) { $difs += "BAIRRO pl=$bP base=$($b.bairro)" }
    $eP = "$($vals[$r,$cEnd])"; $eB = EndBase $b; if ($eP -ne $eB) { $difs += "ENDEREÇO pl=[$eP] base=[$eB]" }
    $fL = "$($forms[$r,$cLink])"; $url = ''; if ($fL -match 'HYPERLINK\("([^"]+)"') { $url = $Matches[1] } else { $url = $fL }
    if ($url -ne $b.link) { $difs += "LINK pl=[$url] base=[$($b.link)]" }
    $sP = "$($vals[$r,$cStatus])"; if ($sP -ne $b.status) { $difs += "STATUS pl=$sP base=$($b.status)" }
    $pcP = $vals[$r,$cPc]; $pcS = if ($pcP -is [double]) { [DateTime]::FromOADate($pcP).ToString('yyyy-MM-dd') } else { "$pcP" }; if ($pcS -ne $b.primeira_captura) { $difs += "1ª CAPTURA pl=$pcS base=$($b.primeira_captura)" }
    $ok = if ($difs.Count) { 'DIFERE' } else { 'igual' }
    "  r${r} $k [$sP] $ok | PREÇO=$pP ÁREA=$aP COND=$cP IPTU=$iP BAIRRO=$bP END=$eP 1ªCAPT=$pcS LINK=$url"
    if ($difs.Count) { $falhas += "ITEM6 r${r} ${k}: " + ($difs -join '; '); $difs | ForEach-Object { "      $_" } }
  }

  # ---------- ITEM 7 ----------
  $caixa = @{}; foreach ($a in @('J1','L1','N1','P1','R1','T1','W1')) { $caixa[$a] = $ws.Range($a).Value2 }
  "ITEM7 caixa de filtro: " + (($caixa.GetEnumerator() | ForEach-Object { "$($_.Key)=[$($_.Value)]" }) -join ' ')
  $caixaVazia = -not ($caixa.Values | Where-Object { $null -ne $_ -and "$_" -ne '' })
  foreach ($r in $sorteio) {
    $k = "$($vals[$r,$cChave])"
    $hf = @{}; foreach ($nm in @('VALOR/M²','CUSTO MENSAL','FILTRO')) { $hf[$nm] = $ws.Cells.Item($r, $col[$nm]).HasFormula }
    $pP = $vals[$r,$cPreco]; $aP = $vals[$r,$cArea]; $vm = $vals[$r,$cVm2]; $cu = $vals[$r,$cCusto]; $fi = "$($vals[$r,$cFiltro])"
    $vmEsp = if (($pP -is [double]) -and ($aP -is [double]) -and $aP -gt 0) { $pP / $aP } else { '' }
    $cP = $vals[$r,$cCond]; $iP = $vals[$r,$cIptu]
    $cuEsp = if (($cP -is [double]) -or ($iP -is [double])) { [double]$(if($cP -is [double]){$cP}else{0}) + [double]$(if($iP -is [double]){$iP}else{0}) } else { '' }
    $vmOk = if ($vmEsp -eq '') { "$vm" -eq '' } else { [Math]::Abs([double]$vm - $vmEsp) -lt 0.01 }
    $cuOk = if ($cuEsp -eq '') { "$cu" -eq '' } else { [Math]::Abs([double]$cu - $cuEsp) -lt 0.01 }
    $fiEsp = if (($pP -is [double]) -and ($aP -is [double]) -and ($vm -is [double])) { '✓' } else { '' }
    $fiOk = ($fi -eq $fiEsp)
    "  r${r} $k HasFormula VALOR/M²=$($hf['VALOR/M²']) CUSTO=$($hf['CUSTO MENSAL']) FILTRO=$($hf['FILTRO']) | VALOR/M²=$vm (esp $vmEsp) $vmOk | CUSTO=$cu (esp $cuEsp) $cuOk | FILTRO=[$fi] (esp [$fiEsp]) $fiOk | faixas: $($vals[$r,$cFxM2]) / $($vals[$r,$cFxP]) / $($vals[$r,$cFxA])"
    if (-not ($hf['VALOR/M²'] -and $hf['CUSTO MENSAL'] -and $hf['FILTRO'])) { $falhas += "ITEM7 r${r}: coluna sem fórmula" }
    if (-not ($vmOk -and $cuOk -and $fiOk)) { $falhas += "ITEM7 r${r}: valor de fórmula divergente" }
  }
  # FILTRO em todas as linhas + faixas coerentes em todas as linhas
  $fErr = 0; $fxErr = 0; $fOkCount = 0; $vmTxt = 0
  $fxEx = @()
  for ($r = $first; $r -le $lastRow; $r++) {
    $pP = $vals[$r,$cPreco]; $aP = $vals[$r,$cArea]; $vm = $vals[$r,$cVm2]; $fi = "$($vals[$r,$cFiltro])"
    $numOk = ($pP -is [double]) -and ($aP -is [double]) -and ($vm -is [double])
    if ($numOk) { if ($fi -eq '✓') { $fOkCount++ } else { $fErr++; if ($fErr -le 3) { "  FILTRO vazio com numéricos: r$r $($vals[$r,$cChave])" } } }
    elseif ($fi -eq '✓') { $fErr++; "  FILTRO ✓ sem numéricos: r$r" }
    if (($pP -is [string]) -or ($aP -is [string]) -or ($vm -is [string] -and "$vm" -ne '')) { $vmTxt++ }
    # faixas
    if ($numOk) {
      $m2 = [double]$vm; $fx = "$($vals[$r,$cFxM2])"; $fp = "$($vals[$r,$cFxP])"; $fa = "$($vals[$r,$cFxA])"
      $m2Ok = $true
      if ($fx -match 'até (\d+) mil') { $m2Ok = ($m2 -le [int]$Matches[1]*1000) }
      elseif ($fx -match '(\d+) a (\d+) mil') { $m2Ok = ($m2 -gt [int]$Matches[1]*1000 -and $m2 -le [int]$Matches[2]*1000) }
      elseif ($fx -match 'acima de (\d+) mil') { $m2Ok = ($m2 -gt [int]$Matches[1]*1000) }
      else { $m2Ok = $false }
      $pOk = $true; $p = [double]$pP
      if ($fp -match '(\d+) a (\d+) mil') { $pOk = ($p -ge [int]$Matches[1]*1000 -and $p -le [int]$Matches[2]*1000) }
      elseif ($fp -match 'até (\d+) mil') { $pOk = ($p -le [int]$Matches[1]*1000) }
      elseif ($fp -match 'acima de (\d+) mil') { $pOk = ($p -gt [int]$Matches[1]*1000) }
      elseif ($fp -match '(\d+(?:,\d+)?) a (\d+(?:,\d+)?) mi') { $pOk = ($p -ge [double]::Parse($Matches[1].Replace(',','.'),$inv)*1e6 -and $p -le [double]::Parse($Matches[2].Replace(',','.'),$inv)*1e6) }
      else { $pOk = $false }
      $aOk = $true; $a = [double]$aP
      if ($fa -match '(\d+) a (\d+) m') { $aOk = ($a -ge [int]$Matches[1] -and $a -le [int]$Matches[2]) } else { $aOk = $false }
      if (-not ($m2Ok -and $pOk -and $aOk)) { $fxErr++; if ($fxEx.Count -lt 5) { $fxEx += "r$r m2=$m2 [$fx] $m2Ok | preco=$p [$fp] $pOk | area=$a [$fa] $aOk" } }
    }
  }
  "  FILTRO ✓ em linhas numéricas: $fOkCount | erros FILTRO: $fErr | células preço/área/R\$m² como texto: $vmTxt | faixas incoerentes: $fxErr"
  $fxEx | ForEach-Object { "    $_" }
  # distinct faixas para inspeção
  "  faixas R\$/m² distintas: " + ((5..$lastRow | ForEach-Object { "$($vals[$_,$cFxM2])" } | Sort-Object -Unique) -join ' ; ')
  "  faixas preço distintas: " + ((5..$lastRow | ForEach-Object { "$($vals[$_,$cFxP])" } | Sort-Object -Unique) -join ' ; ')
  "  faixas área distintas: " + ((5..$lastRow | ForEach-Object { "$($vals[$_,$cFxA])" } | Sort-Object -Unique) -join ' ; ')
  if (-not $caixaVazia) { "  AVISO: caixa de filtro não está vazia" }
  if ($fErr -or $fxErr) { $falhas += "ITEM7 FILTRO/faixas: erros FILTRO=$fErr faixas=$fxErr" }

  # ---------- ITEM 8 ----------
  $ordem = @{ 'ATIVO' = 1; 'FORA DOS CRITÉRIOS' = 2; 'REMOVIDO' = 3 }
  $prev = 0; $ordErr = 0
  for ($r = $first; $r -le $lastRow; $r++) { $o = $ordem["$($vals[$r,$cStatus])"]; if ($null -eq $o) { $ordErr++; "  status desconhecido r$r [$($vals[$r,$cStatus])]"; continue }; if ($o -lt $prev) { $ordErr++; if ($ordErr -le 3) { "  ordem quebrada r$r $($vals[$r,$cStatus]) depois de ordem $prev" } }; $prev = $o }
  "ITEM8 quebras de ordem: $ordErr"
  # legenda: cores
  $leg = @{}
  foreach ($a in @('G3','H3','J3','L3','M3','O3')) { $cell = $ws.Range($a); $leg[$a] = "$($cell.Text)=color:$($cell.Interior.Color)/pattern:$($cell.Interior.Pattern)/font:$($cell.Font.Color)" }
  "  legenda: " + (($leg.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key) $($_.Value)" }) -join ' | ')
  $corNovo = $ws.Range('G3').Interior.Color; $corLim = $ws.Range('H3').Interior.Color; $corRem = $ws.Range('J3').Interior.Color; $corFora = $ws.Range('O3').Interior.Color
  $corCaiu = $ws.Range('L3').Interior.Color; $corSubiu = $ws.Range('M3').Interior.Color
  # amostra de cores em linhas: status cell (B), Nº (A), endereço (F), preço (J)
  function CorLinha($r) { $a = $ws.Cells.Item($r, $cNum).Interior.Color; $b = $ws.Cells.Item($r, $cStatus).Interior.Color; $f = $ws.Cells.Item($r, $cEnd).Interior.Color; $j = $ws.Cells.Item($r, $cPreco).Interior.Color; $ai = $ws.Cells.Item($r, $cAreaInt).Interior.Color; return "A=$a B=$b C=$ai F=$f J=$j" }
  # REMOVIDO: todas as linhas
  $remRows = $statusRows['REMOVIDO']; $remErr = 0
  foreach ($r in $remRows) { $c = $ws.Cells.Item($r, $cStatus).Interior.Color; $c2 = $ws.Cells.Item($r, $cEnd).Interior.Color; if ($c -ne $corRem -and $c2 -ne $corRem) { $remErr++; if ($remErr -le 3) { "  REMOVIDO sem cinza r${r}: $(CorLinha $r)" } } }
  "  REMOVIDO: $($remRows.Count) linhas, sem cor da legenda ($corRem): $remErr | exemplo r$($remRows[0]): $(CorLinha $remRows[0])"
  # FORA: amostra 5
  $foraRows = $statusRows['FORA DOS CRITÉRIOS']; $foraErr = 0
  foreach ($r in $foraRows) { $c = $ws.Cells.Item($r, $cStatus).Interior.Color; $c2 = $ws.Cells.Item($r, $cEnd).Interior.Color; if ($c -ne $corFora -and $c2 -ne $corFora) { $foraErr++; if ($foraErr -le 3) { "  FORA sem cor r${r}: $(CorLinha $r)" } } }
  "  FORA DOS CRITÉRIOS: $($foraRows.Count) linhas, sem cor da legenda ($corFora): $foraErr | exemplo r$($foraRows[0]): $(CorLinha $foraRows[0])"
  # NOVOS
  $novos = @($base | Where-Object { $_.primeira_captura -eq $rodada } | ForEach-Object { $_.chave })
  foreach ($k in $novos) { $r = $plChaves[$k]; if ($null -eq $r) { $falhas += "ITEM8 novo $k não está na planilha"; continue }; $cores = CorLinha $r; $temVerde = ($cores -match "=$corNovo\b"); $pcv = $vals[$r,$cPc]; $pcTxt = if ($pcv -is [double]) { [DateTime]::FromOADate($pcv).ToString('dd/MM/yyyy') } else { "$pcv" }; $stTxt = "$($vals[$r,$cStatus])"; "  NOVO $k r$r status=$stTxt 1a-captura=$pcTxt cores: $cores | cor NOVO ($corNovo) presente: $temVerde"; if (-not $temVerde) { $falhas += "ITEM8 novo $k r$r sem marca verde" } }
  # LIMITE / A CONFIRMAR em amarelo (ATIVO)
  $limRows = @(); for ($r = $first; $r -le $lastRow; $r++) { $ai = "$($vals[$r,$cAreaInt])"; if ($ai -in @('LIMITE','A CONFIRMAR') -and "$($vals[$r,$cStatus])" -eq 'ATIVO') { $limRows += $r } }
  $limErr = 0
  foreach ($r in $limRows) { $cores = CorLinha $r; if ($cores -notmatch "=$corLim\b") { $limErr++; if ($limErr -le 3) { "  LIMITE/A CONFIRMAR sem amarelo r$r $($vals[$r,$cAreaInt]): $cores" } } }
  "  LIMITE/A CONFIRMAR ATIVO: $($limRows.Count) linhas, sem cor da legenda ($corLim): $limErr | exemplo r$($limRows[0]): $(CorLinha $limRows[0])"
  $limTodos = @(); for ($r = $first; $r -le $lastRow; $r++) { $ai = "$($vals[$r,$cAreaInt])"; if ($ai -in @('LIMITE','A CONFIRMAR')) { $limTodos += $r } }
  "  LIMITE/A CONFIRMAR qualquer status: $($limTodos.Count) (gerar-planilha disse 79)"
  if ($ordErr -or $remErr -or $limErr) { $falhas += "ITEM8 ordem=$ordErr removidos sem cinza=$remErr limite sem amarelo=$limErr" }
  # preço alterado na rodada: marcas
  $mudRows = @(); for ($r = $first; $r -le $lastRow; $r++) { $m = $vals[$r,$cMud]; if ($m -is [double] -and [DateTime]::FromOADate($m).ToString('yyyy-MM-dd') -eq $rodada) { $mudRows += $r } }
  "  MUDANÇA DE PREÇO EM = rodada: $($mudRows.Count) linhas"
  foreach ($r in $mudRows) { "    r$r $($vals[$r,$cChave]) status=$($vals[$r,$cStatus]) preço=$($vals[$r,$cPreco]) anterior=$($vals[$r,$cPrecoAnt]) cor J=$($ws.Cells.Item($r,$cPreco).Interior.Color) (caiu=$corCaiu subiu=$corSubiu)" }
  $subiuRows = 0; $caiuRows = 0
  for ($r = $first; $r -le $lastRow; $r++) { $cj = $ws.Cells.Item($r,$cPreco).Interior.Color; if ($cj -eq $corCaiu) { $caiuRows++ } elseif ($cj -eq $corSubiu) { $subiuRows++ } }
  "  células PREÇO com cor 'caiu': $caiuRows | 'subiu': $subiuRows"

  # ---------- ITEM 9 ----------
  $avalN = 0; $obsN = 0
  for ($r = $first; $r -le $lastRow; $r++) { if ("$($vals[$r,$cAval])" -ne '') { $avalN++ }; if ("$($vals[$r,$cObs])" -ne '') { $obsN++ } }
  "ITEM9 colunas manuais na planilha: AVALIAÇÃO preenchidas=$avalN OBSERVAÇÕES preenchidas=$obsN (backup 2026-10-15 tem 0 linhas)"
  $bAval = @($base | Where-Object { $_.avaliacao_socios -ne '' -or $_.observacoes -ne '' })
  "  base com avaliacao_socios/observacoes preenchidos: $($bAval.Count)"

  # ---------- ITEM 10 ----------
  $d2 = $ws.Range('D2').Value2; $d2s = if ($d2 -is [double]) { [DateTime]::FromOADate($d2).ToString('yyyy-MM-dd') } else { "$d2" }
  "ITEM10 A2=[$($ws.Range('A2').Text)] D2=[$($ws.Range('D2').Text)] -> $d2s | F2=[$($ws.Range('F2').Text)]"
  if ($d2s -ne $rodada) { $falhas += "ITEM10 Data atualização = $d2s" }
  $abas = @($wb.Worksheets | ForEach-Object { $_.Name })
  "  abas: $($abas -join ' | ')"
  foreach ($a in @('IMÓVEIS','RESUMO','HISTÓRICO RODADAS','CRITÉRIOS')) { if ($abas -notcontains $a) { $falhas += "ITEM10 aba $a ausente" } }
  # HISTÓRICO
  $wh = $wb.Worksheets.Item('HISTÓRICO RODADAS'); $uh = $wh.UsedRange; $hv = $uh.Value2
  $hRows = @{}
  for ($r = 5; $r -le $uh.Rows.Count; $r++) { $dv = $hv[$r,1]; if ($null -eq $dv) { continue }; $ds = if ($dv -is [double]) { [DateTime]::FromOADate($dv).ToString('yyyy-MM-dd') } else { "$dv" }; $hRows[$ds] = @(1..10 | ForEach-Object { $hv[$r,$_] }) }
  foreach ($k in ($hRows.Keys | Sort-Object)) { "  HISTÓRICO $k : " + (($hRows[$k] | Select-Object -Skip 1) -join ' | ') }
  $espH = @{ '2026-10-11' = @(652,14,216,882,882,0,0,882); '2026-10-14' = @(645,14,207,866,70,83,8,866); '2026-10-15' = @(197,9,62,268,4,36,3,268) }
  foreach ($k in $espH.Keys) { if (-not $hRows.ContainsKey($k)) { $falhas += "ITEM10 HISTÓRICO sem linha $k"; continue }; $got = @($hRows[$k][1..8] | ForEach-Object { [int]$_ }); $cmp = Compare-Object $got $espH[$k] -SyncWindow 0; if ($cmp) { $falhas += "ITEM10 HISTÓRICO $k = $($got -join ',') esperado $($espH[$k] -join ',')" } else { "  HISTÓRICO $k bate com resumo-rodada.json" } }
  # RESUMO por bairro x status recalculado da base (linhas da planilha)
  $wr = $wb.Worksheets.Item('RESUMO'); $rv = $wr.UsedRange.Value2
  $calc = @{}
  foreach ($b in $esperadas) { $bp = BairroPlan $b.bairro; if (-not $calc.ContainsKey($bp)) { $calc[$bp] = @{ ATIVO=0; NOVOS=0; FORA=0; REM=0; TOTAL=0 } }; $c = $calc[$bp]; $c.TOTAL++; switch ($b.status) { 'ATIVO' { $c.ATIVO++; if ($b.primeira_captura -eq $rodada) { $c.NOVOS++ } } 'FORA DOS CRITÉRIOS' { $c.FORA++ } 'REMOVIDO' { $c.REM++ } } }
  $tot = @{ ATIVO=0; NOVOS=0; FORA=0; REM=0; TOTAL=0 }; foreach ($c in $calc.Values) { $tot.ATIVO += $c.ATIVO; $tot.NOVOS += $c.NOVOS; $tot.FORA += $c.FORA; $tot.REM += $c.REM; $tot.TOTAL += $c.TOTAL }; $calc['TOTAL'] = $tot
  for ($r = 7; $r -le 10; $r++) {
    $nome = "$($rv[$r,1])"; $got = @(2..6 | ForEach-Object { [int]$rv[$r,$_] }); $c = $calc[$nome]
    if ($null -eq $c) { $falhas += "ITEM10 RESUMO bairro desconhecido [$nome]"; continue }
    $esp = @($c.ATIVO,$c.NOVOS,$c.FORA,$c.REM,$c.TOTAL)
    $ok = -not (Compare-Object $got $esp -SyncWindow 0)
    "  RESUMO r$r $nome planilha=$($got -join ',') base=$($esp -join ',') $(if($ok){'bate'}else{'DIFERE'})"
    if (-not $ok) { $falhas += "ITEM10 RESUMO $nome planilha=$($got -join ',') base=$($esp -join ',')" }
  }
  # por fonte
  $fonteMap = @{ 'VIVAREAL'='VivaReal/Zap'; 'QUINTOANDAR'='QuintoAndar'; 'CHAVESNAMAO'='Chaves na Mão' }
  $cf = @{}
  foreach ($b in $esperadas) { $fp = $fonteMap[$b.fonte]; if (-not $cf.ContainsKey($fp)) { $cf[$fp] = @{ ATIVO=0; NOVOS=0; FORA=0; REM=0; TOTAL=0 } }; $c = $cf[$fp]; $c.TOTAL++; switch ($b.status) { 'ATIVO' { $c.ATIVO++; if ($b.primeira_captura -eq $rodada) { $c.NOVOS++ } } 'FORA DOS CRITÉRIOS' { $c.FORA++ } 'REMOVIDO' { $c.REM++ } } }
  for ($r = 14; $r -le 16; $r++) { $nome = "$($rv[$r,1])"; $got = @(2..6 | ForEach-Object { [int]$rv[$r,$_] }); $c = $cf[$nome]; $esp = @($c.ATIVO,$c.NOVOS,$c.FORA,$c.REM,$c.TOTAL); $ok = -not (Compare-Object $got $esp -SyncWindow 0); "  RESUMO fonte r$r $nome planilha=$($got -join ',') base=$($esp -join ',') $(if($ok){'bate'}else{'DIFERE'})"; if (-not $ok) { $falhas += "ITEM10 RESUMO fonte $nome diverge" } }
  # movimentos
  $mov = @{}; for ($r = 20; $r -le 29; $r++) { $mov["$($rv[$r,1])".Trim()] = $rv[$r,2] }
  "  RESUMO movimentos: " + (($mov.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' | ')
  $pa = @($base | Where-Object { $_.preco_alterado_em -eq $rodada })
  $paPl = @($pa | Where-Object { $_.dentro_area -ne 'NAO' })
  $paCaiu = @($paPl | Where-Object { (Num $_.preco) -lt (Num $_.preco_anterior) }).Count; $paSubiu = @($paPl | Where-Object { (Num $_.preco) -gt (Num $_.preco_anterior) }).Count
  $paAtivo = @($paPl | Where-Object { $_.status -eq 'ATIVO' })
  "  base: preco_alterado_em=rodada total=$($pa.Count) (na planilha $($paPl.Count): caiu $paCaiu subiu $paSubiu; ATIVO $($paAtivo.Count)) | resumo-rodada preco_alterado=3 | RESUMO diz $($mov['Preço alterado nesta rodada'])"
  $paPl | ForEach-Object { "    $($_.chave) status=$($_.status) dentro=$($_.dentro_area) $($_.preco_anterior)->$($_.preco)" }
  $remHoje = @($esperadas | Where-Object { $_.removido_em -eq $rodada }).Count
  $ativoSim = @($esperadas | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM' }).Count; $ativoLim = @($esperadas | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'LIMITE' }).Count; $ativoAC = @($esperadas | Where-Object { $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'A CONFIRMAR' }).Count
  "  base: removidos hoje na planilha=$remHoje | ATIVO SIM=$ativoSim LIMITE=$ativoLim A CONFIRMAR=$ativoAC | novos=$($novos.Count)"
  $dupN = @($esperadas | Where-Object { $_.duplicata_grupo -ne '' }).Count
  "  base: linhas com duplicata_grupo=$dupN (RESUMO diz $($mov['Possíveis duplicatas (anúncios em grupo)']))"
  # CRITÉRIOS: condominio_min e ruas excluídas
  $wc = $wb.Worksheets.Item('CRITÉRIOS'); $cv = $wc.UsedRange.Value2; $cRows = $wc.UsedRange.Rows.Count
  $condMin = ''; $excl = @()
  for ($r = 1; $r -le $cRows; $r++) { if ("$($cv[$r,1])" -eq 'condominio_min') { $condMin = $cv[$r,2] }; $linha = @(1..8 | ForEach-Object { "$($cv[$r,$_])" }) -join ' | '; if ($linha -match 'exclu') { $excl += "r${r}: $linha" } }
  "  CRITÉRIOS condominio_min=$condMin | linhas com 'exclu': $($excl.Count)"
  $excl | Select-Object -First 12 | ForEach-Object { "    $_" }

  # ---------- amostra de links para item 11 ----------
  $ativoRows = $statusRows['ATIVO']; $linkSample = @()
  $rng2 = New-Object System.Random(777)
  while ($linkSample.Count -lt 5) { $r = $ativoRows[$rng2.Next(0,$ativoRows.Count)]; if ($linkSample -notcontains $r) { $linkSample += $r } }
  $linksOut = @()
  foreach ($r in $linkSample) { $fL = "$($forms[$r,$cLink])"; $url = if ($fL -match 'HYPERLINK\("([^"]+)"') { $Matches[1] } else { $fL }; $linksOut += "$r;$($vals[$r,$cChave]);$url" }
  [System.IO.File]::WriteAllLines("$out\links-amostra.csv", $linksOut, (New-Object System.Text.UTF8Encoding($true)))
  "links amostrados: " + ($linksOut -join ' || ')
  # links vazios em ATIVO
  $vazios = 0; foreach ($r in $ativoRows) { if ("$($forms[$r,$cLink])" -eq '') { $vazios++ } }
  "  ATIVO com LINK vazio: $vazios"
  if ($vazios) { $falhas += "ITEM11 $vazios linhas ATIVO com link vazio" }
} finally {
  if ($wb) { $wb.Close($false) }
  $xl.Quit()
  [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($xl)
  [GC]::Collect(); [GC]::WaitForPendingFinalizers()
}
""
"FALHAS ($($falhas.Count)):"; $falhas | ForEach-Object { "  $_" }
