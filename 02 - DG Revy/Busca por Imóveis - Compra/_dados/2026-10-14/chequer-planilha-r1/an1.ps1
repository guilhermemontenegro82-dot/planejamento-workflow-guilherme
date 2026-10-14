$ErrorActionPreference='Stop'
$d='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados'
$rod='2026-10-14'
function L($p){ Import-Csv -Delimiter ';' -Encoding UTF8 -Path $p }
$base=@(L "$d\base.csv"); $ant=@(L "$d\$rod\base-anterior.csv"); $col=@(L "$d\$rod\coleta.csv"); $ver=@(L "$d\$rod\verificacao.csv")
"base $($base.Count) ant $($ant.Count) coleta $($col.Count) ver $($ver.Count)"
$bh=@{}; foreach($r in $base){ if($bh.ContainsKey($r.chave)){"DUP base $($r.chave)"}; $bh[$r.chave]=$r }
$ah=@{}; foreach($r in $ant){ $ah[$r.chave]=$r }
"base chaves unicas: $($bh.Count); ant: $($ah.Count)"
# 1
$perd=@($ant | ?{ -not $bh.ContainsKey($_.chave) }); "#1 chaves perdidas: $($perd.Count)"
# 2
$colh=@{}; foreach($r in $col){ if(-not $colh.ContainsKey($r.chave)){$colh[$r.chave]=$r} }
"coleta chaves unicas $($colh.Count); dentro_area dist: " + (($col | group dentro_area | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
$cin=@($colh.Values | ?{ $_.dentro_area -ne 'NAO' }); "coleta dentro (unicas): $($cin.Count)"
$f2=@($cin | ?{ -not $bh.ContainsKey($_.chave) }); "#2 faltando na base: $($f2.Count)"
$f2b=@($cin | ?{ $bh.ContainsKey($_.chave) -and ($bh[$_.chave].status -ne 'ATIVO' -or $bh[$_.chave].ultima_verificacao -ne $rod) }); "#2 status errado: $($f2b.Count)"
$f2b | select -First 5 | %{ "  $($_.chave) status=$($bh[$_.chave].status) uv=$($bh[$_.chave].ultima_verificacao) dentro=$($_.dentro_area)" }
# 3
$nov=@($base | ?{ $_.primeira_captura -eq $rod }); $nnew=@($base | ?{ -not $ah.ContainsKey($_.chave) })
"#3 primeira_captura=rod: $($nov.Count); chaves fora da anterior: $($nnew.Count)"
$dif1=@($nov | ?{ $ah.ContainsKey($_.chave) }); $dif2=@($nnew | ?{ $_.primeira_captura -ne $rod }); "  pc=rod mas na anterior: $($dif1.Count); fora da anterior mas pc!=rod: $($dif2.Count)"
$res=Get-Content "$d\$rod\resumo-rodada.json" -Raw -Encoding UTF8 | ConvertFrom-Json
"  resumo novos=$($res.novos); lista=$($res.listas.novos.Count)"
$lnov=@($res.listas.novos); $sn=@($nov.chave); "  lista resumo vs base diff: " + (@(Compare-Object $lnov $sn).Count)
# status counts
"status base: " + (($base | group status | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
"status anterior: " + (($ant | group status | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
# 4
"verificacao status: " + (($ver | group status_site | %{ "$($_.Name)=$($_.Count)" }) -join ' ')
$e4=0
foreach($v in $ver){
  $b=$bh[$v.chave]
  if($v.status_site -in 'INATIVO','NAO_ENCONTRADO'){
    $okk = ($b.status -eq 'REMOVIDO' -and $b.removido_em -in @($rod) ) -or ($b.status -eq 'REMOVIDO' -and $ah[$v.chave].status -eq 'REMOVIDO')
    if(-not $okk){ $e4++; "  #4 ERRO: $($v.chave) $($v.status_site) -> base status=$($b.status) removido_em=$($b.removido_em)" }
  } else {
    if($b.removido_em -eq $rod){ $e4++; "  #4 ERRO: $($v.chave) $($v.status_site) mas removido hoje" }
  }
}
$remhoje=@($base | ?{ $_.removido_em -eq $rod }); "#4 removido_em=rod: $($remhoje.Count); resumo removidos=$($res.removidos); erros: $e4"
$remnaver=@($remhoje | ?{ $v=$ver | ?{ $_.chave -eq $null }; $true } ) | out-null
$vh=@{}; foreach($v in $ver){$vh[$v.chave]=$v}
$semev=@($remhoje | ?{ -not $vh.ContainsKey($_.chave) -or $vh[$_.chave].status_site -notin 'INATIVO','NAO_ENCONTRADO' }); "  removidos hoje sem evidencia: $($semev.Count)"
# verificacao keys: devem ser as chaves ATIVAS da anterior que nao apareceram na coleta
$esp=@($ant | ?{ $_.status -eq 'ATIVO' -and -not ($colh.ContainsKey($_.chave) -and $colh[$_.chave].dentro_area -ne 'NAO') } | %{$_.chave})
"  esperado a verificar (ativos anterior fora da coleta-dentro): $($esp.Count); verificacao: $($ver.Count); diff: " + @(Compare-Object $esp @($ver.chave)).Count
# 5
$pa=@($base | ?{ $_.preco_alterado_em -eq $rod }); "#5 preco_alterado_em=rod: $($pa.Count) resumo: $($res.preco_alterado)"
foreach($b in $pa){ "  $($b.chave) preco=$($b.preco) ant=$($b.preco_anterior) hist=$($b.historico_precos) | anterior-base preco=$($ah[$b.chave].preco) status=$($b.status)" }
$reativ=@($base | ?{ $_.status -eq 'ATIVO' -and $ah.ContainsKey($_.chave) -and $ah[$_.chave].status -eq 'REMOVIDO' }); "reativados: $($reativ.Count)"
"fora criterios: " + (($base | ?{$_.status -eq 'FORA DOS CRITÉRIOS'} | %{$_.chave}) -join ',')
# manuais
"manuais na base nao vazios: " + @($base | ?{ $_.avaliacao_socios -or $_.observacoes }).Count + "; na anterior: " + @($ant | ?{ $_.avaliacao_socios -or $_.observacoes }).Count
