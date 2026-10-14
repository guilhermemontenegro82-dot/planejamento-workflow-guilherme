$ErrorActionPreference='Stop'
$raiz='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$xlsx="$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$out="$raiz\_dados\2026-10-14\chequer-planilha-r1"
$xl=New-Object -ComObject Excel.Application; $xl.Visible=$false; $xl.DisplayAlerts=$false; $wb=$null
try{
$wb=$xl.Workbooks.Open($xlsx,0,$true)
$ws=$wb.Worksheets.Item('IMÓVEIS')
$sb=New-Object Text.StringBuilder
for($r=5;$r -le 956;$r++){ [void]$sb.AppendLine(("{0}`t{1}`t{2}`t{3}`t{4}" -f $r,$ws.Cells.Item($r,3).Interior.Color,$ws.Cells.Item($r,10).Font.Color,$ws.Cells.Item($r,10).Font.Bold,$ws.Cells.Item($r,12).NumberFormat)) }
[IO.File]::WriteAllText("$out\planilha-cores2.tsv",$sb.ToString(),(New-Object Text.UTF8Encoding($true)))
"D2 text: " + $ws.Range('D2').Text + " | value2 " + $ws.Range('D2').Value2
"autofilter: " + $ws.AutoFilterMode
"widths: " + ((1..38 | %{ [math]::Round($ws.Columns.Item($_).ColumnWidth,1) }) -join ',')
"J5 text '" + $ws.Range('J5').Text + "' K5 '" + $ws.Range('K5').Text + "' L5 '" + $ws.Range('L5').Text + "' O9 '" + $ws.Range('O9').Text + "'"
"J5 numfmt " + $ws.Range('J5').NumberFormat + " | L5 " + $ws.Range('L5').NumberFormat + " | AA5 " + $ws.Range('AA5').NumberFormat + " | Z5 " + $ws.Range('Z5').NumberFormat
"errors in sheet: " 
$cnt=0; try{ $e=$ws.UsedRange.SpecialCells(-4123,16); $cnt=$e.Count }catch{ $cnt=0 }; "formula errors: $cnt"
$cnt2=0; try{ $e2=$ws.UsedRange.SpecialCells(2,23); $cnt2=$e2.Count }catch{ $cnt2=0 }; "texto/erros constantes (nao relevante): $cnt2"
} finally { if($wb){$wb.Close($false)}; $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
