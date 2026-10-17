$r='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $w="$r\_dados\2026-10-17\chequer-coleta-r1"
$curl="$env:SystemRoot\System32\curl.exe"
$ua='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36'
# VivaReal por id
foreach($id in '2916968174','2917286750'){
  $o="$w\vr-$id.json"
  $inc='search(result(listings(listing(id,status,address,pricingInfos,usableAreas,bedrooms,bathrooms,suites,parkingSpaces,unitFloor,updatedAt))),totalCount)'
  $c=& $curl -s -m 40 -A $ua -H 'x-domain: www.vivareal.com.br' -o $o -w '%{http_code}' "https://glue-api.vivareal.com/v2/listings?id=$id&size=1&includeFields=$inc"
  "== VR $id HTTP $c"; Get-Content $o -Raw -Encoding UTF8
}
# CNM details
foreach($id in '30386860','24341211'){
  $o="$w\cnm-$id.json"
  $c=& $curl -s -m 40 -A $ua --compressed -o $o -w '%{http_code}' "https://www.chavesnamao.com.br/api/realestate/details/?id=$id"
  "== CNM $id HTTP $c len " + (Get-Item $o).Length
}
# QA pages
foreach($id in '895762104','894994188'){
  $o="$w\qa-$id.html"
  $c=& $curl -s -m 40 -L -A $ua -o $o -w '%{http_code}' "https://www.quintoandar.com.br/imovel/$id/comprar"
  "== QA $id HTTP $c len " + (Get-Item $o).Length
}
