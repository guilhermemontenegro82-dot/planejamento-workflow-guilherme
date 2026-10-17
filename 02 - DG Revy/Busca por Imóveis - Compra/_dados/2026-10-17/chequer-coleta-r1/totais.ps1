$ErrorActionPreference='Continue'
$r='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $w="$r\_dados\2026-10-17\chequer-coleta-r1"
$curl="$env:SystemRoot\System32\curl.exe"
$ua='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36'
$base='https://glue-api.vivareal.com/v2/listings?addressState=Rio%20de%20Janeiro&addressCity=Rio%20de%20Janeiro&addressZone=Zona%20Sul&addressType=neighborhood&business=SALE&listingType=USED&usableAreasMin=35&usableAreasMax=70&unitTypes=APARTMENT,KITNET,PENTHOUSE,FLAT&unitTypesV3=APARTMENT,KITNET,PENTHOUSE,FLAT&unitSubTypes=UnitSubType_NONE,DUPLEX,LOFT,STUDIO,TRIPLEX&usageTypes=RESIDENTIAL&sort=createdAt%20ASC'
foreach($t in @(@('Ipanema',500000,1100000),@('Leblon',500000,1100000),@('Copacabana',950001,1100000))){
  $url="$base&addressNeighborhood=$($t[0])&priceMin=$($t[1])&priceMax=$($t[2])&from=0&size=1&includeFields=search(result(listings(listing(id))),totalCount)"
  $o="$w\tot-vr-$($t[0]).json"
  $c=& $curl -s -m 40 -A $ua -H 'x-domain: www.vivareal.com.br' -o $o -w '%{http_code}' $url
  "VR $($t[0]) $($t[1])-$($t[2]) HTTP $c : " + (Get-Content $o -Raw).Substring(0,[Math]::Min(200,(Get-Content $o -Raw).Length))
  Start-Sleep -Milliseconds 500
}
# QuintoAndar
$o="$w\tot-qa.json"
$c=& $curl -s -m 40 -A $ua -H 'Content-Type: application/json' -X POST --data-binary "@$r\_dados\2026-10-17\corpo-busca-quintoandar.json" -o $o -w '%{http_code}' 'https://apigw.prod.quintoandar.com.br/house-listing-search/v2/search/list'
$txt=Get-Content $o -Raw -Encoding UTF8
"QA HTTP $c : len $($txt.Length)"
if($txt -match '"total"\s*:\s*\{[^}]*\}'){ $Matches[0] } else { $txt.Substring(0,[Math]::Min(300,$txt.Length)) }
# CNM mapa
$fil=[uri]::EscapeDataString('pmin:500000,pmax:1100000,amin:35,amax:70')
$cx=@{ 'Ipanema_Arpoador'='mapNorth=-22.97439&mapSouth=-22.99782&mapEast=-43.186&mapWest=-43.22307'; 'Leblon'='mapNorth=-22.9745&mapSouth=-22.9925&mapEast=-43.2125&mapWest=-43.239' }
foreach($k in $cx.Keys){
  $o="$w\tot-cnm-$k.json"
  $c=& $curl -s -m 40 -A $ua --compressed -o $o -w '%{http_code}' "https://www.chavesnamao.com.br/api/realestate/search-map-items/?level1=imoveis-a-venda&level2=rj-rio-de-janeiro&$($cx[$k])&locationScope=area&filtro=$fil"
  $txt=Get-Content $o -Raw -Encoding UTF8
  $m=[regex]::Match($txt,'"totalResults"\s*:\s*\d+')
  "CNM $k HTTP $c : $($m.Value)"
}
# CNM lista level3
foreach($b in 'ipanema','leblon'){
  $o="$w\tot-cnm-l3-$b.json"
  $c=& $curl -s -m 40 -A $ua --compressed -o $o -w '%{http_code}' "https://www.chavesnamao.com.br/api/realestate/listing/items/?level1=imoveis-a-venda&level2=rj-rio-de-janeiro&level3=$b&filtro=$fil&pg=1"
  $txt=Get-Content $o -Raw -Encoding UTF8
  $m=[regex]::Match($txt,'"totalListing"\s*:\s*\d+')
  "CNM l3 $b HTTP $c : $($m.Value)"
}
