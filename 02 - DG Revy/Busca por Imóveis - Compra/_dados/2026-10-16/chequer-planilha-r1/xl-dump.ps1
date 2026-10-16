$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$w="$root\_dados\2026-10-16\chequer-planilha-r1"
$x="$root\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
try {
  $wb=$xl.Workbooks.Open($x,0,$true)
  $ws=$wb.Worksheets.Item(1)
  "aba1=" + $ws.Name
  $last=906; $nc=38
  $vals=$ws.Range($ws.Cells.Item(5,1),$ws.Cells.Item($last,$nc)).Value2
  $fml=$ws.Range($ws.Cells.Item(5,1),$ws.Cells.Item($last,$nc)).Formula
  $txt=@()
  $out=New-Object System.Collections.ArrayList
  for($i=1;$i -le ($last-4);$i++){
    $row=$i+4
    $o=[ordered]@{ lin=$row }
    for($c=1;$c -le $nc;$c++){ $o["c$c"]=$vals[$i,$c] }
    foreach($c in 12,15,16,17,18,19){ $o["f$c"]=$fml[$i,$c] }
    $o['corA']=$ws.Cells.Item($row,1).Interior.Color
    $o['corB']=$ws.Cells.Item($row,2).Interior.Color
    $o['corJ']=$ws.Cells.Item($row,10).Interior.Color
    $o['corAI']=$ws.Cells.Item($row,35).Interior.Color
    $o['corL']=$ws.Cells.Item($row,12).Interior.Color
    $o['corM']=$ws.Cells.Item($row,13).Interior.Color
    $o['corAA']=$ws.Cells.Item($row,27).Interior.Color
    $o['nf10']=$ws.Cells.Item($row,10).NumberFormatLocal
    $o['nf11']=$ws.Cells.Item($row,11).NumberFormatLocal
    $o['nf27']=$ws.Cells.Item($row,27).NumberFormatLocal
    $o['hl35']=$ws.Cells.Item($row,35).Hyperlinks.Count
    $o['hl36']=$ws.Cells.Item($row,36).Hyperlinks.Count
    $o['hlAddr35']=$(if($ws.Cells.Item($row,35).Hyperlinks.Count -gt 0){$ws.Cells.Item($row,35).Hyperlinks.Item(1).Address}else{''})
    $out.Add([pscustomobject]$o) | Out-Null
  }
  $out | Export-Csv "$w\imoveis-dump.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
  "dumped $($out.Count)"
  # legenda cores
  foreach($a in 'G3','H3','J3','L3','M3','O3'){ "$a cor=" + $ws.Range($a).Interior.Color + " txt=" + $ws.Range($a).Value2 }
  "H1 (filtro) etc: I2=" + $ws.Range('I2').Value2 + " | K2=" + $ws.Range('K2').Value2 + " M2=" + $ws.Range('M2').Value2+ " O2=" + $ws.Range('O2').Value2+ " Q2=" + $ws.Range('Q2').Value2+ " S2=" + $ws.Range('S2').Value2+ " V2=" + $ws.Range('V2').Value2
  foreach($n in 2..4){ $ln=''; foreach($c in 8,9,11,13,15,17,19,22){ $ln+= "[" + $ws.Cells.Item($n,$c).Address($false,$false) + "=" + $ws.Cells.Item($n,$c).Formula + "] " }; $ln }

  # outras abas
  foreach($nm in 2,3,4){
    $s=$wb.Worksheets.Item($nm); $ur=$s.UsedRange
    "=== ABA $($s.Name) $($ur.Address())"
    $v=$ur.Value2; $f=$ur.Formula
    $rr=$ur.Rows.Count; $cc=$ur.Columns.Count
    $lim=$(if($nm -eq 4){25}else{$rr})
    for($r=1;$r -le [Math]::Min($rr,$lim);$r++){ $ln=@(); for($c=1;$c -le $cc;$c++){ $cv=$v[$r,$c]; if($cv -ne $null){ $ff=$f[$r,$c]; $ln+= $(if("$ff".StartsWith('=')){"$cv {$ff}"}else{"$cv"}) } else {$ln+=''} }; "$r| " + ($ln -join ' ; ') }
  }
} finally { $wb.Close($false); $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
