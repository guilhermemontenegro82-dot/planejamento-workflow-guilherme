# Chequer r1 — complemento: faixas (parser corrigido), ordem com NOVO, fontes de preço alterado, duplicatas, linha NOVO x base
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$raiz = "D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra"
$xlsx = "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$base = @(Import-Csv "$raiz\_dados\base.csv" -Delimiter ';' -Encoding UTF8); $bi = @{}; foreach ($r in $base) { $bi[$r.chave] = $r }
function Lim($s) { # devolve [lo, hi] em unidades absolutas a partir do texto da faixa
  $t = $s -replace '^\d+ · ', ''
  if ($t -match '^até (\d+) mil') { $hi = [double]$Matches[1] * 1000; return @(0.0, $hi) }
  if ($t -match '^acima de (\d+) mil') { $lo = [double]$Matches[1] * 1000; return @($lo, 1e12) }
  if ($t -match '^(\d+(?:,\d+)?) (mil|mi)? ?a (\d+(?:,\d+)?) (mil|mi|m²)') {
    $u2 = $Matches[4]; $u1 = if ($Matches[2]) { $Matches[2] } else { $u2 }
    $mult = @{ 'mil' = 1000.0; 'mi' = 1000000.0; 'm²' = 1.0 }
    $n1 = [double]::Parse(($Matches[1] -replace ',', '.'), $inv); $n3 = [double]::Parse(($Matches[3] -replace ',', '.'), $inv)
    $k1 = [double]$mult[$u1]; $k2 = [double]$mult[$u2]
    $lo = $n1 * $k1; $hi = $n3 * $k2
    return @($lo, $hi)
  }
  return $null
}
$xl = New-Object -ComObject Excel.Application; $xl.Visible = $false; $xl.DisplayAlerts = $false
try {
  $wb = $xl.Workbooks.Open($xlsx, 0, $true); $ws = $wb.Worksheets.Item('IMÓVEIS'); $ur = $ws.UsedRange
  $lastRow = $ur.Row + $ur.Rows.Count - 1; $nCols = $ur.Columns.Count
  $vals = $ws.Range($ws.Cells.Item(1,1), $ws.Cells.Item($lastRow, $nCols)).Value2
  $forms = $ws.Range($ws.Cells.Item(1,1), $ws.Cells.Item($lastRow, $nCols)).Formula
  # faixas: todas as linhas
  $fxErr = 0; $ex = @(); $bordas = @()
  for ($r = 5; $r -le $lastRow; $r++) {
    $p = $vals[$r,10]; $a = $vals[$r,11]; $m2 = $vals[$r,12]
    if (-not (($p -is [double]) -and ($a -is [double]) -and ($m2 -is [double]))) { continue }
    $lm = Lim "$($vals[$r,16])"; $lp = Lim "$($vals[$r,17])"; $la = Lim "$($vals[$r,18])"
    $ok = ($lm -and $lp -and $la) -and ($m2 -ge $lm[0] -and $m2 -le $lm[1]) -and ($p -ge $lp[0] -and $p -le $lp[1]) -and ($a -ge $la[0] -and $a -le $la[1])
    if (-not $ok) { $fxErr++; if ($ex.Count -lt 5) { $ex += "r$r m2=$m2 [$($vals[$r,16])] preco=$p [$($vals[$r,17])] area=$a [$($vals[$r,18])]" } }
    # bordas exatas para documentar a convenção
    if ($p -in @(600000,700000,800000,900000,1000000) -and $bordas.Count -lt 4) { $bordas += "preço $p -> [$($vals[$r,17])]" }
    if ($a -in @(40,45,50,55,60) -and $bordas.Count -lt 8) { $bordas += "área $a -> [$($vals[$r,18])]" }
  }
  "FAIXAS: linhas incoerentes = $fxErr (de $($lastRow-4))"; $ex | ForEach-Object { "  $_" }
  "  convenção nas bordas: " + ($bordas -join ' ; ')
  # ordem com NOVO = ATIVO
  $ordem = @{ 'ATIVO' = 1; 'NOVO' = 1; 'FORA DOS CRITÉRIOS' = 2; 'REMOVIDO' = 3 }; $prev = 0; $ordErr = 0; $blocos = @()
  for ($r = 5; $r -le $lastRow; $r++) { $s = "$($vals[$r,2])"; $o = $ordem[$s]; if ($null -eq $o) { $ordErr++; "  status desconhecido r$r [$s]"; continue }; if ($o -lt $prev) { $ordErr++; "  ordem quebrada r$r $s" }; if ($o -ne $prev) { $blocos += "$s começa em r$r" }; $prev = $o }
  "ORDEM (NOVO contado como ATIVO): quebras = $ordErr | blocos: $($blocos -join ' ; ')"
  # linhas NOVO x base
  for ($r = 5; $r -le $lastRow; $r++) {
    if ("$($vals[$r,2])" -ne 'NOVO') { continue }
    $k = "$($vals[$r,37])"; $b = $bi[$k]; $pcv = $vals[$r,27]
    $pc = if ($pcv -is [double]) { [DateTime]::FromOADate($pcv).ToString('yyyy-MM-dd') } else { "$pcv" }
    $pr = $vals[$r,10]; $ar = $vals[$r,11]
    "  NOVO r$r $k planilha: STATUS=NOVO 1a-captura=$pc PRECO=$pr AREA=$ar | base: status=$($b.status) pc=$($b.primeira_captura) preco=$($b.preco) area=$($b.area_util)"
  }
  # preço alterado: fonte da célula PREÇO
  $l3 = $ws.Range('L3').Font.Color; $m3 = $ws.Range('M3').Font.Color
  foreach ($r in @(242, 370)) { $c = $ws.Cells.Item($r,10); $k = "$($vals[$r,37])"; $v = $c.Value2; $ant = $vals[$r,29]; $md = $vals[$r,30]; $mds = if ($md -is [double]) { [DateTime]::FromOADate($md).ToString('yyyy-MM-dd') } else { "$md" }; $fc = $c.Font.Color; $fb = $c.Font.Bold; "PRECO r$r $k valor=$v anterior=$ant mudanca_em=$mds Font.Color=$fc Bold=$fb (legenda L3 caiu font=$l3 M3 subiu font=$m3)" }
  $verde = 0; $verm = 0; for ($r = 5; $r -le $lastRow; $r++) { $fc = $ws.Cells.Item($r,10).Font.Color; if ($fc -eq 32768) { $verde++ } elseif ($fc -eq 192) { $verm++ } }
  "PREÇO com fonte verde (caiu): $verde | vermelha (subiu): $verm"
  for ($r = 5; $r -le $lastRow; $r++) { $fc = $ws.Cells.Item($r,10).Font.Color; if ($fc -in @(32768,192)) { $md = $vals[$r,30]; $mds = if ($md -is [double]) { [DateTime]::FromOADate($md).ToString('yyyy-MM-dd') } else { "$md" }; "  r$r $($vals[$r,37]) status=$($vals[$r,2]) preço=$($vals[$r,10]) anterior=$($vals[$r,29]) mudança_em=$mds fonte=$fc" } }
  # duplicatas na planilha
  $dupN = 0; for ($r = 5; $r -le $lastRow; $r++) { if ("$($vals[$r,32])" -ne '') { $dupN++ } }
  "POSSÍVEL DUPLICATA preenchida na planilha: $dupN (RESUMO diz 586; base tem 594 com duplicata_grupo, das quais $(@($base | Where-Object { $_.duplicata_grupo -ne '' -and $_.dentro_area -eq 'NAO' }).Count) estão fora da planilha por dentro_area=NAO)"
  # datas: alguma coluna de data como texto?
  $txtDatas = 0; foreach ($c in @(26,27,28,30,31)) { for ($r = 5; $r -le $lastRow; $r++) { $v = $vals[$r,$c]; if ($v -is [string] -and $v -ne '') { $txtDatas++ } } }
  "Datas como texto nas colunas Z/AA/AB/AD/AE: $txtDatas"
  # largura das colunas e formato numérico de amostra
  "Larguras: " + ((1..$nCols | ForEach-Object { "$($ws.Cells.Item(4,$_).Text.Substring(0,[Math]::Min(6,$ws.Cells.Item(4,$_).Text.Length)))=$([Math]::Round($ws.Columns.Item($_).ColumnWidth,1))" }) -join ' ')
  "Formato PREÇO r5: $($ws.Cells.Item(5,10).NumberFormatLocal) | VALOR/M² r5: $($ws.Cells.Item(5,12).NumberFormatLocal) | 1ª CAPTURA r5: $($ws.Cells.Item(5,27).NumberFormatLocal) | ÁREA r5: $($ws.Cells.Item(5,11).NumberFormatLocal)"
  "Congelamento/filtro: AutoFilterMode=$($ws.AutoFilterMode) | FreezePanes janela: $($xl.ActiveWindow.FreezePanes) SplitRow=$($xl.ActiveWindow.SplitRow)"
} finally { if ($wb) { $wb.Close($false) }; $xl.Quit(); [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($xl); [GC]::Collect(); [GC]::WaitForPendingFinalizers() }
