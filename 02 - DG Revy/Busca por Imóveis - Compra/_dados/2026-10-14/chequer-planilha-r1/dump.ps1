$ErrorActionPreference='Stop'
$raiz='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$xlsx="$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$out="$raiz\_dados\2026-10-14\chequer-planilha-r1"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
try{
$wb=$xl.Workbooks.Open($xlsx,0,$true)
foreach($ws in $wb.Worksheets){ "{0}: {1}" -f $ws.Name,$ws.UsedRange.Address() }
$ws=$wb.Worksheets.Item('IMÓVEIS')
$ur=$ws.UsedRange
"rows $($ur.Rows.Count) cols $($ur.Columns.Count)"
for($r=1;$r -le 4;$r++){ $l=@(); for($c=1;$c -le $ur.Columns.Count;$c++){ $cell=$ws.Cells.Item($r,$c); $l+=("[{0}]{1}|{2}" -f $c,$cell.Formula,$cell.Text)}; "ROW $r : " + ($l -join ' ;; ') }
} finally { $wb.Close($false); $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
