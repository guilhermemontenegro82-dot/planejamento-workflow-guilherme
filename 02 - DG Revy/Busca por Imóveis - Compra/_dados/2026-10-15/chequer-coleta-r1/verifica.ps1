$ErrorActionPreference = 'Stop'
[System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::InvariantCulture
$raiz = 'D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$d = "$raiz\_dados\2026-10-15"
$w = "$d\chequer-coleta-r1"
$crit = Get-Content "$raiz\Sites e critérios para Busca\criterios.json" -Raw -Encoding UTF8 | ConvertFrom-Json

function Bom($p) { $b = [System.IO.File]::ReadAllBytes($p); return ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) }
function Head($p) { $l = (Get-Content $p -TotalCount 1 -Encoding UTF8); return ($l -replace '^\uFEFF','') }

$expBruto = 'chave;fonte;codigo;link;link_alt;tipo;titulo;rua;numero;cep;bairro_site;lat;lon;precisao_coord;preco;area_util;area_total;condominio_mes;iptu_mes;iptu_informado;quartos;banheiros;suites;vagas;andar;anunciante;tipo_anunciante;publicado_em;atualizado_em;capturado_em;fotos;destaques;descricao_resumo;status_site'
$expColeta = $expBruto + ';dentro_area;motivo_area;poligono;bairro;duplicata_grupo'
$expFora = 'chave;fonte;motivo;preco;area_util;condominio_mes'

"=== ITEM 1/5/10: arquivos, BOM, cabecalho, linhas, hash"
foreach ($f in @('bruto-vivareal.csv','bruto-quintoandar.csv','bruto-chavesnamao.csv','coleta.csv','fora-criterios.csv','coletar-vivareal.log','coletar-quintoandar.log','coletar-chavesnamao.log','consolidar.log','consolidar-resumo.json')) {
  $p = "$d\$f"
  if (-not (Test-Path $p)) { "  FALTA: $f"; continue }
  $h = (Get-FileHash $p -Algorithm SHA256).Hash
  $info = "  $f | BOM=$(Bom $p) | SHA256=$($h.Substring(0,12))"
  if ($f -like '*.csv') {
    $head = Head $p
    $headNoQ = $head -replace '"',''
    $exp = if ($f -like 'bruto-*') { $expBruto } elseif ($f -eq 'coleta.csv') { $expColeta } else { $expFora }
    $rows = @(Import-Csv $p -Delimiter ';' -Encoding UTF8)
    $info += " | linhas=$($rows.Count) | cabecalho_quoted=$($head.StartsWith('"'))"
    if ($f -like 'bruto-*') {
      $ok = ($headNoQ -eq $exp) -or ($headNoQ -eq ($exp + ';bruto_json'))
      $info += " | cabecalho_ok=$ok (extra bruto_json=$($headNoQ.EndsWith(';bruto_json')))"
    } else { $info += " | cabecalho_ok=$($headNoQ -eq $exp)" }
    if ($headNoQ -ne $exp -and -not ($f -like 'bruto-*' -and $headNoQ -eq ($exp + ';bruto_json'))) { $info += "`n    CABECALHO REAL: $headNoQ" }
  }
  $info
}

"=== ITEM 3/5: criterios e formato em coleta.csv"
$c = @(Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8)
$tipos = @($crit.tipos_incluidos)
$viol = @(); $fmt = @()
$chaves = @{}
$dateRx = '^\d{4}-\d{2}-\d{2}$'; $dtRx = '^\d{4}-\d{2}-\d{2}( \d{2}:\d{2}(:\d{2})?)?$'
foreach ($r in $c) {
  if ($chaves.ContainsKey($r.chave)) { $fmt += "chave repetida: $($r.chave)" } else { $chaves[$r.chave] = 1 }
  if ($r.status_site -ne 'ATIVO') { $fmt += "status_site=$($r.status_site) em $($r.chave)" }
  foreach ($col in 'lat','lon','preco','area_util','area_total','condominio_mes','iptu_mes','quartos','banheiros','suites','vagas','fotos') { if ($r.$col -match ',') { $fmt += "virgula decimal em $col de $($r.chave): $($r.$col)" } }
  foreach ($col in 'publicado_em','atualizado_em') { if ($r.$col -ne '' -and $r.$col -notmatch $dtRx) { $fmt += "data nao ISO em $col de $($r.chave): $($r.$col)" } }
  if ($r.capturado_em -notmatch $dtRx) { $fmt += "capturado_em nao ISO em $($r.chave): $($r.capturado_em)" }
  if ($r.dentro_area -notin @('SIM','LIMITE','A CONFIRMAR','NAO')) { $fmt += "dentro_area invalido em $($r.chave): $($r.dentro_area)" }
  if ($r.fonte -notin @('VIVAREAL','QUINTOANDAR','CHAVESNAMAO')) { $fmt += "fonte invalida $($r.fonte) em $($r.chave)" }
  if (-not $r.chave.StartsWith($r.fonte + '_')) { $fmt += "chave nao casa com fonte: $($r.chave)" }
  $p = [double]$r.preco; $a = [double]$r.area_util
  if ($p -lt $crit.preco_min -or $p -gt $crit.preco_max) { $viol += "preco $p em $($r.chave)" }
  if ($a -lt $crit.area_util_min -or $a -gt $crit.area_util_max) { $viol += "area $a em $($r.chave)" }
  if ($r.tipo -notin $tipos) { $viol += "tipo '$($r.tipo)' em $($r.chave)" }
  if ($crit.condominio_min -gt 0 -and $r.condominio_mes -ne '') { $cm = [double]$r.condominio_mes; if ($cm -gt 1 -and $cm -lt $crit.condominio_min) { $viol += "condominio $cm em $($r.chave)" } }
}
"  linhas coleta.csv: $($c.Count) | chaves unicas: $($chaves.Count)"
"  violacoes de criterio: $($viol.Count)"; $viol | Select-Object -First 10 | ForEach-Object { "    $_" }
"  desvios de formato: $($fmt.Count)"; $fmt | Select-Object -First 10 | ForEach-Object { "    $_" }
$porFonte = $c | Group-Object fonte | ForEach-Object { "$($_.Name)=$($_.Count)" }; "  por fonte: $($porFonte -join ', ')"
$porArea = $c | Group-Object dentro_area | ForEach-Object { "$($_.Name)=$($_.Count)" }; "  por dentro_area: $($porArea -join ', ')"
$cond = $c | Where-Object { $_.condominio_mes -ne '' -and [double]$_.condominio_mes -gt 1 } | ForEach-Object { [double]$_.condominio_mes } | Measure-Object -Minimum
"  menor condominio informado (>1) em coleta.csv: $($cond.Minimum)"
$condNI = @($c | Where-Object { $_.condominio_mes -eq '' -or [double]$_.condominio_mes -le 1 }).Count
"  linhas com condominio nao informado (vazio/0/1): $condNI"

"=== ITEM 3: fora-criterios.csv"
$fc = @(Import-Csv "$d\fora-criterios.csv" -Delimiter ';' -Encoding UTF8)
"  linhas: $($fc.Count)"
$both = @($fc | Where-Object { $chaves.ContainsKey($_.chave) })
"  chaves presentes tambem em coleta.csv: $($both.Count)"; $both | Select-Object -First 5 | ForEach-Object { "    $($_.chave)" }
$fcKeys = @{}; $fcDup = 0; foreach ($r in $fc) { if ($fcKeys.ContainsKey($r.chave)) { $fcDup++ } else { $fcKeys[$r.chave] = 1 } }
"  chaves repetidas dentro de fora-criterios: $fcDup"
"  motivos (digitos mascarados), top 15:"
$fc | ForEach-Object { ($_.motivo -replace '\d+(\.\d+)?','#') } | Group-Object | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object { "    $($_.Count) x $($_.Name)" }
$inc = @()
foreach ($r in $fc) {
  $m = $r.motivo.ToLower(); $ok = $false
  $p = if ($r.preco -ne '') { [double]$r.preco } else { $null }
  $a = if ($r.area_util -ne '') { [double]$r.area_util } else { $null }
  $cm = if ($r.condominio_mes -ne '') { [double]$r.condominio_mes } else { $null }
  if ($m -match 'condom') { if ($cm -ne $null -and $cm -gt 1 -and $cm -lt $crit.condominio_min) { $ok = $true } }
  if ($m -match 'pre[cç]o') { if ($p -eq $null -or $p -lt $crit.preco_min -or $p -gt $crit.preco_max) { $ok = $true } }
  if ($m -match '[aá]rea') { if ($a -eq $null -or $a -lt $crit.area_util_min -or $a -gt $crit.area_util_max) { $ok = $true } }
  if ($m -match 'tipo') { $ok = $true }  # tipo nao vem no arquivo; conferido abaixo contra o bruto
  if (-not $ok) { $inc += "$($r.chave) | $($r.motivo) | preco=$($r.preco) area=$($r.area_util) cond=$($r.condominio_mes)" }
}
"  motivos incoerentes com os valores da linha: $($inc.Count)"; $inc | Select-Object -First 10 | ForEach-Object { "    $_" }
# conferencia do motivo 'tipo' contra o bruto
$brutoAll = @{}
foreach ($f in 'bruto-vivareal.csv','bruto-quintoandar.csv','bruto-chavesnamao.csv') { foreach ($r in (Import-Csv "$d\$f" -Delimiter ';' -Encoding UTF8)) { $brutoAll[$r.chave] = $r } }
"  chaves no bruto (3 fontes): $($brutoAll.Count)"
$tipoBad = @($fc | Where-Object { $_.motivo -match 'tipo' } | Where-Object { $brutoAll[$_.chave].tipo -in $tipos })
"  motivo 'tipo' com tipo do bruto dentro de tipos_incluidos: $($tipoBad.Count)"; $tipoBad | Select-Object -First 5 | ForEach-Object { "    $($_.chave) tipo=$($brutoAll[$_.chave].tipo) motivo=$($_.motivo)" }
# cobertura: bruto ATIVO = coleta + fora?
$brutoAtivo = @($brutoAll.Values | Where-Object { $_.status_site -eq 'ATIVO' -or $_.status_site -eq '' }).Count
"  bruto ATIVO/vazio: $brutoAtivo | coleta+fora = $($c.Count + $fc.Count)"
$naoClass = @($brutoAll.Keys | Where-Object { -not $chaves.ContainsKey($_) -and -not $fcKeys.ContainsKey($_) })
"  chaves do bruto em nenhum dos dois: $($naoClass.Count)"; $naoClass | Select-Object -First 5 | ForEach-Object { "    $_ status_site=$($brutoAll[$_].status_site) preco=$($brutoAll[$_].preco) area=$($brutoAll[$_].area_util) tipo=$($brutoAll[$_].tipo) cond=$($brutoAll[$_].condominio_mes)" }

"=== ITEM 7: ruas excluidas em coleta.csv"
$exRx = 'Francisco S[aá]|Gomes Carneiro|Bartolomeu Mitre|Tubira'
$ex = @($c | Where-Object { $_.rua -match $exRx })
"  linhas em ruas excluidas (Francisco Sa/Gomes Carneiro/Bartolomeu Mitre/Tubira): $($ex.Count)"
$ex | Group-Object dentro_area | ForEach-Object { "    $($_.Name)=$($_.Count)" }
$exBad = @($ex | Where-Object { $_.dentro_area -ne 'NAO' }); "  dessas com dentro_area <> NAO: $($exBad.Count)"; $exBad | Select-Object -First 5 | ForEach-Object { "    $($_.chave) $($_.rua) $($_.numero) $($_.dentro_area) $($_.motivo_area)" }
$nsc = @($c | Where-Object { $_.rua -match 'Copacabana' -and $_.rua -match 'Senhora|N\. ?S\.' })
"  linhas em Av. N. S. de Copacabana: $($nsc.Count)"
$nscBad = @($nsc | Where-Object { $_.dentro_area -ne 'NAO' }); "  dessas com dentro_area <> NAO: $($nscBad.Count)"; $nscBad | ForEach-Object { "    $($_.chave) $($_.rua) n=$($_.numero) $($_.dentro_area) $($_.motivo_area)" }
$ex | ForEach-Object { "    $($_.chave) | $($_.rua) $($_.numero) | $($_.dentro_area) | $($_.motivo_area)" } | Select-Object -First 12
$incl = @($c | Where-Object { $_.rua -match 'Visconde de Piraj|Ataulfo de Paiva|Vieira Souto|Delfim Moreira|Prudente de Mora' })
"  linhas em ruas claramente incluidas (V.Piraja/Ataulfo/V.Souto/Delfim/Prudente): $($incl.Count)"
$incl | Group-Object dentro_area | ForEach-Object { "    $($_.Name)=$($_.Count)" }
$inclNao = @($incl | Where-Object { $_.dentro_area -eq 'NAO' }); $inclNao | Select-Object -First 8 | ForEach-Object { "    NAO: $($_.chave) | $($_.rua) $($_.numero) | $($_.precisao_coord) | $($_.motivo_area)" }

"=== ITEM 8: proporcoes"
$ac = @($c | Where-Object { $_.dentro_area -in 'SIM','LIMITE','A CONFIRMAR' })
$nAC = @($ac | Where-Object { $_.dentro_area -eq 'A CONFIRMAR' }).Count; $nL = @($ac | Where-Object { $_.dentro_area -eq 'LIMITE' }).Count
"  aceitas p/ planilha: $($ac.Count) | A CONFIRMAR $nAC ($([math]::Round(100*$nAC/$ac.Count,1)) %) | LIMITE $nL ($([math]::Round(100*$nL/$ac.Count,1)) %)"

"=== ITEM 9: duplicatas"
$grp = $c | Where-Object { $_.duplicata_grupo -ne '' } | Group-Object duplicata_grupo
"  grupos: $($grp.Count) (D: $(@($grp | Where-Object Name -like 'D*').Count), P: $(@($grp | Where-Object Name -like 'P*').Count))"
$rnd = New-Object System.Random(20261015)
$dG = @($grp | Where-Object Name -like 'D*'); $pG = @($grp | Where-Object Name -like 'P*')
$sel = @(); if ($dG.Count) { $sel += $dG[$rnd.Next($dG.Count)] }; if ($pG.Count) { $sel += $pG[$rnd.Next($pG.Count)] }
foreach ($g in $sel) { "  grupo $($g.Name):"; $g.Group | ForEach-Object { "    $($_.chave) | $($_.rua), $($_.numero) | cep $($_.cep) | $($_.area_util) m2 | R$ $($_.preco) | $($_.anunciante)" } }

"=== SORTEIOS (semente 20261015)"
$sam = @()
foreach ($fonte in 'VIVAREAL','QUINTOANDAR','CHAVESNAMAO') { $pool = @($c | Where-Object fonte -eq $fonte); for ($i=0; $i -lt 2; $i++) { $sam += $pool[$rnd.Next($pool.Count)] } }
$sam | Export-Csv "$w\amostra-fidelidade.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
"  fidelidade (6):"; $sam | ForEach-Object { "    $($_.chave) | $($_.tipo) | $($_.rua), $($_.numero) | cep $($_.cep) | R$ $($_.preco) | $($_.area_util) m2 | cond $($_.condominio_mes) | iptu $($_.iptu_mes) ($($_.iptu_informado)) | q$($_.quartos) v$($_.vagas) | $($_.link)" }
$simPool = @($c | Where-Object dentro_area -eq 'SIM'); $sim = @(); for ($i=0; $i -lt 5; $i++) { $sim += $simPool[$rnd.Next($simPool.Count)] }
$sim | Export-Csv "$w\amostra-sim.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
"  SIM (5):"; $sim | ForEach-Object { "    $($_.chave) | $($_.rua), $($_.numero) | $($_.lat),$($_.lon) $($_.precisao_coord) | $($_.poligono) | $($_.motivo_area)" }
$naoPool = @($c | Where-Object dentro_area -eq 'NAO'); $nao = @(); for ($i=0; $i -lt 4; $i++) { $nao += $naoPool[$rnd.Next($naoPool.Count)] }
$nao | Export-Csv "$w\amostra-nao.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
"  NAO (4):"; $nao | ForEach-Object { "    $($_.chave) | $($_.rua), $($_.numero) | bairro_site $($_.bairro_site) | $($_.lat),$($_.lon) $($_.precisao_coord) | $($_.motivo_area)" }
