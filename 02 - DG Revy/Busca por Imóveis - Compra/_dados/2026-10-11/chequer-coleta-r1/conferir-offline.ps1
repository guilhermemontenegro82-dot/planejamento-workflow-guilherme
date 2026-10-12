# conferir-offline.ps1 - chequer de coleta r1 (itens 3, 5, 8, 9, 10 + sorteio das amostras dos itens 4, 6, 7)
$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$work = $PSScriptRoot
$dados = Split-Path -Parent $work
$raiz = Split-Path -Parent (Split-Path -Parent $dados)
$crit = Get-Content (Join-Path $raiz 'Sites e critérios para Busca\criterios.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$tipos = @($crit.tipos_incluidos)

$colsBruto = @('chave','fonte','codigo','link','link_alt','tipo','titulo','rua','numero','cep','bairro_site','lat','lon','precisao_coord','preco','area_util','area_total','condominio_mes','iptu_mes','iptu_informado','quartos','banheiros','suites','vagas','andar','anunciante','tipo_anunciante','publicado_em','atualizado_em','capturado_em','fotos','destaques','descricao_resumo','status_site')
$colsCons = $colsBruto + @('dentro_area','motivo_area','poligono','bairro','duplicata_grupo')
$numCols = @('lat','lon','preco','area_util','area_total','condominio_mes','iptu_mes','quartos','banheiros','suites','vagas','fotos')
$dateCols = @('publicado_em','atualizado_em')

function Header([string]$path) {
  $l = [System.IO.File]::ReadLines($path) | Select-Object -First 1
  $l = $l.TrimStart([char]0xFEFF)
  return @($l.Split(';') | ForEach-Object { $_.Trim('"') })
}
function Bom([string]$path) {
  $b = [System.IO.File]::ReadAllBytes($path)[0..2]
  return ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
}
function Checar($rows, [string]$nome, [string[]]$colsEsperadas, [string[]]$hdr) {
  $r = [ordered]@{ arquivo = $nome; linhas = $rows.Count }
  $r.bom = Bom (Join-Path $dados $nome)
  $r.header_ok = (($hdr -join '|') -eq ($colsEsperadas -join '|'))
  if (-not $r.header_ok) { $r.header_real = ($hdr -join ';') }
  $r.chaves_unicas = @($rows | Select-Object -ExpandProperty chave -Unique).Count
  $r.status_nao_ativo = @($rows | Where-Object { $_.status_site -ne 'ATIVO' }).Count
  $r.chave_formato_ruim = @($rows | Where-Object { $_.chave -ne ($_.fonte + '_' + $_.codigo) }).Count
  $numRuim = 0; $numVirgula = 0; $dataRuim = 0; $captRuim = 0; $exemplos = New-Object System.Collections.Generic.List[string]
  foreach ($row in $rows) {
    foreach ($c in $numCols) {
      $v = [string]$row.$c
      if ($v -ne '' -and $v -notmatch '^-?\d+(\.\d+)?$') { $numRuim++; if ($v -match ',') { $numVirgula++ }; if ($exemplos.Count -lt 5) { $exemplos.Add("$($row.chave) $c='$v'") } }
    }
    foreach ($c in $dateCols) {
      $v = [string]$row.$c
      if ($v -ne '' -and $v -notmatch '^\d{4}-\d{2}-\d{2}( \d{2}:\d{2}(:\d{2})?)?$') { $dataRuim++; if ($exemplos.Count -lt 5) { $exemplos.Add("$($row.chave) $c='$v'") } }
    }
    $v = [string]$row.capturado_em
    if ($v -notmatch '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}(:\d{2})?$') { $captRuim++; if ($exemplos.Count -lt 5) { $exemplos.Add("$($row.chave) capturado_em='$v'") } }
  }
  $r.numericos_ruins = $numRuim; $r.numericos_com_virgula = $numVirgula; $r.datas_ruins = $dataRuim; $r.capturado_em_ruim = $captRuim
  $r.exemplos = ($exemplos -join ' ; ')
  return [pscustomobject]$r
}

Write-Output "=== ITEM 5: formato ==="
$brutos = [ordered]@{}
foreach ($f in @('bruto-vivareal.csv','bruto-quintoandar.csv','bruto-chavesnamao.csv')) {
  $p = Join-Path $dados $f
  $hdr = Header $p
  $rows = @(Import-Csv -Path $p -Delimiter ';' -Encoding UTF8)
  $brutos[$f] = $rows
  Checar $rows $f ($colsBruto + @('bruto_json')) $hdr | Format-List | Out-String -Width 400 | Write-Output
}
$pc = Join-Path $dados 'coleta.csv'
$hdrC = Header $pc
$col = @(Import-Csv -Path $pc -Delimiter ';' -Encoding UTF8)
Checar $col 'coleta.csv' $colsCons $hdrC | Format-List | Out-String -Width 400 | Write-Output
$da = @($col | Where-Object { $_.dentro_area -notin @('SIM','LIMITE','A CONFIRMAR','NAO') }).Count
Write-Output "coleta.csv dentro_area fora do dominio: $da"
$fontesRuim = @($col | Where-Object { $_.fonte -notin @('VIVAREAL','QUINTOANDAR','CHAVESNAMAO') }).Count
Write-Output "coleta.csv fonte fora do dominio: $fontesRuim"
$chBr = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($k in $brutos.Keys) { foreach ($r in $brutos[$k]) { [void]$chBr.Add($r.chave) } }
$chCol = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($r in $col) { [void]$chCol.Add($r.chave) }
Write-Output ("chaves nos brutos: {0} | no consolidado: {1} | brutos sem consolidado: {2} | consolidado sem bruto: {3}" -f $chBr.Count, $chCol.Count, @($chBr | Where-Object { -not $chCol.Contains($_) }).Count, @($chCol | Where-Object { -not $chBr.Contains($_) }).Count)
# os campos do consolidado sao iguais aos do bruto? (amostra: preco, area_util, iptu_mes, rua, numero, lat, lon em TODAS as linhas)
$idxBr = @{}; foreach ($k in $brutos.Keys) { foreach ($r in $brutos[$k]) { $idxBr[$r.chave] = $r } }
$difBr = 0; $exDif = New-Object System.Collections.Generic.List[string]
foreach ($r in $col) { $b = $idxBr[$r.chave]; if ($null -eq $b) { continue }
  foreach ($c in @('preco','area_util','iptu_mes','condominio_mes','rua','numero','cep','lat','lon','precisao_coord','tipo','quartos','vagas','link')) { if ([string]$r.$c -ne [string]$b.$c) { $difBr++; if ($exDif.Count -lt 5) { $exDif.Add("$($r.chave) ${c}: bruto='$($b.$c)' coleta='$($r.$c)'") } } } }
Write-Output ("campos diferentes entre bruto e consolidado (14 colunas x 6046 linhas): {0} {1}" -f $difBr, ($exDif -join ' ; '))

Write-Output ""
Write-Output "=== ITEM 3: criterios (coleta.csv) ==="
$pmin = [double]$crit.preco_min; $pmax = [double]$crit.preco_max; $amin = [double]$crit.area_util_min; $amax = [double]$crit.area_util_max
$foraPreco = @($col | Where-Object { $v = [double]::Parse($_.preco, $inv); $v -lt $pmin -or $v -gt $pmax })
$foraArea = @($col | Where-Object { $v = [double]::Parse($_.area_util, $inv); $v -lt $amin -or $v -gt $amax })
$foraTipo = @($col | Where-Object { $_.tipo -notin $tipos })
$precoVazio = @($col | Where-Object { [string]$_.preco -eq '' }).Count
$areaVazia = @($col | Where-Object { [string]$_.area_util -eq '' }).Count
Write-Output ("preco fora [{0},{1}]: {2} | area_util fora [{3},{4}]: {5} | tipo fora de ({6}): {7} | preco vazio: {8} | area vazia: {9}" -f $pmin,$pmax,$foraPreco.Count,$amin,$amax,$foraArea.Count,($tipos -join ','),$foraTipo.Count,$precoVazio,$areaVazia)
$precos = @($col | ForEach-Object { [double]::Parse($_.preco, $inv) }) | Measure-Object -Minimum -Maximum
$areas = @($col | ForEach-Object { [double]::Parse($_.area_util, $inv) }) | Measure-Object -Minimum -Maximum
Write-Output ("preco min/max observado: {0} / {1} | area_util min/max observado: {2} / {3}" -f $precos.Minimum, $precos.Maximum, $areas.Minimum, $areas.Maximum)
$col | Group-Object tipo | Sort-Object Count -Descending | ForEach-Object { Write-Output ("  tipo {0}: {1}" -f $_.Name, $_.Count) }
foreach ($x in (@($foraPreco) + @($foraArea) + @($foraTipo) | Select-Object -First 10)) { Write-Output ("  FORA: {0} preco={1} area={2} tipo={3}" -f $x.chave, $x.preco, $x.area_util, $x.tipo) }
foreach ($k in $brutos.Keys) {
  $rows = $brutos[$k]
  $fp = @($rows | Where-Object { $v = [double]::Parse($_.preco, $inv); $v -lt $pmin -or $v -gt $pmax }).Count
  $fa = @($rows | Where-Object { $v = [double]::Parse($_.area_util, $inv); $v -lt $amin -or $v -gt $amax }).Count
  $ft = @($rows | Where-Object { $_.tipo -notin $tipos }).Count
  Write-Output ("  {0}: fora preco {1} | fora area {2} | fora tipo {3}" -f $k, $fp, $fa, $ft)
}

Write-Output ""
Write-Output "=== ITEM 8: proporcao de area ==="
$n = $col.Count
$col | Group-Object dentro_area | Sort-Object Name | ForEach-Object { Write-Output ("  {0}: {1} ({2:n2} % de {3})" -f $_.Name, $_.Count, (100.0 * $_.Count / $n), $n) }
$paraPlanilha = @($col | Where-Object { $_.dentro_area -in @('SIM','LIMITE','A CONFIRMAR') }).Count
Write-Output "  vao para a planilha (SIM+LIMITE+A CONFIRMAR): $paraPlanilha"
Write-Output "  por fonte x dentro_area:"
$col | Group-Object fonte, dentro_area | Sort-Object Name | ForEach-Object { Write-Output ("    {0}: {1}" -f $_.Name, $_.Count) }
Write-Output "  motivos de A CONFIRMAR:"
$col | Where-Object { $_.dentro_area -eq 'A CONFIRMAR' } | ForEach-Object { ($_.motivo_area -replace '\d+ m', 'N m') } | Group-Object | Sort-Object Count -Descending | ForEach-Object { Write-Output ("    {0}: {1}" -f $_.Count, $_.Name) }
Write-Output "  motivos de LIMITE:"
$col | Where-Object { $_.dentro_area -eq 'LIMITE' } | ForEach-Object { ($_.motivo_area -replace '\d+ m', 'N m') } | Group-Object | Sort-Object Count -Descending | ForEach-Object { Write-Output ("    {0}: {1}" -f $_.Count, $_.Name) }
Write-Output "  precisao_coord x dentro_area:"
$col | Group-Object precisao_coord, dentro_area | Sort-Object Name | ForEach-Object { Write-Output ("    {0}: {1}" -f $_.Name, $_.Count) }
Write-Output "  bairro (planilha) x dentro_area (so quem vai para a planilha):"
$col | Where-Object { $_.dentro_area -ne 'NAO' } | Group-Object bairro, dentro_area | Sort-Object Name | ForEach-Object { Write-Output ("    {0}: {1}" -f $_.Name, $_.Count) }

Write-Output ""
Write-Output "=== ITEM 10: contagens e hash ==="
$h = (Get-FileHash -Algorithm SHA256 -Path $pc).Hash
Write-Output ("coleta.csv: {0} linhas (Import-Csv) | SHA256 {1} | primeiros 12: {2}" -f $col.Count, $h, $h.Substring(0,12))
foreach ($k in $brutos.Keys) { Write-Output ("{0}: {1} linhas (Import-Csv)" -f $k, $brutos[$k].Count) }
$resumo = Get-Content (Join-Path $dados 'consolidar-resumo.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Output ("consolidar-resumo.json: total_aceitos {0} | SIM {1} LIMITE {2} A CONFIRMAR {3} NAO {4} | para_planilha {5} | grupos_duplicata {6}" -f $resumo.total_aceitos, $resumo.area.SIM, $resumo.area.LIMITE, $resumo.area.'A CONFIRMAR', $resumo.area.NAO, $resumo.para_planilha, $resumo.grupos_duplicata)
$col | Group-Object fonte | ForEach-Object { Write-Output ("  coleta.csv fonte {0}: {1}" -f $_.Name, $_.Count) }
$col | Where-Object { $_.fonte -eq 'VIVAREAL' } | Group-Object tipo_anunciante | ForEach-Object { Write-Output ("  VIVAREAL tipo_anunciante {0}: {1}" -f $_.Name, $_.Count) }
$col | Where-Object { $_.fonte -eq 'VIVAREAL' } | Group-Object bairro_site | ForEach-Object { Write-Output ("  VIVAREAL bairro_site {0}: {1}" -f $_.Name, $_.Count) }
$col | Where-Object { $_.fonte -eq 'VIVAREAL' } | Group-Object precisao_coord | ForEach-Object { Write-Output ("  VIVAREAL precisao_coord {0}: {1}" -f $_.Name, $_.Count) }
$col | Where-Object { $_.fonte -eq 'CHAVESNAMAO' } | Group-Object precisao_coord | ForEach-Object { Write-Output ("  CHAVESNAMAO precisao_coord {0}: {1}" -f $_.Name, $_.Count) }
$col | Where-Object { $_.fonte -eq 'CHAVESNAMAO' } | Group-Object bairro_site | ForEach-Object { Write-Output ("  CHAVESNAMAO bairro_site {0}: {1}" -f $_.Name, $_.Count) }
Write-Output ("  QUINTOANDAR com numero: {0} | com CEP: {1} | exata: {2}" -f @($col | Where-Object { $_.fonte -eq 'QUINTOANDAR' -and $_.numero -ne '' }).Count, @($col | Where-Object { $_.fonte -eq 'QUINTOANDAR' -and $_.cep -ne '' }).Count, @($col | Where-Object { $_.fonte -eq 'QUINTOANDAR' -and $_.precisao_coord -eq 'exata' }).Count)
# json de auditoria
foreach ($f in @('vivareal','quintoandar','chavesnamao')) { $pj = Join-Path $dados "json\$f"; $nj = @(Get-ChildItem -Path $pj -File -ErrorAction SilentlyContinue).Count; Write-Output ("  json\{0}: {1} arquivos" -f $f, $nj) }

Write-Output ""
Write-Output "=== ITEM 9: duplicatas ==="
$grupos = @($col | Where-Object { [string]$_.duplicata_grupo -ne '' } | Group-Object duplicata_grupo)
$gD = @($grupos | Where-Object { $_.Name -like 'D*' }); $gP = @($grupos | Where-Object { $_.Name -like 'P*' })
Write-Output ("grupos D: {0} | grupos P: {1} | linhas em grupo: {2}" -f $gD.Count, $gP.Count, @($col | Where-Object { [string]$_.duplicata_grupo -ne '' }).Count)
function Norm([string]$s) { if ($null -eq $s -or $s.Trim() -eq '') { return '' }; $s = $s.ToLowerInvariant().Trim(); $chars = @($s.Normalize([Text.NormalizationForm]::FormD).ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' }); $s = (-join $chars); return ($s -replace '\s+', ' ') }
$ruins = New-Object System.Collections.Generic.List[string]
foreach ($g in $grupos) {
  $rows = @($g.Group)
  $ar = @($rows | ForEach-Object { [double]::Parse($_.area_util, $inv) }) | Measure-Object -Minimum -Maximum
  $pr = @($rows | ForEach-Object { [double]::Parse($_.preco, $inv) }) | Measure-Object -Minimum -Maximum
  $ruas = @($rows | ForEach-Object { Norm ([string]$_.rua) } | Select-Object -Unique)
  $nums = @($rows | ForEach-Object { ([string]$_.numero) -replace '\D','' } | Select-Object -Unique)
  $ceps = @($rows | ForEach-Object { [string]$_.cep } | Select-Object -Unique)
  $okArea = (($ar.Maximum - $ar.Minimum) -le 4.0001)
  $okPreco = ($pr.Minimum -gt 0 -and ($pr.Maximum / $pr.Minimum) -le 1.0404)
  if ($g.Name -like 'D*') { $okEnd = ($ruas.Count -eq 1 -and $nums.Count -eq 1 -and $nums[0] -ne '') } else { $okEnd = ($ruas.Count -eq 1 -or $ceps.Count -eq 1) }
  if (-not ($okArea -and $okPreco -and $okEnd)) { $ruins.Add(("{0}: ruas={1} nums={2} ceps={3} area {4}-{5} preco {6}-{7}" -f $g.Name, ($ruas -join '|'), ($nums -join '|'), ($ceps -join '|'), $ar.Minimum, $ar.Maximum, $pr.Minimum, $pr.Maximum)) }
}
Write-Output ("grupos que violam a regra (D: mesma rua+numero; P: mesma rua ou CEP; amplitude de area <= 4 m2; preco max/min <= 1.0404): {0}" -f $ruins.Count)
$ruins | Select-Object -First 15 | ForEach-Object { Write-Output ("  VIOLA: {0}" -f $_) }
$ruinsPar = 0
foreach ($g in $grupos) { $rows = @($g.Group); $a0 = [double]::Parse($rows[0].area_util, $inv); $p0 = [double]::Parse($rows[0].preco, $inv)
  foreach ($r in $rows) { $a = [double]::Parse($r.area_util, $inv); $p = [double]::Parse($r.preco, $inv); if ([Math]::Abs($a - $a0) -gt 2.0001 -or [Math]::Abs($p - $p0) / $p0 -gt 0.02001) { $ruinsPar++ } } }
Write-Output "linhas fora de +-2 m2 / +-2 % em relacao a primeira do grupo: $ruinsPar"
$gD | Group-Object Count | Sort-Object Name | ForEach-Object { Write-Output ("  grupos D com {0} linhas: {1}" -f $_.Name, $_.Count) }
Get-Random -SetSeed 20261011 | Out-Null
$amD = @(Get-Random -InputObject $gD -Count 1); $amP = @(Get-Random -InputObject $gP -Count 1)
foreach ($g in ($amD + $amP)) {
  Write-Output ("--- grupo sorteado {0} ({1} linhas) ---" -f $g.Name, $g.Count)
  $g.Group | ForEach-Object { Write-Output ("  {0} | {1}, {2} | CEP {3} | {4} m2 | R$ {5} | {6} | {7}" -f $_.chave, $_.rua, $_.numero, $_.cep, $_.area_util, $_.preco, $_.dentro_area, $_.anunciante) }
}

Write-Output ""
Write-Output "=== SORTEIO das amostras (semente 20261011) ==="
Get-Random -SetSeed 20261011 | Out-Null
$amostras = New-Object System.Collections.Generic.List[object]
foreach ($f in @('VIVAREAL','QUINTOANDAR','CHAVESNAMAO')) { foreach ($r in (Get-Random -InputObject @($col | Where-Object { $_.fonte -eq $f }) -Count 2)) { $amostras.Add([pscustomobject]@{ item = 4; chave = $r.chave }) } }
foreach ($r in (Get-Random -InputObject @($col | Where-Object { $_.dentro_area -eq 'SIM' }) -Count 5)) { $amostras.Add([pscustomobject]@{ item = 6; chave = $r.chave }) }
foreach ($r in (Get-Random -InputObject @($col | Where-Object { $_.dentro_area -eq 'NAO' }) -Count 4)) { $amostras.Add([pscustomobject]@{ item = 7; chave = $r.chave }) }
$idx = @{}; foreach ($r in $col) { $idx[$r.chave] = $r }
$saida = foreach ($a in $amostras) { $r = $idx[$a.chave]; $o = [ordered]@{ item = $a.item }; foreach ($c in $colsCons) { if ($c -notin @('descricao_resumo','destaques')) { $o[$c] = $r.$c } }; [pscustomobject]$o }
$saida | Export-Csv -Path (Join-Path $work 'amostras.csv') -Delimiter ';' -NoTypeInformation -Encoding UTF8
$saida | ForEach-Object { Write-Output ("  item {0}: {1} | {2}, {3} | CEP {4} | {5} | {6} m2 | R$ {7} | cond {8} | iptu {9} ({10}) | q{11} b{12} v{13} | {14} ({15},{16}) | {17} | {18} | {19}" -f $_.item, $_.chave, $_.rua, $_.numero, $_.cep, $_.bairro_site, $_.area_util, $_.preco, $_.condominio_mes, $_.iptu_mes, $_.iptu_informado, $_.quartos, $_.banheiros, $_.vagas, $_.precisao_coord, $_.lat, $_.lon, $_.dentro_area, $_.motivo_area, $_.link) }
Write-Output "amostras gravadas em $work\amostras.csv"
