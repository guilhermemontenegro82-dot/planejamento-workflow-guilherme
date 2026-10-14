$vals=[IO.File]::ReadAllLines("$PSScriptRoot\planilha-valores.tsv",[Text.Encoding]::UTF8)
$fors=[IO.File]::ReadAllLines("$PSScriptRoot\planilha-formulas.tsv",[Text.Encoding]::UTF8)
$rnd=New-Object Random 1014
$ativos=@(); for($i=4;$i -lt $vals.Count;$i++){ $r=$vals[$i] -split "`t",38; if($r[1] -in 'ATIVO','NOVO'){$ativos+=$i} }
$pick=@(); while($pick.Count -lt 5){ $x=$ativos[$rnd.Next($ativos.Count)]; if($pick -notcontains $x){$pick+=$x} }
# reforço: um CHAVESNAMAO e um QUINTOANDAR
foreach($f in 'CHAVESNAMAO','QUINTOANDAR'){ $c=@($ativos | ?{ ($vals[$_] -split "`t",38)[36] -like "$f*" }); $pick+=$c[$rnd.Next($c.Count)] }
foreach($i in $pick){
  $r=$vals[$i] -split "`t",38; $f=$fors[$i] -split "`t",38
  $m=[regex]::Match($f[34],'^=HYPERLINK\("([^"]*)"'); $u=$m.Groups[1].Value
  $code=& "$env:SystemRoot\System32\curl.exe" -s -o NUL -w "%{http_code}" -L -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/124.0 Safari/537.36" --max-time 40 $u
  "L$($i+1) $($r[36]) $code $u"
}
