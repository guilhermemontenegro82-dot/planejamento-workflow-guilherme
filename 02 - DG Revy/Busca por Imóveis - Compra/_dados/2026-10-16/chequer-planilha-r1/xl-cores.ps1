$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$w="$root\_dados\2026-10-16\chequer-planilha-r1"
$x="$root\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
function Hex($c){ $c=[int]$c; '{0:X2}{1:X2}{2:X2}' -f ($c -band 255),(($c -shr 8) -band 255),(($c -shr 16) -band 255) }
try {
  $wb=$xl.Workbooks.Open($x,0,$true)
  $ws=$wb.Worksheets.Item(1)
  $rows=New-Object System.Collections.ArrayList
  for($r=5;$r -le 906;$r++){
    $c=$ws.Cells.Item($r,3); $l=$ws.Cells.Item($r,12); $m=$ws.Cells.Item($r,13); $ac=$ws.Cells.Item($r,29)
    [void]$rows.Add([pscustomobject]@{lin=$r; area=$c.Value2; corC=(Hex $c.Interior.Color); fontL=(Hex $l.Font.Color); corL=(Hex $l.Interior.Color); fontAC=(Hex $ac.Font.Color); corAC=(Hex $ac.Interior.Color); status=$ws.Cells.Item($r,2).Value2; pa=$ws.Cells.Item($r,30).Value2; fontJ=(Hex $ws.Cells.Item($r,10).Font.Color); fontB=(Hex $ws.Cells.Item($r,2).Font.Color)})
  }
  $rows | Export-Csv "$w\cores-dump.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
  "legenda L3 font=" + (Hex $ws.Range('L3').Font.Color) + " M3 font=" + (Hex $ws.Range('M3').Font.Color) + " L3 int=" + (Hex $ws.Range('L3').Interior.Color)+ " fontJ3="+(Hex $ws.Range('J3').Font.Color)
  "CF count: " + $ws.Cells.FormatConditions.Count
  "freeze: "
  $ws.Activate(); $xl.ActiveWindow.FreezePanes
  "SplitRow=" + $xl.ActiveWindow.SplitRow + " SplitCol=" + $xl.ActiveWindow.SplitColumn
} finally { $wb.Close($false); $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
