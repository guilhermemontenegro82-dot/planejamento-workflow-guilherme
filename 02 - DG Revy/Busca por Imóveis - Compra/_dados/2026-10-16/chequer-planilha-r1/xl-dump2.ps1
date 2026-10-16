$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$w="$root\_dados\2026-10-16\chequer-planilha-r1"
$x="$root\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
try {
  $wb=$xl.Workbooks.Open($x,0,$true)
  $ws=$wb.Worksheets.Item(1)
  $fml=$ws.Range("AI5:AJ906").Formula
  $out=New-Object System.Collections.ArrayList
  for($i=1;$i -le 902;$i++){ $a1=$fml[$i,1]; $a2=$fml[$i,2]; $ln0=$i+4; [void]$out.Add([pscustomobject]@{lin=$ln0; ai=$a1; aj=$a2}) }
  $out | Export-Csv "$w\links-dump.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
  # char codes
  $h=$ws.Range('H1').Value2; "H1 codes: " + (($h.ToCharArray()|%{[int]$_}) -join ',')
  $sf=$ws.Range('S5').Formula; $i1=$sf.IndexOf('"V"'); "S5 formula tail codes: " + (($sf.Substring($sf.Length-12).ToCharArray()|%{[int]$_}) -join ',')
  "S5 value codes: " + ((("" + $ws.Range('S5').Value2).ToCharArray()|%{[int]$_}) -join ',') + " font=" + $ws.Range('S5').Font.Name
  "S7 value: " + $ws.Range('S7').Value2
  $filt=$ws.Range('S5:S906').Value2; $nv=0; $ne=0; for($i=1;$i -le 902;$i++){ if("$($filt[$i,1])" -ne ''){$nv++}else{$ne++} }; "S nao vazios=$nv vazios=$ne"
  # inputs row1
  $ln=''; foreach($c in 1..30){ $v=$ws.Cells.Item(1,$c).Value2; if($v -ne $null){ $ln+="[$($ws.Cells.Item(1,$c).Address($false,$false))=$v] " } }; $ln
  # freeze/autofilter
  "AutoFilterMode=" + $ws.AutoFilterMode
  "widths: " + ((1..38|%{ [math]::Round($ws.Columns.Item($_).ColumnWidth,1) }) -join ',')
} finally { $wb.Close($false); $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
