$inv=[Globalization.CultureInfo]::InvariantCulture
$vals=[IO.File]::ReadAllLines("$PSScriptRoot\planilha-valores.tsv",[Text.Encoding]::UTF8)
$bo=@{'Ipanema'=0;'Leblon'=1;'Arpoador (Copacabana)'=2}
$prev=$null;$qb=0;$qm=0;$nseq=0;$grp=''
for($i=4;$i -lt $vals.Count;$i++){
  $r=$vals[$i] -split "`t",38
  if([int]$r[0] -ne ($i-3)){$nseq++}
  $g= if($r[1] -in 'ATIVO','NOVO'){'A'}elseif($r[1] -like 'FORA*'){'F'}else{'R'}
  $m= if($r[11] -ne ''){[double]::Parse($r[11],$inv)}else{[double]::MaxValue}
  if($prev -and $prev.g -eq $g){ if($bo[$r[4]] -lt $bo[$prev.b]){$qb++; if($qb -le 3){"quebra bairro L$($i+1) $g $($prev.b)->$($r[4])"}} elseif($bo[$r[4]] -eq $bo[$prev.b] -and $m -lt $prev.m -1e-6){$qm++; if($qm -le 5){"quebra m2 L$($i+1) $g $($prev.m)->$m"}} }
  $prev=@{g=$g;b=$r[4];m=$m}
}
"Nº fora de sequência: $nseq ; quebras de bairro: $qb ; quebras de R$/m2: $qm"
