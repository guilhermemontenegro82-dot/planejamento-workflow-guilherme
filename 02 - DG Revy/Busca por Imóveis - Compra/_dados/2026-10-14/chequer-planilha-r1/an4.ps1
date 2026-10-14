$d='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados'; $w="$d\2026-10-14\chequer-planilha-r1"; $rod='2026-10-14'
$base=@(Import-Csv -Delimiter ';' -Encoding UTF8 -Path "$d\base.csv"); $bh=@{}; foreach($r in $base){$bh[$r.chave]=$r}
$vals=[IO.File]::ReadAllLines("$w\planilha-valores.tsv",[Text.Encoding]::UTF8)
$c2=[IO.File]::ReadAllLines("$w\planilha-cores2.tsv",[Text.Encoding]::UTF8)
$res=@{}; $err=@(); $novoCh=@()
for($i=4;$i -lt $vals.Count;$i++){
  $r=$vals[$i] -split "`t",38; $c=$c2[$i-4] -split "`t"; $b=$bh[$r[36]]
  $yel = ($c[1] -eq '10284031')
  $isLim = ($b.dentro_area -in 'LIMITE','A CONFIRMAR')
  if($yel -ne $isLim){ $err+="L$($i+1) $($r[36]) area=$($b.dentro_area) amarelo=$yel (cor $($c[1]))" }
  if($r[1] -eq 'NOVO'){ $novoCh+=$r[36] }
  if($b.preco_alterado_em -eq $rod){ $res[$r[36]]="J cor=$($c[2]) bold=$($c[3])" }
}
"erros de amarelo: $($err.Count)"; $err | select -First 10
"novos (STATUS=NOVO) = base primeira_captura=rod? diff: " + @(Compare-Object $novoCh @($base | ?{$_.primeira_captura -eq $rod} | %{$_.chave})).Count
"preco alterado (vermelho 192 0 0 = 192):"; $res.GetEnumerator() | %{ "$($_.Name) $($_.Value)" }
# RESUMO recontagem
$bairro=@{}; foreach($b in $base){ $bn= $b.bairro -replace '^Ipanema/Arpoador$','Arpoador (Copacabana)'; $k="$bn|$($b.status)"; if(-not $bairro.ContainsKey($k)){$bairro[$k]=0}; $bairro[$k]++ }
$bairro.GetEnumerator() | sort Name | %{ "$($_.Name)=$($_.Value)" }
$nv=@{}; foreach($b in $base | ?{$_.primeira_captura -eq $rod}){ $bn= $b.bairro -replace '^Ipanema/Arpoador$','Arpoador (Copacabana)'; if(-not $nv.ContainsKey($bn)){$nv[$bn]=0}; $nv[$bn]++ }
"novos por bairro: " + (($nv.GetEnumerator() | %{ "$($_.Name)=$($_.Value)" }) -join ' ')
"por fonte|status: " + (($base | group fonte,status | %{ "$($_.Name)=$($_.Count)" }) -join ' ; ')
"novos por fonte: " + (($base | ?{$_.primeira_captura -eq $rod} | group fonte | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
# medianas R$/m2 ATIVO area SIM
function med($a){ $s=@($a | sort); $n=$s.Count; if($n%2){$s[($n-1)/2]}else{($s[$n/2-1]+$s[$n/2])/2} }
foreach($bn in 'Ipanema','Leblon','Arpoador (Copacabana)'){
  $g=@($base | ?{ $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM' -and (($_.bairro -replace '^Ipanema/Arpoador$','Arpoador (Copacabana)') -eq $bn) -and $_.preco -and $_.area_util -and [double]$_.area_util -gt 0 } | %{ [double]$_.preco/[double]$_.area_util })
  "$bn n=$($g.Count) min=$(($g|measure -Minimum).Minimum) med=$(med $g) max=$(($g|measure -Maximum).Maximum)"
}
$g=@($base | ?{ $_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM' -and $_.preco -and $_.area_util -and [double]$_.area_util -gt 0 } | %{ [double]$_.preco/[double]$_.area_util }); "TODOS n=$($g.Count) med=$(med $g)"
"ATIVO area: " + (($base | ?{$_.status -eq 'ATIVO'} | group dentro_area | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
"duplicatas (duplicata_grupo nao vazio): " + @($base | ?{ $_.duplicata_grupo }).Count
