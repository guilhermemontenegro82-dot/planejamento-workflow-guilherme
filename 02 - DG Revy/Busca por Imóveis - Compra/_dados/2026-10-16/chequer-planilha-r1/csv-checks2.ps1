$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$root\_dados\2026-10-16"; $rod='2026-10-16'
$base=Import-Csv "$root\_dados\base.csv" -Delimiter ';' -Encoding UTF8
$ant=Import-Csv "$d\base-anterior.csv" -Delimiter ';' -Encoding UTF8
$col=Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8
$ver=Import-Csv "$d\verificacao.csv" -Delimiter ';' -Encoding UTF8
$fc=Import-Csv "$d\fora-criterios.csv" -Delimiter ';' -Encoding UTF8
$j=Get-Content "$d\resumo-rodada.json" -Raw -Encoding UTF8|ConvertFrom-Json
$bh=@{}; $base|%{$bh[$_.chave]=$_}; $ah=@{}; $ant|%{$ah[$_.chave]=$_}
$colh=@{}; $col|%{$colh[$_.chave]=$_}
"--3"
$pc=$base|?{$_.primeira_captura -eq $rod}
$nov=$base|?{-not $ah.ContainsKey($_.chave)}
"primeira_captura=rod: $($pc.Count); not in ant: $($nov.Count); mismatch: $(($nov|?{$_.primeira_captura -ne $rod}).Count); pc em ant: $(($pc|?{$ah.ContainsKey($_.chave)}).Count)"
"resumo novos=$($j.novos) lista=$($j.listas.novos.Count)"
"novos nao em lista: $(($nov|?{$j.listas.novos.chave -notcontains $_.chave -and $j.listas.novos -notcontains $_.chave}).Count)"
"--4"
$inat=$ver|?{$_.status_site -in 'INATIVO','NAO_ENCONTRADO'}
"inativos $($inat.Count)"
$b4=$inat|?{ $x=$bh[$_.chave]; -not ($x.status -eq 'REMOVIDO' -and ($x.removido_em -eq $rod -or $ah[$_.chave].status -eq 'REMOVIDO')) }
"falhas inat->removido: $($b4.Count)"
$remR=$base|?{$_.removido_em -eq $rod}
"removido_em=rod: $($remR.Count) ; nao-inativos entre eles: $(($remR|?{$inat.chave -notcontains $_.chave}).Count)"
"resumo removidos=$($j.removidos) lista=$($j.listas.removidos.Count)"
$ver|?{$_.status_site -eq 'ATIVO'}|%{"ver ativo: $($_.chave) -> base $($bh[$_.chave].status) rem=$($bh[$_.chave].removido_em) uv=$($bh[$_.chave].ultima_verificacao)"}
"base REMOVIDO total $(($base|?{$_.status -eq 'REMOVIDO'}).Count); ant REMOVIDO $(($ant|?{$_.status -eq 'REMOVIDO'}).Count)"
$fcb=$fc|?{$bh.ContainsKey($_.chave)}
"fc in base: $($fcb.Count) / $($fc.Count)"
$fcbad=$fcb|?{ $x=$bh[$_.chave]; -not (($x.status -eq 'FORA DOS CRITÉRIOS' -or ($x.status -eq 'REMOVIDO' -and $x.removido_em -ne $rod)) -and $x.ultima_verificacao -eq $rod) }
"fc bad: $($fcbad.Count)"; $fcbad|select -First 8|%{"$($_.chave) $($bh[$_.chave].status) uv=$($bh[$_.chave].ultima_verificacao) rem=$($bh[$_.chave].removido_em)"}
"fc ATIVO na base: $(($fcb|?{$bh[$_.chave].status -eq 'ATIVO'}).Count)"
$colno=$col|?{$_.dentro_area -eq 'NAO' -and $ah.ContainsKey($_.chave)}
"coleta NAO in anterior: $($colno.Count)"
$verAtvForaColeta=$ver|?{$_.status_site -eq 'ATIVO' -and -not $colh.ContainsKey($_.chave)}
"ver ativo fora da coleta: $($verAtvForaColeta.Count)"
$u=@{}; $fcb|%{$u[$_.chave]=1}; $colno|%{$u[$_.chave]=1}; $verAtvForaColeta|%{$u[$_.chave]=1}
"union $($u.Count) ; resumo fora_criterios=$($j.fora_criterios) lista=$($j.listas.fora_criterios.Count)"
$foraB=$base|?{$_.status -eq 'FORA DOS CRITÉRIOS'}
"status FORA na base: $($foraB.Count); com uv!=rod: $(($foraB|?{$_.ultima_verificacao -ne $rod}).Count); fora nao em u: $(($foraB|?{-not $u.ContainsKey($_.chave)}).Count)"
"fc sem estar na base: $(($fc|?{-not $bh.ContainsKey($_.chave)}).Count)"
"reativados lista: " + ($j.listas.reativados -join ',')
$j.listas.reativados|%{ $c=if($_.chave){$_.chave}else{$_}; "  $c ant=$($ah[$c].status) base=$($bh[$c].status) rem=$($bh[$c].removido_em)" }
"--5"
$pa=$j.listas.preco_alterado; "pa count $($pa.Count)"
$pa|select -First 3|%{ $_|ConvertTo-Json -Compress }
"base preco_alterado_em=rod: $(($base|?{$_.preco_alterado_em -eq $rod}).Count)"
$base|?{$_.preco_alterado_em -eq $rod}|%{"$($_.chave) prec=$($_.preco) ant=$($_.preco_anterior) hist=$($_.historico_precos)"}
"--ordem/base stats"
$base|group status,dentro_area|%{"$($_.Name)=$($_.Count)"}

"--union extra"
$ex=$u.Keys|?{ $bh[$_].status -ne 'FORA DOS CRITÉRIOS' }
$ex|%{"$_ status=$($bh[$_].status) rem=$($bh[$_].removido_em) uv=$($bh[$_].ultima_verificacao) ant=$($ah[$_].status) inFc=$(($fcb.chave -contains $_)) dentro=$($bh[$_].dentro_area)"}