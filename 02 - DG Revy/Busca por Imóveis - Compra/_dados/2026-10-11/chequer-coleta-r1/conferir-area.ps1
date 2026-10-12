# conferir-area.ps1 - chequer de coleta r1, itens 6 e 7: recalcula dentro_area pelo modulo area.ps1 para TODAS as linhas
# de coleta.csv e detalha as amostras sorteadas (5 SIM, 4 NAO). Nao grava nada fora da pasta do chequer
# (o geocache so e consultado: linhas sem coordenada ja foram geocodificadas pelo consolidador; hash conferido antes/depois).
$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$work = $PSScriptRoot
$dados = Split-Path -Parent $work
$raiz = Split-Path -Parent (Split-Path -Parent $dados)
$geocache = Join-Path $raiz '_dados\geocache.csv'
$hashAntes = if (Test-Path $geocache) { (Get-FileHash -Algorithm SHA256 -Path $geocache).Hash } else { '(sem geocache)' }
$linhasGeocacheAntes = if (Test-Path $geocache) { @(Import-Csv -Path $geocache -Delimiter ';' -Encoding UTF8).Count } else { 0 }

. (Join-Path $raiz 'Skills\scripts\area.ps1')
Import-Poligonos -Pasta (Join-Path $raiz 'Áreas de interesse\poligonos') | Out-Null

$col = @(Import-Csv -Path (Join-Path $dados 'coleta.csv') -Delimiter ';' -Encoding UTF8)
$amostras = @(Import-Csv -Path (Join-Path $work 'amostras.csv') -Delimiter ';' -Encoding UTF8)
$relogio = [System.Diagnostics.Stopwatch]::StartNew()

function Detalhar($r) {
  $lista = if ([string]$r.rua -ne '') { Test-RuaNaLista -Rua ([string]$r.rua) -Numero ([string]$r.numero) } else { $null }
  $sit = if ($null -ne $lista) { $lista.situacao } else { 'sem rua' }
  $mot = if ($null -ne $lista) { $lista.motivo } else { 'sem rua' }
  $linhaRuas = if ($null -ne $lista -and $null -ne $lista.linha) { "$($lista.linha.rua) [$($lista.linha.faixa) $($lista.linha.lado)] $($lista.linha.situacao_texto)" } else { '-' }
  $res = Resolve-DentroArea -Lat ([string]$r.lat) -Lon ([string]$r.lon) -PrecisaoCoord ([string]$r.precisao_coord) -Rua ([string]$r.rua) -Numero ([string]$r.numero) -BairroSite ([string]$r.bairro_site)
  return [pscustomobject]@{ chave = $r.chave; rua = $r.rua; numero = $r.numero; bairro_site = $r.bairro_site; precisao = $r.precisao_coord; lat = $r.lat; lon = $r.lon
    lista_situacao = $sit; lista_motivo = $mot; lista_linha = $linhaRuas
    csv_dentro = $r.dentro_area; csv_motivo = $r.motivo_area; csv_poligono = $r.poligono
    modulo_dentro = $res.dentro_area; modulo_motivo = $res.motivo_area; modulo_poligono = $res.poligono; modulo_dist_m = $(if ($null -ne $res.distancia_m) { [Math]::Round([double]$res.distancia_m) } else { '' }); modulo_passo = $res.passo
    igual = ($res.dentro_area -eq $r.dentro_area) }
}

Write-Output "=== ITEM 6: 5 linhas SIM sorteadas ==="
$det6 = @($amostras | Where-Object { $_.item -eq '6' } | ForEach-Object { Detalhar $_ })
$det6 | ForEach-Object { Write-Output ("  {0} | {1}, {2} ({3}) | {4} ({5},{6}) | lista: {7} -> {8} [{9}] | CSV: {10} '{11}' | modulo: {12} '{13}' dist {14} m passo {15} | igual={16}" -f $_.chave, $_.rua, $_.numero, $_.bairro_site, $_.precisao, $_.lat, $_.lon, $_.lista_situacao, $_.lista_motivo, $_.lista_linha, $_.csv_dentro, $_.csv_motivo, $_.modulo_dentro, $_.modulo_motivo, $_.modulo_dist_m, $_.modulo_passo, $_.igual) }
Write-Output ""
Write-Output "=== ITEM 7: 4 linhas NAO sorteadas ==="
$det7 = @($amostras | Where-Object { $_.item -eq '7' } | ForEach-Object { Detalhar $_ })
$det7 | ForEach-Object { Write-Output ("  {0} | {1}, {2} ({3}) | {4} ({5},{6}) | lista: {7} -> {8} [{9}] | CSV: {10} '{11}' | modulo: {12} '{13}' dist {14} m passo {15} | igual={16}" -f $_.chave, $_.rua, $_.numero, $_.bairro_site, $_.precisao, $_.lat, $_.lon, $_.lista_situacao, $_.lista_motivo, $_.lista_linha, $_.csv_dentro, $_.csv_motivo, $_.modulo_dentro, $_.modulo_motivo, $_.modulo_dist_m, $_.modulo_passo, $_.igual) }
($det6 + $det7) | Export-Csv -Path (Join-Path $work 'area-amostras.csv') -Delimiter ';' -NoTypeInformation -Encoding UTF8

Write-Output ""
Write-Output "=== Recalculo completo: Resolve-DentroArea em todas as linhas de coleta.csv ==="
$dif = New-Object System.Collections.Generic.List[object]
$n = 0; $iguais = 0; $porSituacaoNao = @{}; $excluidas = @{}; $incluidaSemCoordNao = 0
foreach ($r in $col) {
  $n++
  if ($n % 1000 -eq 0) { Write-Output ("  {0} de {1} ({2:n0} s)" -f $n, $col.Count, $relogio.Elapsed.TotalSeconds) }
  $res = Resolve-DentroArea -Lat ([string]$r.lat) -Lon ([string]$r.lon) -PrecisaoCoord ([string]$r.precisao_coord) -Rua ([string]$r.rua) -Numero ([string]$r.numero) -BairroSite ([string]$r.bairro_site)
  if ($res.dentro_area -eq $r.dentro_area) { $iguais++ } else { $dif.Add([pscustomobject]@{ chave = $r.chave; rua = $r.rua; numero = $r.numero; precisao = $r.precisao_coord; lat = $r.lat; lon = $r.lon; csv = $r.dentro_area; csv_motivo = $r.motivo_area; modulo = $res.dentro_area; modulo_motivo = $res.motivo_area }) }
  if ([string]$r.rua -ne '') {
    $lista = Test-RuaNaLista -Rua ([string]$r.rua) -Numero ([string]$r.numero)
    if ($r.dentro_area -eq 'NAO') { $k = $lista.situacao; if (-not $porSituacaoNao.ContainsKey($k)) { $porSituacaoNao[$k] = 0 }; $porSituacaoNao[$k]++ }
    if ($lista.situacao -eq 'excluida') { $k = "$($lista.linha.rua) -> $($r.dentro_area)"; if (-not $excluidas.ContainsKey($k)) { $excluidas[$k] = 0 }; $excluidas[$k]++ }
    if ($lista.situacao -eq 'incluida' -and $r.dentro_area -eq 'NAO' -and [string]$r.lat -eq '') { $incluidaSemCoordNao++ }
  }
}
Write-Output ("linhas: {0} | dentro_area igual ao modulo: {1} | diferentes: {2} | tempo {3:n0} s" -f $n, $iguais, $dif.Count, $relogio.Elapsed.TotalSeconds)
$dif | Select-Object -First 20 | ForEach-Object { Write-Output ("  DIF: {0} | {1}, {2} | {3} ({4},{5}) | CSV {6} '{7}' | modulo {8} '{9}'" -f $_.chave, $_.rua, $_.numero, $_.precisao, $_.lat, $_.lon, $_.csv, $_.csv_motivo, $_.modulo, $_.modulo_motivo) }
$dif | Export-Csv -Path (Join-Path $work 'area-diferencas.csv') -Delimiter ';' -NoTypeInformation -Encoding UTF8
Write-Output "NAO por situacao da rua na lista (Test-RuaNaLista):"
$porSituacaoNao.GetEnumerator() | Sort-Object Name | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.Key, $_.Value) }
Write-Output "linhas em vias EXCLUIDAS (ruas.csv) por dentro_area:"
$excluidas.GetEnumerator() | Sort-Object Name | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.Key, $_.Value) }
Write-Output "NAO em rua incluida sem coordenada (regra 4 manda A CONFIRMAR): $incluidaSemCoordNao"
Write-Output "NAO em rua incluida - motivos (padrao):"
$col | Where-Object { $_.dentro_area -eq 'NAO' -and [string]$_.rua -ne '' } | ForEach-Object { $l = Test-RuaNaLista -Rua ([string]$_.rua) -Numero ([string]$_.numero); if ($l.situacao -eq 'incluida') { ($_.motivo_area -replace '\d+ m', 'N m') -replace '\(.*?\)', '(..)' } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 12 | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.Count, $_.Name) }
Write-Output "NAO em rua incluida - exemplos com distancia (ate 12):"
$col | Where-Object { $_.dentro_area -eq 'NAO' -and [string]$_.rua -ne '' } | ForEach-Object { $l = Test-RuaNaLista -Rua ([string]$_.rua) -Numero ([string]$_.numero); if ($l.situacao -eq 'incluida') { $_ } } | Select-Object -First 12 | ForEach-Object { Write-Output ("  {0} | {1}, {2} ({3}) | {4} ({5},{6}) | '{7}'" -f $_.chave, $_.rua, $_.numero, $_.bairro_site, $_.precisao_coord, $_.lat, $_.lon, $_.motivo_area) }
Write-Output "SIM em rua FORA da lista (regra 2b) - quantos e exemplos:"
$simFora = @($col | Where-Object { $_.dentro_area -eq 'SIM' -and [string]$_.rua -ne '' } | ForEach-Object { $l = Test-RuaNaLista -Rua ([string]$_.rua) -Numero ([string]$_.numero); if ($l.situacao -eq 'fora') { $_ } })
Write-Output ("  total: {0}" -f $simFora.Count)
$simFora | Group-Object rua | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.Count, $_.Name) }
$simFora | Select-Object -First 6 | ForEach-Object { Write-Output ("  ex: {0} | {1}, {2} ({3}) | {4} ({5},{6}) | '{7}'" -f $_.chave, $_.rua, $_.numero, $_.bairro_site, $_.precisao_coord, $_.lat, $_.lon, $_.motivo_area) }
Write-Output "SIM sem rua: $(@($col | Where-Object { $_.dentro_area -eq 'SIM' -and [string]$_.rua -eq '' }).Count)"

$hashDepois = if (Test-Path $geocache) { (Get-FileHash -Algorithm SHA256 -Path $geocache).Hash } else { '(sem geocache)' }
$linhasGeocacheDepois = if (Test-Path $geocache) { @(Import-Csv -Path $geocache -Delimiter ';' -Encoding UTF8).Count } else { 0 }
Write-Output ("geocache.csv antes: {0} linhas, {1} | depois: {2} linhas, {3} | inalterado={4}" -f $linhasGeocacheAntes, $hashAntes.Substring(0, [Math]::Min(12, $hashAntes.Length)), $linhasGeocacheDepois, $hashDepois.Substring(0, [Math]::Min(12, $hashDepois.Length)), ($hashAntes -eq $hashDepois))
Write-Output ("tempo total: {0:n0} s" -f $relogio.Elapsed.TotalSeconds)
