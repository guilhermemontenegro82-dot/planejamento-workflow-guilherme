$root='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $rod='2026-10-16'
$base=Import-Csv "$root\_dados\base.csv" -Delimiter ';' -Encoding UTF8
function D($x){ [double]::Parse("$x".Replace(',','.'),[Globalization.CultureInfo]::InvariantCulture) }
function Med($a){ $s=@($a|sort); $n=$s.Count; if($n -eq 0){return $null}; if($n%2){return $s[($n-1)/2]}else{return ($s[$n/2-1]+$s[$n/2])/2} }
$p=$base|?{$_.dentro_area -ne 'NAO'}
$bn={ param($b) if($b -eq 'Ipanema/Arpoador'){'Arpoador (Copacabana)'}else{$b} }
"== bairro x status"
foreach($bn2 in 'Ipanema','Leblon','Arpoador (Copacabana)'){
  $g=$p|?{ (& $bn $_.bairro) -eq $bn2 }
  "$bn2 | ATIVO=$(($g|?{$_.status -eq 'ATIVO'}).Count) NOVOS=$(($g|?{$_.status -eq 'ATIVO' -and $_.primeira_captura -eq $rod}).Count) FORA=$(($g|?{$_.status -eq 'FORA DOS CRITÉRIOS'}).Count) REM=$(($g|?{$_.status -eq 'REMOVIDO'}).Count) TOTAL=$($g.Count)"
}
"outros bairros: " + (($p|?{ (& $bn $_.bairro) -notin 'Ipanema','Leblon','Arpoador (Copacabana)' }).Count)
"== fonte"
foreach($f in 'VIVAREAL','QUINTOANDAR','CHAVESNAMAO'){
  $g=$p|?{$_.fonte -eq $f}
  "$f | ATIVO=$(($g|?{$_.status -eq 'ATIVO'}).Count) NOVOS=$(($g|?{$_.status -eq 'ATIVO' -and $_.primeira_captura -eq $rod}).Count) FORA=$(($g|?{$_.status -eq 'FORA DOS CRITÉRIOS'}).Count) REM=$(($g|?{$_.status -eq 'REMOVIDO'}).Count) TOTAL=$($g.Count)"
}
"== movimentos"
"novos: $(($p|?{$_.primeira_captura -eq $rod}).Count) ; removidos rod (planilha): $(($p|?{$_.removido_em -eq $rod}).Count) ; removidos rod (base): $(($base|?{$_.removido_em -eq $rod}).Count)"
$pa=$p|?{$_.preco_alterado_em -eq $rod}; $paAll=$base|?{$_.preco_alterado_em -eq $rod}
"preco alt rod (planilha): $($pa.Count) caiu=$(($pa|?{(D $_.preco) -lt (D $_.preco_anterior)}).Count) subiu=$(($pa|?{(D $_.preco) -gt (D $_.preco_anterior)}).Count); base: $($paAll.Count)"
$paAll|?{$_.dentro_area -eq 'NAO'}|%{"  fora da planilha: $($_.chave) dentro=$($_.dentro_area) status=$($_.status)"}
$base|?{$_.removido_em -eq $rod -and $_.dentro_area -eq 'NAO'}|%{"  removido fora da planilha: $($_.chave)"}
"ATIVO total=$(($p|?{$_.status -eq 'ATIVO'}).Count) SIM=$(($p|?{$_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM'}).Count) LIMITE=$(($p|?{$_.status -eq 'ATIVO' -and $_.dentro_area -eq 'LIMITE'}).Count) AC=$(($p|?{$_.status -eq 'ATIVO' -and $_.dentro_area -eq 'A CONFIRMAR'}).Count)"
"duplicatas (planilha): $(($p|?{$_.duplicata_grupo -ne ''}).Count) ; (base): $(($base|?{$_.duplicata_grupo -ne ''}).Count)"
"== R\$/m2 por bairro (ATIVO, SIM)"
$a=$p|?{$_.status -eq 'ATIVO' -and $_.dentro_area -eq 'SIM'}
foreach($bn2 in 'Ipanema','Leblon','Arpoador (Copacabana)','TODOS'){
  $g= if($bn2 -eq 'TODOS'){$a}else{$a|?{ (& $bn $_.bairro) -eq $bn2 }}
  $m=$g|%{ (D $_.preco)/(D $_.area_util) }
  $pr=$g|%{ D $_.preco }; $ar=$g|%{ D $_.area_util }
  "$bn2 | n=$($g.Count) min=$(($m|measure -Minimum).Minimum) med=$(Med $m) max=$(($m|measure -Maximum).Maximum) precoMed=$(Med $pr) areaMed=$(Med $ar)"
}
"== 10 menores"
$a|sort { (D $_.preco)/(D $_.area_util) }|select -First 10|%{ "$($_.chave) $($_.rua) $($_.numero) $($_.preco) $($_.area_util) " + [math]::Round((D $_.preco)/(D $_.area_util),2) }
"== manuais"
"base avaliacao nao vazia: $(($base|?{$_.avaliacao_socios -ne ''}).Count) ; obs nao vazia: $(($base|?{$_.observacoes -ne ''}).Count)"
$ant=Import-Csv "$root\_dados\2026-10-16\base-anterior.csv" -Delimiter ';' -Encoding UTF8
"ant avaliacao nao vazia: $(($ant|?{$_.avaliacao_socios -ne ''}).Count) ; obs: $(($ant|?{$_.observacoes -ne ''}).Count)"
Get-Content "$root\_dados\2026-10-16\manuais-backup-2026-10-16.csv" -ErrorAction SilentlyContinue | Select -First 3
Get-ChildItem "$root\Planilha de Apartamentos Pesquisados" | select Name,Length,LastWriteTime | ft -AutoSize | Out-String -Width 200
