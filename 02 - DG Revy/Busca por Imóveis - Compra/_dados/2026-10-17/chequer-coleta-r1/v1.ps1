$ErrorActionPreference='Stop'
$r='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$r\_dados\2026-10-17"
$inv=[Globalization.CultureInfo]::InvariantCulture
$c=Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8
"coleta linhas: $($c.Count)"
$crit=Get-Content "$r\Sites e critérios para Busca\criterios.json" -Raw -Encoding UTF8 | ConvertFrom-Json
function N($s){ if([string]::IsNullOrWhiteSpace($s)){return $null}; [double]::Parse($s,$inv) }
$bad=@()
foreach($x in $c){
  $p=N $x.preco; $a=N $x.area_util; $co=N $x.condominio_mes
  $why=@()
  if($p -eq $null -or $p -lt $crit.preco_min -or $p -gt $crit.preco_max){$why+="preco $($x.preco)"}
  if($a -eq $null -or $a -lt $crit.area_util_min -or $a -gt $crit.area_util_max){$why+="area $($x.area_util)"}
  if($crit.tipos_incluidos -notcontains $x.tipo){$why+="tipo $($x.tipo)"}
  if($co -ne $null -and $co -gt 1 -and $crit.condominio_min -gt 0 -and $co -lt $crit.condominio_min){$why+="cond $co"}
  if($x.status_site -ne 'ATIVO'){$why+="status $($x.status_site)"}
  if($why.Count){$bad+="$($x.chave): $($why -join ', ')"}
}
"FORA DOS CRITERIOS em coleta.csv: $($bad.Count)"; $bad | Select -First 10
"chaves unicas: " + ($c.chave | Select -Unique).Count
# decimal com virgula?
$vir=@($c | ?{ $_.preco -match ',' -or $_.area_util -match ',' -or $_.lat -match ',' -or $_.lon -match ',' -or $_.condominio_mes -match ',' -or $_.iptu_mes -match ','}); "linhas com virgula decimal: $($vir.Count)"
# datas ISO
$bd=@($c | ?{ ($_.publicado_em -and $_.publicado_em -notmatch '^\d{4}-\d{2}-\d{2}') -or ($_.atualizado_em -and $_.atualizado_em -notmatch '^\d{4}-\d{2}-\d{2}') -or ($_.capturado_em -notmatch '^\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}')}); "datas nao ISO: $($bd.Count)"; $bd | Select -First 3 | %{ "$($_.chave) pub=$($_.publicado_em) atu=$($_.atualizado_em) cap=$($_.capturado_em)" }
# fora-criterios vs coleta
$f=Import-Csv "$d\fora-criterios.csv" -Delimiter ';' -Encoding UTF8
"fora-criterios linhas: $($f.Count)"
$set=@{}; foreach($x in $c){$set[$x.chave]=1}
$both=@($f | ?{ $set.ContainsKey($_.chave) }); "chaves em ambos: $($both.Count)"
# motivo coerencia
$inc=0
foreach($x in $f){
  $p=N $x.preco; $a=N $x.area_util; $co=N $x.condominio_mes
  $ok=$false
  $m=$x.motivo
  if($m -match 'pre[çc]o'){ if($p -lt $crit.preco_min -or $p -gt $crit.preco_max){$ok=$true} }
  elseif($m -match '[áa]rea'){ if($a -lt $crit.area_util_min -or $a -gt $crit.area_util_max){$ok=$true} }
  elseif($m -match 'condom'){ if($co -ne $null -and $co -gt 1 -and $co -lt $crit.condominio_min){$ok=$true} }
  elseif($m -match 'tipo'){ $ok=$true }
  else { $ok=$null }
  if($ok -ne $true){ $inc++; if($inc -le 10){ "INCOERENTE: $($x.chave) | $m | $($x.preco) | $($x.area_util) | $($x.condominio_mes)" } }
}
"motivos incoerentes: $inc"
$f | Group-Object { ($_.motivo -replace '\d+','#') } | Sort Count -Desc | Select -First 10 | %{ "$($_.Count) x $($_.Name)" }
# contagem por fonte e dentro_area
$c | Group fonte | %{ "$($_.Name): $($_.Count)" }
$c | Group dentro_area | %{ "$($_.Name): $($_.Count)" }
$ac=($c|?{$_.dentro_area -in 'SIM','LIMITE','A CONFIRMAR'}); "para planilha: $($ac.Count)"
"A CONFIRMAR % das aceitas p/ planilha: " + (100*($c|?{$_.dentro_area -eq 'A CONFIRMAR'}).Count/$ac.Count)
"LIMITE %: " + (100*($c|?{$_.dentro_area -eq 'LIMITE'}).Count/$ac.Count)
"A CONFIRMAR % de todas: " + (100*($c|?{$_.dentro_area -eq 'A CONFIRMAR'}).Count/$c.Count)
# brutos
foreach($s in 'vivareal','quintoandar','chavesnamao'){ $b=Import-Csv "$d\bruto-$s.csv" -Delimiter ';' -Encoding UTF8; "bruto-$s linhas $($b.Count) status!=ATIVO: $(@($b|?{$_.status_site -ne 'ATIVO'}).Count) chaves unicas $(($b.chave|select -Unique).Count)" }
