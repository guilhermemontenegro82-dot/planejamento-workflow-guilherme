# Descoberta de layout da planilha (só leitura)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$raiz = "D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra"
$xlsx = "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
try {
  $wb = $xl.Workbooks.Open($xlsx, 0, $true)
  "Abas: " + (($wb.Worksheets | ForEach-Object { $_.Name }) -join ' | ')
  foreach ($ws in $wb.Worksheets) {
    $ur = $ws.UsedRange
    "== $($ws.Name): UsedRange $($ur.Address($false,$false)) linhas=$($ur.Rows.Count) cols=$($ur.Columns.Count)"
    $nr = [Math]::Min(6, $ur.Rows.Count); $nc = $ur.Columns.Count
    for ($r = 1; $r -le $nr; $r++) {
      $vals = @()
      for ($c = 1; $c -le $nc; $c++) { $cell = $ws.Cells.Item($r, $c); $v = $cell.Text; if ($v -ne '') { $vals += "[$($cell.Address($false,$false))|$c]=$v" } }
      "  r${r}: " + ($vals -join ' ; ')
    }
  }
  $ws = $wb.Worksheets.Item('IMÓVEIS')
  $ur = $ws.UsedRange
  "IMÓVEIS última linha: $($ur.Row + $ur.Rows.Count - 1)"
  # formulas on row 4 (first data row probably)
  for ($r = 2; $r -le 5; $r++) { for ($c = 1; $c -le $ur.Columns.Count; $c++) { $cell = $ws.Cells.Item($r,$c); if ($cell.HasFormula) { "  fórmula r${r}c${c}: $($cell.Formula)" } } }
  "RESUMO completo:"
  $ws2 = $wb.Worksheets.Item('RESUMO'); $u2 = $ws2.UsedRange
  for ($r = 1; $r -le $u2.Rows.Count; $r++) { $vals=@(); for ($c=1;$c -le $u2.Columns.Count;$c++){ $v=$ws2.Cells.Item($r,$c).Text; if($v -ne ''){$vals += "c$c=$v"} }; if ($vals.Count){"  r${r}: "+($vals -join ' ; ')} }
  "HISTÓRICO completo:"
  $ws3 = $wb.Worksheets.Item('HISTÓRICO RODADAS'); $u3 = $ws3.UsedRange
  for ($r = 1; $r -le $u3.Rows.Count; $r++) { $vals=@(); for ($c=1;$c -le $u3.Columns.Count;$c++){ $v=$ws3.Cells.Item($r,$c).Text; if($v -ne ''){$vals += "c$c=$v"} }; if ($vals.Count){"  r${r}: "+($vals -join ' ; ')} }
  "CRITÉRIOS primeiras 20 linhas:"
  $ws4 = $wb.Worksheets.Item('CRITÉRIOS'); $u4 = $ws4.UsedRange
  for ($r = 1; $r -le [Math]::Min(20,$u4.Rows.Count); $r++) { $vals=@(); for ($c=1;$c -le $u4.Columns.Count;$c++){ $v=$ws4.Cells.Item($r,$c).Text; if($v -ne ''){$vals += "c$c=$v"} }; if ($vals.Count){"  r${r}: "+($vals -join ' ; ')} }
} finally {
  if ($wb) { $wb.Close($false) }
  $xl.Quit()
  [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($xl)
  [GC]::Collect(); [GC]::WaitForPendingFinalizers()
}
