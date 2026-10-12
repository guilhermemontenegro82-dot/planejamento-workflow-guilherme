# conferir-online.ps1 - chequer de coleta r1, itens 2 (totais refeitos) e 4 (fidelidade ao site). HTTP so com curl.exe.
$ErrorActionPreference = 'Continue'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$work = $PSScriptRoot; $dados = Split-Path -Parent $work; $raiz = Split-Path -Parent (Split-Path -Parent $dados)
$crit = Get-Content (Join-Path $raiz 'Sites e critérios para Busca\criterios.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$UA = [string]$crit.user_agent
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
$resp = Join-Path $work 'respostas'; if (-not (Test-Path $resp)) { New-Item -ItemType Directory -Path $resp | Out-Null }
Add-Type -AssemblyName System.Web.Extensions
$js = New-Object System.Web.Script.Serialization.JavaScriptSerializer; $js.MaxJsonLength = [int]::MaxValue; $js.RecursionLimit = 500
Write-Output ("consultas ao vivo em {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm'))

function Baixar([string]$Url, [string]$Arquivo, [string[]]$Headers = @(), [switch]$Seguir, [string]$PostArquivo = '', [switch]$Comprimido) {
  $code = ''
  for ($t = 1; $t -le 3; $t++) {
    $argv = @('-s', '-m', '40', '-A', $UA, '-o', $Arquivo, '-w', '%{http_code}')
    if ($Seguir) { $argv += '-L' }
    if ($Comprimido) { $argv += '--compressed' }
    foreach ($h in $Headers) { $argv += @('-H', $h) }
    if ($PostArquivo) { $argv += @('-X', 'POST', '--data-binary', ('@' + $PostArquivo)) }
    $argv += $Url
    $code = & $curl @argv
    if ($LASTEXITCODE -eq 0 -and "$code" -eq '200') { return '200' }
    Start-Sleep -Seconds 2
  }
  return "$code (exit $LASTEXITCODE)"
}
function Json([string]$Arquivo) { return $js.DeserializeObject([IO.File]::ReadAllText($Arquivo, [Text.Encoding]::UTF8)) }
function D($o, [string]$k) { if ($null -ne $o -and $o -is [System.Collections.IDictionary] -and $o.ContainsKey($k)) { return $o[$k] } else { return $null } }
function Primeiro($v) { if ($v -is [System.Collections.IList]) { if ($v.Count -gt 0) { return $v[0] } else { return $null } } else { return $v } }
function Txt($v) { if ($null -eq $v) { return '' } else { return ([string]$v).Trim() } }
function NumTxt($v) { if ($null -eq $v -or "$v" -eq '') { return '' }; try { return ([double]$v).ToString('0.##########', $inv) } catch { return "$v" } }
function NumBR([string]$s) { if ($null -eq $s) { return '' }; $m = [regex]::Match($s, '[\d\.\,]+'); if (-not $m.Success) { return '' }; $t = ($m.Value -replace '\.', '') -replace ',', '.'; try { return ([double]::Parse($t, $inv)).ToString('0.##', $inv) } catch { return '' } }

# ---------------- ITEM 2: totais refeitos ----------------
Write-Output "=== ITEM 2: totais refeitos ao vivo ==="
$api = [string]$crit.sites.VIVAREAL.api
$tiposApi = 'APARTMENT,KITNET,PENTHOUSE,FLAT'
$qb = ('addressState={0}&addressCity={1}&addressZone={2}&addressType=neighborhood&business=SALE&listingType=USED&usableAreasMin={3}&usableAreasMax={4}&unitTypes={5}&unitTypesV3={5}&unitSubTypes=UnitSubType_NONE,DUPLEX,LOFT,STUDIO,TRIPLEX&usageTypes=RESIDENTIAL&sort=createdAt%20ASC' -f [Uri]::EscapeDataString('Rio de Janeiro'), [Uri]::EscapeDataString('Rio de Janeiro'), [Uri]::EscapeDataString('Zona Sul'), $crit.area_util_min, $crit.area_util_max, $tiposApi)
$hdrVR = @('x-domain: www.vivareal.com.br', 'Accept: application/json')
$consultasVR = @(
  @{ bairro = 'Ipanema'; pmin = 500000; pmax = 1100000; log = 504 },
  @{ bairro = 'Leblon'; pmin = 500000; pmax = 1100000; log = 182 },
  @{ bairro = 'Copacabana'; pmin = 500000; pmax = 1100000; log = 4677 },
  @{ bairro = 'Copacabana'; pmin = 950001; pmax = 1100000; log = 568 }
)
foreach ($c in $consultasVR) {
  $url = '{0}?{1}&addressNeighborhood={2}&priceMin={3}&priceMax={4}&from=0&size=1&includeFields=search(totalCount)' -f $api, $qb, [Uri]::EscapeDataString($c.bairro), $c.pmin, $c.pmax
  $arq = Join-Path $resp ("vr-total-{0}-{1}-{2}.json" -f $c.bairro, $c.pmin, $c.pmax)
  $code = Baixar $url $arq $hdrVR
  $tc = ''; if ($code -eq '200') { try { $o = Json $arq; $tc = D (D $o 'search') 'totalCount' } catch { $tc = "erro json: $($_.Exception.Message)" } }
  $dif = ''; if ("$tc" -match '^\d+$') { $dif = ('{0:n1} %' -f (100.0 * ([int]$tc - $c.log) / $c.log)) }
  Write-Output ("  VIVAREAL {0} R$ {1}-{2}: HTTP {3} | totalCount agora={4} | log={5} | dif={6}" -f $c.bairro, $c.pmin, $c.pmax, $code, $tc, $c.log, $dif)
  Start-Sleep -Milliseconds 400
}
$urlQA = [string]$crit.sites.QUINTOANDAR.api
$corpo = Join-Path $dados 'corpo-busca-quintoandar.json'
$hdrQA = @('Accept: application/json', 'Content-Type: application/json', 'Origin: https://www.quintoandar.com.br', 'Referer: https://www.quintoandar.com.br/comprar/imovel/ipanema-rio-de-janeiro-rj-brasil/apartamento')
$arq = Join-Path $resp 'qa-total.json'
$code = Baixar $urlQA $arq $hdrQA -PostArquivo $corpo
$tot = ''; $nh = ''; if ($code -eq '200') { try { $o = Json $arq; $hits = D $o 'hits'; $tot = D (D $hits 'total') 'value'; $nh = @(D $hits 'hits').Count } catch { $tot = "erro json: $($_.Exception.Message)" } }
Write-Output ("  QUINTOANDAR viewport (POST corpo-busca-quintoandar.json): HTTP {0} | hits.total.value agora={1} (hits na pagina {2}) | log=101 | dif={3}" -f $code, $tot, $nh, $(if ("$tot" -match '^\d+$') { '{0:n1} %' -f (100.0 * ([int]$tot - 101) / 101) } else { '' }))
$cnm = $crit.sites.CHAVESNAMAO
$filtro = [Uri]::EscapeDataString(('pmin:{0},pmax:{1},amin:{2},amax:{3}' -f $crit.preco_min, $crit.preco_max, $crit.area_util_min, $crit.area_util_max))
foreach ($nome in @('Ipanema_Arpoador', 'Leblon')) {
  $cx = $cnm.caixas.$nome
  $url = '{0}?level1={1}&level2=rj-rio-de-janeiro&mapNorth={2}&mapSouth={3}&mapEast={4}&mapWest={5}&locationScope=area&filtro={6}' -f $cnm.api_mapa, $cnm.level1, ([double]$cx.mapNorth).ToString($inv), ([double]$cx.mapSouth).ToString($inv), ([double]$cx.mapEast).ToString($inv), ([double]$cx.mapWest).ToString($inv), $filtro
  $arq = Join-Path $resp "cnm-mapa-$nome.json"
  $code = Baixar $url $arq @() -Comprimido
  $tr = ''; $ni = ''; if ($code -eq '200') { try { $o = Json $arq; $tr = D $o 'totalResults'; $ni = @(D $o 'items').Count; if ($ni -eq 0) { $ni = @(D $o 'listings').Count } } catch { $tr = "erro json: $($_.Exception.Message)" } }
  $logv = if ($nome -eq 'Leblon') { 133 } else { 603 }
  Write-Output ("  CHAVESNAMAO mapa {0}: HTTP {1} | totalResults agora={2} (itens no 1o lote {3}) | log={4} | dif={5}" -f $nome, $code, $tr, $ni, $logv, $(if ("$tr" -match '^\d+$') { '{0:n1} %' -f (100.0 * ([int]$tr - $logv) / $logv) } else { '' }))
  Start-Sleep -Milliseconds 400
}
foreach ($b in @('ipanema', 'leblon')) {
  $url = '{0}?level1={1}&level2=rj-rio-de-janeiro&level3={2}&filtro={3}&pg=1' -f $cnm.api, $cnm.level1, $b, $filtro
  $arq = Join-Path $resp "cnm-lista-$b.json"
  $code = Baixar $url $arq @() -Comprimido
  $tl = ''; $pb = ''; if ($code -eq '200') { try { $o = Json $arq; $md = D $o 'metadata'; $tl = D $md 'totalListing'; $pb = (@(D $md 'pageBreak') -join ',') } catch { $tl = "erro json: $($_.Exception.Message)" } }
  $logv = if ($b -eq 'leblon') { 76 } else { 251 }
  Write-Output ("  CHAVESNAMAO lista level3={0}: HTTP {1} | metadata.totalListing agora={2} (pageBreak [{3}]) | log={4} | dif={5}" -f $b, $code, $tl, $pb, $logv, $(if ("$tl" -match '^\d+$') { '{0:n1} %' -f (100.0 * ([int]$tl - $logv) / $logv) } else { '' }))
  Start-Sleep -Milliseconds 400
}

# ---------------- ITEM 4: fidelidade ----------------
Write-Output ""
Write-Output "=== ITEM 4: fidelidade ao site (6 linhas sorteadas do item 4 + as 5 SIM do item 6 como reforco) ==="
$amostras = @(Import-Csv -Path (Join-Path $work 'amostras.csv') -Delimiter ';' -Encoding UTF8 | Where-Object { $_.item -in @('4','6') })
$limIptu = 700
$resultados = New-Object System.Collections.Generic.List[object]
function Comparar([string]$chave, [string]$campo, [string]$csv, [string]$site, [string]$nota = '') {
  $ok = ($csv -eq $site)
  if (-not $ok -and $csv -ne '' -and $site -ne '' -and $csv -match '^-?[\d\.]+$' -and $site -match '^-?[\d\.]+$') { try { $ok = ([Math]::Abs([double]::Parse($csv, $inv) - [double]::Parse($site, $inv)) -lt 0.000001) } catch {} }
  $script:resultados.Add([pscustomobject]@{ chave = $chave; campo = $campo; csv = $csv; site = $site; igual = $ok; nota = $nota })
}
function IptuEsperado([string]$cru) {
  if ($cru -eq '' -or $cru -eq '0') { return '' }
  $v = [double]::Parse($cru, $inv); if ($v -le $limIptu) { return ([int][Math]::Round($v)).ToString() } else { return ([int][Math]::Round($v / 12.0)).ToString() } }

foreach ($a in $amostras) {
  $ch = $a.chave; $id = $a.codigo
  Write-Output ("--- {0} (item {1}) | CSV: {2}, {3} | CEP {4} | {5} | {6} m2 | R$ {7} | cond {8} | iptu {9} ({10}) | q{11} b{12} s{13} v{14} | ({15},{16}) {17} | andar '{18}'" -f $ch, $a.item, $a.rua, $a.numero, $a.cep, $a.bairro_site, $a.area_util, $a.preco, $a.condominio_mes, $a.iptu_mes, $a.iptu_informado, $a.quartos, $a.banheiros, $a.suites, $a.vagas, $a.lat, $a.lon, $a.precisao_coord, $a.andar)
  switch ($a.fonte) {
    'VIVAREAL' {
      $inc = 'search(result(listings(listing(id,status,title,pricingInfos,usableAreas,totalAreas,address,updatedAt,createdAt,bedrooms,bathrooms,suites,parkingSpaces,unitTypes,unitSubTypes,unitFloor),account(name))),totalCount)'
      $url = '{0}?id={1}&size=1&includeFields={2}' -f $api, $id, $inc
      $arq = Join-Path $resp "vr-$id.json"
      $code = Baixar $url $arq $hdrVR
      if ($code -ne '200') { Write-Output "  HTTP $code"; Comparar $ch 'http' '200' $code; continue }
      $o = Json $arq; $tc = D (D $o 'search') 'totalCount'
      $ls = @(D (D (D $o 'search') 'result') 'listings')
      if ($ls.Count -eq 0) { Write-Output "  totalCount=${tc}: anuncio nao devolvido"; Comparar $ch 'encontrado' 'sim' 'nao' "totalCount=$tc"; continue }
      $l = D $ls[0] 'listing'; $acc = D $ls[0] 'account'
      $pi = $null; foreach ($p in @(D $l 'pricingInfos')) { if ((D $p 'businessType') -eq 'SALE') { $pi = $p } }; if ($null -eq $pi) { $pi = Primeiro (D $l 'pricingInfos') }
      $addr = D $l 'address'; $pt = D $addr 'point'
      $lat = NumTxt (D $pt 'lat'); $lon = NumTxt (D $pt 'lon'); $prec = 'exata'
      if ($lat -eq '' -or $lon -eq '') { $lat = NumTxt (D $pt 'approximateLat'); $lon = NumTxt (D $pt 'approximateLon'); $prec = 'aproximada' }
      $iptuCru = NumTxt (D $pi 'yearlyIptu'); $per = Txt (D $pi 'iptuPeriod')
      Write-Output ("  site: status={0} | {1}, {2} | CEP {3} | {4} | usableAreas={5} | price={6} | monthlyCondoFee={7} | yearlyIptu={8} iptu={19} iptuPeriod='{9}' | bedrooms={10} bathrooms={11} suites={12} parkingSpaces={13} | point ({14},{15}) [{16}] | account={17} | updatedAt={18} | unitFloor={20}" -f (D $l 'status'), (D $addr 'street'), (D $addr 'streetNumber'), (D $addr 'zipCode'), (D $addr 'neighborhood'), (NumTxt (Primeiro (D $l 'usableAreas'))), (NumTxt (D $pi 'price')), (NumTxt (D $pi 'monthlyCondoFee')), $iptuCru, $per, (NumTxt (Primeiro (D $l 'bedrooms'))), (NumTxt (Primeiro (D $l 'bathrooms'))), (NumTxt (Primeiro (D $l 'suites'))), (NumTxt (Primeiro (D $l 'parkingSpaces'))), $lat, $lon, $prec, (D $acc 'name'), (D $l 'updatedAt'), (NumTxt (D $pi 'iptu')), (NumTxt (D $l 'unitFloor')))
      Comparar $ch 'status' 'ATIVO' $(if ((D $l 'status') -eq 'ACTIVE') { 'ATIVO' } else { "$(D $l 'status')" })
      Comparar $ch 'preco' $a.preco (NumTxt (D $pi 'price'))
      Comparar $ch 'area_util' $a.area_util (NumTxt (Primeiro (D $l 'usableAreas')))
      Comparar $ch 'rua' $a.rua (Txt (D $addr 'street'))
      Comparar $ch 'numero' $a.numero (Txt (D $addr 'streetNumber'))
      Comparar $ch 'cep' $a.cep (Txt (D $addr 'zipCode'))
      Comparar $ch 'bairro_site' $a.bairro_site (Txt (D $addr 'neighborhood'))
      $condo = NumTxt (D $pi 'monthlyCondoFee'); if ($condo -eq '0') { $condo = '' }
      Comparar $ch 'condominio_mes' $a.condominio_mes $condo
      Comparar $ch 'iptu_mes' $a.iptu_mes (IptuEsperado $iptuCru) ("cru={0} rotulo={1} informado='{2}'" -f $iptuCru, $per, $a.iptu_informado)
      Comparar $ch 'quartos' $a.quartos (NumTxt (Primeiro (D $l 'bedrooms')))
      Comparar $ch 'banheiros' $a.banheiros (NumTxt (Primeiro (D $l 'bathrooms')))
      Comparar $ch 'vagas' $a.vagas (NumTxt (Primeiro (D $l 'parkingSpaces')))
      Comparar $ch 'lat' $a.lat $lat; Comparar $ch 'lon' $a.lon $lon; Comparar $ch 'precisao_coord' $a.precisao_coord $prec
      Comparar $ch 'link' 'contem -id-<id>/' $(if ($a.link -like "*-id-$id/*" -or $a.link -like "*-id-$id/") { 'contem -id-<id>/' } else { $a.link }) 'pagina HTML do VivaReal e bloqueada para robos (Cloudflare): so o formato e conferido'
    }
    'QUINTOANDAR' {
      $url = ([string]$crit.sites.QUINTOANDAR.pagina_anuncio) -replace '\{id\}', $id
      $arq = Join-Path $resp "qa-$id.html"
      $code = Baixar $url $arq @() -Seguir
      if ($code -ne '200') { Write-Output "  HTTP $code"; Comparar $ch 'http' '200' $code; continue }
      $html = [IO.File]::ReadAllText($arq, [Text.Encoding]::UTF8)
      $m = [regex]::Match($html, '<script id="__NEXT_DATA__" type="application/json">(.*?)</script>', 'Singleline')
      if (-not $m.Success) { Write-Output "  sem __NEXT_DATA__ (tamanho $($html.Length))"; Comparar $ch 'next_data' 'sim' 'nao'; continue }
      $o = $js.DeserializeObject($m.Groups[1].Value)
      $hi = D (D (D (D (D $o 'props') 'pageProps') 'initialState') 'house') 'houseInfo'
      if ($null -eq $hi -or $null -eq (D $hi 'id')) { Write-Output "  houseInfo vazio (site diz indisponivel?)"; Comparar $ch 'houseInfo' 'sim' 'nao'; continue }
      $ad = D $hi 'address'; $cond = D $hi 'condominium'
      $stSale = ''; $pub = ''; $atu = ''; foreach ($li in @(D $hi 'listings')) { if ((D $li 'businessContext') -eq 'SALE') { $stSale = Txt (D $li 'status'); $pub = Txt (D $li 'firstPublicationDate'); $atu = Txt (D $li 'lastPublicationDate') } }
      $rf = D $hi 'rangeFloor'; $andar = ''; if ($null -ne $rf) { $andar = "$(D $rf 'min')-$(D $rf 'max')" }
      Write-Output ("  site: status={0} listing SALE={1} forSale={2} | {3}, {4} | CEP {5} | {6} | area={7} | salePrice={8} | condoPrice={9} | iptu={10} iptuType={11} | bedrooms={12} bathrooms={13} suites={14} parkingSpaces={15} | ({16},{17}) | rangeFloor={18} | type={19} | fotos={20} | pub={21} atu={22}" -f (D $hi 'status'), $stSale, (D $hi 'forSale'), (D $ad 'street'), (D $cond 'number'), (D $ad 'zipCode'), (D $ad 'neighborhood'), (NumTxt (D $hi 'area')), (NumTxt (D $hi 'salePrice')), (NumTxt (D $hi 'condoPrice')), (NumTxt (D $hi 'iptu')), (D $hi 'iptuType'), (NumTxt (D $hi 'bedrooms')), (NumTxt (D $hi 'bathrooms')), (NumTxt (D $hi 'suites')), (NumTxt (D $hi 'parkingSpaces')), (NumTxt (D $ad 'lat')), (NumTxt (D $ad 'lng')), $andar, (D $hi 'type'), @(D $hi 'photos').Count, $pub, $atu)
      Comparar $ch 'status' 'ATIVO' $(if ($stSale -eq 'publicado') { 'ATIVO' } else { $stSale })
      Comparar $ch 'preco' $a.preco (NumTxt (D $hi 'salePrice'))
      Comparar $ch 'area_util' $a.area_util (NumTxt (D $hi 'area'))
      Comparar $ch 'rua' $a.rua (Txt (D $ad 'street'))
      Comparar $ch 'numero' $a.numero (Txt (D $cond 'number'))
      Comparar $ch 'cep' $a.cep (Txt (D $ad 'zipCode'))
      Comparar $ch 'bairro_site' $a.bairro_site (Txt (D $ad 'neighborhood'))
      $condo = NumTxt (D $hi 'condoPrice'); if ($condo -eq '0') { $condo = '' }
      Comparar $ch 'condominio_mes' $a.condominio_mes $condo
      $ip = NumTxt (D $hi 'iptu'); if ($ip -eq '0') { $ip = '' }
      Comparar $ch 'iptu_mes' $a.iptu_mes $ip ("site iptu={0} (QA ja mensal) informado='{1}'" -f (NumTxt (D $hi 'iptu')), $a.iptu_informado)
      Comparar $ch 'quartos' $a.quartos (NumTxt (D $hi 'bedrooms'))
      Comparar $ch 'banheiros' $a.banheiros (NumTxt (D $hi 'bathrooms'))
      Comparar $ch 'vagas' $a.vagas (NumTxt (D $hi 'parkingSpaces'))
      Comparar $ch 'lat' $a.lat (NumTxt (D $ad 'lat')); Comparar $ch 'lon' $a.lon (NumTxt (D $ad 'lng'))
      Comparar $ch 'andar' $a.andar $andar
      $codeL = Baixar $a.link (Join-Path $resp "qa-link-$id.html") @() -Seguir
      Comparar $ch 'link' '200' $codeL $a.link
    }
    'CHAVESNAMAO' {
      $url = '{0}?id={1}' -f $cnm.api_detalhes, $id
      $arq = Join-Path $resp "cnm-$id.json"
      $code = Baixar $url $arq @() -Comprimido
      if ($code -ne '200') { Write-Output "  HTTP $code"; Comparar $ch 'http' '200' $code; continue }
      $o = Json $arq
      if ($null -eq (D $o 'id')) { Write-Output "  details sem id"; Comparar $ch 'encontrado' 'sim' 'nao'; continue }
      $pr = D $o 'prices'; $ar = D $o 'area'; $loc = D $o 'location'; $st = D $loc 'street'; $geo = D $loc 'geoposition'
      $iptuCru = NumBR (Txt (D $pr 'iptuValue'))
      $garCount = NumTxt (D (D $o 'garages') 'count'); $garMax = NumTxt (D (D $o 'garages') 'max')
      Write-Output ("  site: active={0} status={1} | {2}, {3} | CEP {4} | {5} | area useful={6} total={7} | rawPrice={8} main='{9}' | condominiumFee='{10}' | iptuValue='{11}' | bedrooms={12} bathrooms={13} suites={14} garages count={15} max={16} | geo ({17},{18}) | realtyType={19} | publisher={20} | updatedAt={21} | url={22}" -f (D $o 'active'), (D $o 'status'), (D $st 'name'), (D $st 'addressNumber'), (D $loc 'zipCode'), (D (D $loc 'neighborhood') 'name'), (NumTxt (D $ar 'useful')), (NumTxt (D $ar 'total')), (NumTxt (D $pr 'rawPrice')), (D $pr 'main'), (D $pr 'condominiumFee'), (D $pr 'iptuValue'), (NumTxt (D (D $o 'bedrooms') 'count')), (NumTxt (D (D $o 'bathrooms') 'count')), (NumTxt (D (D $o 'suites') 'count')), $garCount, $garMax, (NumTxt (D $geo 'lat')), (NumTxt (D $geo 'lon')), (D (D $o 'realtyType') 'name'), (D (D $o 'publisher') 'name'), (D $o 'updatedAt'), (D $o 'url'))
      Comparar $ch 'status' 'ATIVO' $(if ((D $o 'active') -eq $true) { 'ATIVO' } else { "active=$(D $o 'active')" })
      Comparar $ch 'preco' $a.preco (NumTxt (D $pr 'rawPrice'))
      Comparar $ch 'area_util' $a.area_util (NumTxt (D $ar 'useful'))
      Comparar $ch 'rua' $a.rua (Txt (D $st 'name')) 'comparacao sem distinguir maiusculas'
      Comparar $ch 'numero' $a.numero (Txt (D $st 'addressNumber'))
      Comparar $ch 'cep' $a.cep (Txt (D $loc 'zipCode'))
      Comparar $ch 'bairro_site' $a.bairro_site (Txt (D (D $loc 'neighborhood') 'name'))
      Comparar $ch 'condominio_mes' $a.condominio_mes (NumBR (Txt (D $pr 'condominiumFee')))
      Comparar $ch 'iptu_mes' $a.iptu_mes (IptuEsperado $iptuCru) ("cru='{0}' informado='{1}'" -f (D $pr 'iptuValue'), $a.iptu_informado)
      Comparar $ch 'quartos' $a.quartos (NumTxt (D (D $o 'bedrooms') 'count'))
      Comparar $ch 'banheiros' $a.banheiros (NumTxt (D (D $o 'bathrooms') 'count'))
      Comparar $ch 'vagas' $a.vagas $garCount
      Comparar $ch 'lat' $a.lat (NumTxt (D $geo 'lat')); Comparar $ch 'lon' $a.lon (NumTxt (D $geo 'lon'))
      $codeL = Baixar $a.link (Join-Path $resp "cnm-link-$id.html") @() -Seguir -Comprimido
      Comparar $ch 'link' '200' $codeL $a.link
    }
  }
  Start-Sleep -Milliseconds 500
}
Write-Output ""
Write-Output "=== ITEM 4: tabela de comparacao ==="
$resultados | ForEach-Object { Write-Output ("  {0} | {1,-14} | csv='{2}' | site='{3}' | {4}{5}" -f $_.chave, $_.campo, $_.csv, $_.site, $(if ($_.igual) { 'OK' } else { 'DIFERENTE' }), $(if ($_.nota) { " | $($_.nota)" } else { '' })) }
$resultados | Export-Csv -Path (Join-Path $work 'fidelidade.csv') -Delimiter ';' -NoTypeInformation -Encoding UTF8
$nDif = @($resultados | Where-Object { -not $_.igual }).Count
Write-Output ("campos comparados: {0} | iguais: {1} | diferentes: {2}" -f $resultados.Count, ($resultados.Count - $nDif), $nDif)
$resultados | Where-Object { -not $_.igual } | ForEach-Object { Write-Output ("  DIFERENTE: {0} {1}: csv='{2}' site='{3}' {4}" -f $_.chave, $_.campo, $_.csv, $_.site, $_.nota) }
