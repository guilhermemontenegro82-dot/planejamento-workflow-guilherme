$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$root\_dados\2026-10-16"; $w="$d\chequer-planilha-r1"; $rod='2026-10-16'
$base=Import-Csv "$root\_dados\base.csv" -Delimiter ';' -Encoding UTF8
$dump=Import-Csv "$w\imoveis-dump.csv" -Delimiter ';' -Encoding UTF8
$bh=@{}; $base|%{$bh[$_.chave]=$_}
$inP=$base|?{$_.dentro_area -ne 'NAO'}
"planilha linhas=$($dump.Count) ; base dentro<>NAO=$($inP.Count)"
$dh=@{}; $dump|%{ $dh[$_.c37]=$_ }
"chaves unicas na planilha: $($dh.Count)"
"planilha chave nao na base: $(($dump|?{-not $bh.ContainsKey($_.c37)}).Count)"
"base dentro nao na planilha: $(($inP|?{-not $dh.ContainsKey($_.chave)}).Count)"
"planilha com dentro NAO: $(($dump|?{$bh.ContainsKey($_.c37) -and $bh[$_.c37].dentro_area -eq 'NAO'}).Count)"
function N($s){ if($s -eq $null -or "$s" -eq ''){return $null}; return [double]::Parse(("$s" -replace ',','.'),[Globalization.CultureInfo]::InvariantCulture) }
function Dt($n){ if("$n" -eq ''){return ''}; return ([datetime]'1899-12-30').AddDays([double]::Parse("$n",[Globalization.CultureInfo]::InvariantCulture)).ToString('yyyy-MM-dd') }
$diff=New-Object System.Collections.ArrayList
$cnt=0
foreach($x in $dump){
  $b=$bh[$x.c37]; if(-not $b){continue}
  $cnt++
  # numericos
  foreach($pair in @(@('c10','preco'),@('c11','area_util'),@('c13','condominio_mes'),@('c14','iptu_mes'))){
    $pv=N $x.($pair[0]); $bv=N $b.($pair[1])
    if($pair[1] -eq 'condominio_mes' -or $pair[1] -eq 'iptu_mes'){ if($bv -eq $null){$bv=$null} }
    if(($pv -eq $null) -ne ($bv -eq $null) -or ($pv -ne $null -and [math]::Abs($pv-$bv) -gt 0.001)){ [void]$diff.Add("$($x.lin) $($x.c37) $($pair[1]): plan=<$($x.($pair[0]))> base=<$($b.($pair[1]))>") }
  }
  if($x.c5 -ne $b.bairro){ [void]$diff.Add("$($x.lin) $($x.c37) bairro: plan=<$($x.c5)> base=<$($b.bairro)>") }
  if($x.c2 -ne $b.status){ [void]$diff.Add("$($x.lin) $($x.c37) status: plan=<$($x.c2)> base=<$($b.status)>") }
  if($x.c3 -ne $b.dentro_area){ [void]$diff.Add("$($x.lin) $($x.c37) area: plan=<$($x.c3)> base=<$($b.dentro_area)>") }
  $cap=Dt $x.c27; if($cap -ne $b.primeira_captura){ [void]$diff.Add("$($x.lin) $($x.c37) 1captura: plan=<$cap> base=<$($b.primeira_captura)>") }
  $uv=Dt $x.c28; if($uv -ne $b.ultima_verificacao){ [void]$diff.Add("$($x.lin) $($x.c37) ultverif: plan=<$uv> base=<$($b.ultima_verificacao)>") }
  $re=Dt $x.c31; if($re -ne $b.removido_em){ [void]$diff.Add("$($x.lin) $($x.c37) removido_em: plan=<$re> base=<$($b.removido_em)>") }
  $pa=Dt $x.c30; if($pa -ne $b.preco_alterado_em){ [void]$diff.Add("$($x.lin) $($x.c37) preco_alt_em: plan=<$pa> base=<$($b.preco_alterado_em)>") }
  $pan=N $x.c29; $pab=N $b.preco_anterior; if(($pan -eq $null) -ne ($pab -eq $null) -or ($pan -ne $null -and $pan -ne $pab)){ [void]$diff.Add("$($x.lin) $($x.c37) preco_ant: plan=<$($x.c29)> base=<$($b.preco_anterior)>") }
  # link
  $lk=$x.c35; if($lk -ne $b.link){ [void]$diff.Add("$($x.lin) $($x.c37) link: plan=<$lk> base=<$($b.link)>") }
  # endereco
  $end=$x.c6; $rua=$b.rua; if($rua -and $end -notlike "*$($rua.Replace('[','`['))*"){ [void]$diff.Add("$($x.lin) $($x.c37) endereco: plan=<$end> rua base=<$rua>") }
  # quartos etc
  foreach($pair in @(@('c20','quartos'),@('c21','banheiros'),@('c22','vagas'))){
    $pv=N $x.($pair[0]); $bv=N $b.($pair[1])
    if(($pv -eq $null) -ne ($bv -eq $null) -or ($pv -ne $null -and $pv -ne $bv)){ [void]$diff.Add("$($x.lin) $($x.c37) $($pair[1]): plan=<$($x.($pair[0]))> base=<$($b.($pair[1]))>") }
  }
  # manuais
  if("$($x.c33)" -ne "$($b.avaliacao_socios)"){ [void]$diff.Add("$($x.lin) $($x.c37) avaliacao: plan=<$($x.c33)> base=<$($b.avaliacao_socios)>") }
  if("$($x.c34)" -ne "$($b.observacoes)"){ [void]$diff.Add("$($x.lin) $($x.c37) obs: plan=<$($x.c34)> base=<$($b.observacoes)>") }
}
"comparadas $cnt ; diferencas $($diff.Count)"
$diff|select -First 40
$diff | Set-Content "$w\diferencas-planilha-base.txt" -Encoding UTF8
"--- ordem"
$ord=@{'ATIVO'=1;'FORA DOS CRITÉRIOS'=2;'REMOVIDO'=3}
$prev=0; $viol=0; foreach($x in $dump){ $o=$ord[$x.c2]; if($o -lt $prev){$viol++; if($viol -le 5){"violacao ordem linha $($x.lin) status $($x.c2)"}}; $prev=[Math]::Max($prev,$o) }
"violacoes ordem: $viol"
$dump|group c2|%{"status $($_.Name)=$($_.Count)"}
"--- Formulas HasFormula"
foreach($c in 12,15,19,16,17,18){ $n=($dump|?{ $_."f$c" -like '=*' }).Count; "col $c formulas: $n / $($dump.Count)" }
$dump[0..2]|%{ "ex lin $($_.lin): L=$($_.f12) | O=$($_.f15) | P=$($_.f16) | Q=$($_.f17) | R=$($_.f18) | S=$($_.f19)" }
$dump|?{ $_.f12 -notlike '=*' }|select -First 5|%{ "L sem formula lin $($_.lin) val=$($_.c12) preco=$($_.c10) status=$($_.c2)" }
