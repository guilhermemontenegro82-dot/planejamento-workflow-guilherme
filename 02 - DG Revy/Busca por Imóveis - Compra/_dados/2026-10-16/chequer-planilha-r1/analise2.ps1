$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$root\_dados\2026-10-16"; $w="$d\chequer-planilha-r1"; $rod='2026-10-16'
$base=Import-Csv "$root\_dados\base.csv" -Delimiter ';' -Encoding UTF8
$dump=Import-Csv "$w\imoveis-dump.csv" -Delimiter ';' -Encoding UTF8
$lk=Import-Csv "$w\links-dump.csv" -Delimiter ';' -Encoding UTF8
$bh=@{}; $base|%{$bh[$_.chave]=$_}
$lh=@{}; $lk|%{$lh[[int]$_.lin]=$_}
function N($s){ if($s -eq $null -or "$s" -eq ''){return $null}; return [double]::Parse(("$s" -replace ',','.'),[Globalization.CultureInfo]::InvariantCulture) }
function Dt($n){ if("$n" -eq ''){return ''}; return ([datetime]'1899-12-30').AddDays([double]::Parse("$n",[Globalization.CultureInfo]::InvariantCulture)).ToString('yyyy-MM-dd') }
function Hex($c){ $c=[int]$c; '{0:X2}{1:X2}{2:X2}' -f ($c -band 255),(($c -shr 8) -band 255),(($c -shr 16) -band 255) }
$diff=New-Object System.Collections.ArrayList
$mapB=@{'Ipanema/Arpoador'='Arpoador (Copacabana)'}
foreach($x in $dump){
  $b=$bh[$x.c37]
  $bairroEsp= if($mapB.ContainsKey($b.bairro)){$mapB[$b.bairro]}else{$b.bairro}
  if($x.c5 -ne $bairroEsp){ [void]$diff.Add("$($x.lin) $($x.c37) bairro plan=<$($x.c5)> esp=<$bairroEsp>") }
  $stEsp= if($b.status -eq 'ATIVO' -and $b.primeira_captura -eq $rod){'NOVO'}else{$b.status}
  if($x.c2 -ne $stEsp){ [void]$diff.Add("$($x.lin) $($x.c37) status plan=<$($x.c2)> esp=<$stEsp>") }
  # links
  $lr=$lh[[int]$x.lin]; $m=[regex]::Match($lr.ai, '^=HYPERLINK\("([^"]*)"')
  $url=$m.Groups[1].Value
  if($url -ne $b.link){ [void]$diff.Add("$($x.lin) $($x.c37) link plan=<$url> base=<$($b.link)>") }
  # link zap
  if($b.link_alt){ $m2=[regex]::Match($lr.aj, '^=HYPERLINK\("([^"]*)"'); if($m2.Groups[1].Value -ne $b.link_alt){ [void]$diff.Add("$($x.lin) $($x.c37) link_alt plan=<$($m2.Groups[1].Value)> base=<$($b.link_alt)>") } }
  # formulas
  $J=N $x.c10; $K=N $x.c11; $M=N $x.c13; $Nn=N $x.c14
  $Lv=N $x.c12; $Ov=N $x.c15
  if($J -ne $null -and $K -ne $null -and $K -gt 0){ if($Lv -eq $null -or [math]::Abs($Lv-$J/$K) -gt 0.01){ [void]$diff.Add("$($x.lin) $($x.c37) L=<$($x.c12)> esp=$($J/$K)") } } else { if($Lv -ne $null){ [void]$diff.Add("$($x.lin) L deveria ser vazio: <$($x.c12)>") } }
  $som=0; $cn=0; if($M -ne $null){$som+=$M;$cn++}; if($Nn -ne $null){$som+=$Nn;$cn++}
  if($cn -eq 0){ if($Ov -ne $null){ [void]$diff.Add("$($x.lin) O deveria ser vazio <$($x.c15)>") } } elseif($Ov -eq $null -or [math]::Abs($Ov-$som) -gt 0.01){ [void]$diff.Add("$($x.lin) $($x.c37) O=<$($x.c15)> esp=$som") }
  # S
  $sEsp= if($J -ne $null -and $K -ne $null -and $Lv -ne $null){[string][char]10003}else{''}
  if($x.c19 -ne $sEsp){ [void]$diff.Add("$($x.lin) $($x.c37) S=<$($x.c19)> esp=<$sEsp>") }
  # faixas
  $pf=$x.c16; $qf=$x.c17; $rf=$x.c18
  # P: R$/m2 bucket
}
"diferencas v2: $($diff.Count)"; $diff|select -First 30
$diff|Set-Content "$w\diferencas-v2.txt" -Encoding UTF8
"--- ordem"
$ord=@{'NOVO'=1;'ATIVO'=1;'FORA DOS CRITÉRIOS'=2;'REMOVIDO'=3}
$prev=0; $viol=0; foreach($x in $dump){ $o=$ord[$x.c2]; if($o -lt $prev){$viol++; if($viol -le 5){"violacao ordem linha $($x.lin) status $($x.c2)"}}; $prev=[Math]::Max($prev,$o) }
"violacoes ordem: $viol"
"--- cores (corA/corB/corJ hex por status)"
$dump|group c2,corA,corB|%{ $p=$_.Name -split ', '; "$($p[0]) | A=$(Hex $p[1]) B=$(Hex $p[2]) : $($_.Count)" }
"-- corJ por status"; $dump|group c2,corJ|%{ $p=$_.Name -split ', '; "$($p[0]) | J=$(Hex $p[1]) : $($_.Count)" }
"-- C (area) x cor A para ATIVO"; $dump|?{$_.c2 -in 'ATIVO','NOVO'}|group c3,corA|%{ $p=$_.Name -split ', '; "area=$($p[0]) A=$(Hex $p[1]) : $($_.Count)" }
"-- corAA (1a captura) por status"; $dump|group c2,corAA|%{ $p=$_.Name -split ', '; "$($p[0]) AA=$(Hex $p[1]) : $($_.Count)" }
"-- corL/corM (preco)"; $dump|?{$_.corL -ne $_.corA}|group corL|%{"L=$(Hex $_.Name): $($_.Count)"}
$dump|?{$_.corM -ne $_.corA}|group corM|%{"M=$(Hex $_.Name): $($_.Count)"}
"-- numberformat"; $dump|group nf10|%{"J nf=<$($_.Name)>: $($_.Count)"}; $dump|group nf11|%{"K nf=<$($_.Name)>: $($_.Count)"}; $dump|group nf27|%{"AA nf=<$($_.Name)>: $($_.Count)"}
"-- tipos de valor em J/K (texto?)"; "J nao numerico: " + (($dump|?{ $_.c10 -ne '' -and $null -eq (N $_.c10)}).Count) + " ; K vazio: " + (($dump|?{$_.c11 -eq ''}).Count) + " ; J vazio: " + (($dump|?{$_.c10 -eq ''}).Count)
