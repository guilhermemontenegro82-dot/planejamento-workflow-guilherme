$ErrorActionPreference='Stop'
$raiz='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$xlsx="$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx"
$out="$raiz\_dados\2026-10-14\chequer-planilha-r1"
$xl=New-Object -ComObject Excel.Application
$xl.Visible=$false; $xl.DisplayAlerts=$false
$wb=$null
try{
$wb=$xl.Workbooks.Open($xlsx,0,$true)
$ws=$wb.Worksheets.Item('IMÓVEIS')
$nr=956; $nc=38
$rng=$ws.Range($ws.Cells.Item(1,1),$ws.Cells.Item($nr,$nc))
$v=$rng.Value2
$f=$rng.Formula
$t=$ws.Range($ws.Cells.Item(1,1),$ws.Cells.Item($nr,$nc)).Text  # may be null for large
$sb=New-Object System.Text.StringBuilder
$sf=New-Object System.Text.StringBuilder
for($r=1;$r -le $nr;$r++){
  $a=@();$b=@()
  for($c=1;$c -le $nc;$c++){
    $x=$v[$r,$c]; if($x -eq $null){$x=''}
    if($x -is [double]){$x=$x.ToString([Globalization.CultureInfo]::InvariantCulture)}
    $a+=([string]$x -replace "[\t\r\n]",' ')
    $y=[string]$f[$r,$c]
    $b+=($y -replace "[\t\r\n]",' ')
  }
  [void]$sb.AppendLine(($a -join "`t")); [void]$sf.AppendLine(($b -join "`t"))
}
[IO.File]::WriteAllText("$out\planilha-valores.tsv",$sb.ToString(),(New-Object Text.UTF8Encoding($true)))
[IO.File]::WriteAllText("$out\planilha-formulas.tsv",$sf.ToString(),(New-Object Text.UTF8Encoding($true)))
# cores: coluna A,B,E,J,S por linha; hyperlinks
$sc=New-Object System.Text.StringBuilder
[void]$sc.AppendLine("linha`tcorA`tcorB`tcorE`tcorJ`tcorL`tcorAI`tnumfmtJ`tnumfmtK`tnumfmtL`tlink_hl")
for($r=5;$r -le $nr;$r++){
  $hl=$ws.Cells.Item($r,35).Hyperlinks.Count
  [void]$sc.AppendLine(("{0}`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}`t{7}`t{8}`t{9}`t{10}" -f $r,$ws.Cells.Item($r,1).Interior.Color,$ws.Cells.Item($r,2).Interior.Color,$ws.Cells.Item($r,5).Interior.Color,$ws.Cells.Item($r,10).Interior.Color,$ws.Cells.Item($r,12).Interior.Color,$ws.Cells.Item($r,35).Interior.Color,$ws.Cells.Item($r,10).NumberFormat,$ws.Cells.Item($r,11).NumberFormat,$ws.Cells.Item($r,12).NumberFormat,$hl))
}
[IO.File]::WriteAllText("$out\planilha-cores.tsv",$sc.ToString(),(New-Object Text.UTF8Encoding($true)))
# outras abas
foreach($n in 'RESUMO','HISTÓRICO RODADAS','CRITÉRIOS'){
 $w=$wb.Worksheets.Item($n); $ur=$w.UsedRange; $o=New-Object System.Text.StringBuilder
 for($r=1;$r -le $ur.Rows.Count;$r++){ $a=@(); for($c=1;$c -le $ur.Columns.Count;$c++){ $a+=[string]$w.Cells.Item($r,$c).Value2 }; [void]$o.AppendLine(($a -join "`t")) }
 [IO.File]::WriteAllText("$out\aba-$($n -replace '[^A-Za-z]','_').tsv",$o.ToString(),(New-Object Text.UTF8Encoding($true)))
}
} finally { if($wb){$wb.Close($false)}; $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }
"ok"
