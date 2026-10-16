$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$x="$root\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
try {
  $wb=$xl.Workbooks.Open($x,0,$true)
  foreach($ws in $wb.Worksheets){ "ABA: $($ws.Name) used=$($ws.UsedRange.Address())" }
  $ws=$wb.Worksheets.Item('IMÓVEIS')
  $ur=$ws.UsedRange
  "rows $($ur.Rows.Count) cols $($ur.Columns.Count)"
  for($r=1;$r -le 4;$r++){
    for($c=1;$c -le $ur.Columns.Count;$c++){
      $cell=$ws.Cells.Item($r,$c)
      $f=$cell.Formula; $v=$cell.Value2
      if($f -ne '' -or $v -ne $null){ "R$r C$c [$($ws.Cells.Item($r,$c).Address($false,$false))] f=<$f> v=<$v> nf=$($cell.NumberFormatLocal)" }
    }
  }
} finally { $wb.Close($false); $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
