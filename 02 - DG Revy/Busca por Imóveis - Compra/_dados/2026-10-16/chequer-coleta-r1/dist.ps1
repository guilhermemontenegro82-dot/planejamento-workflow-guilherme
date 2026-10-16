$raiz='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$raiz\_dados\2026-10-16"
. "$raiz\Skills\scripts\area.ps1"
$b=Import-Csv "$d\base-anterior.csv" -Delimiter ';' -Encoding UTF8
$c=Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8
Import-Poligonos | Out-Null
$an = (AreaPoligonosCarregados)['Ipanema'].anel
foreach($k in 'VIVAREAL_2833584716','VIVAREAL_2889467079'){ $r=$b|?{$_.chave -eq $k}; "BASE $k lat=$($r.lat) lon=$($r.lon) prec=$($r.precisao_coord) dist=" + (Get-DistanciaBordaMetros -Lat ([double]::Parse($r.lat,[cultureinfo]::InvariantCulture)) -Lon ([double]::Parse($r.lon,[cultureinfo]::InvariantCulture)) -Anel $an) }
foreach($k in 'VIVAREAL_2904051000','VIVAREAL_2909612068'){ $r=$c|?{$_.chave -eq $k}; "HOJE $k lat=$($r.lat) lon=$($r.lon) prec=$($r.precisao_coord) dist=" + (Get-DistanciaBordaMetros -Lat ([double]::Parse($r.lat,[cultureinfo]::InvariantCulture)) -Lon ([double]::Parse($r.lon,[cultureinfo]::InvariantCulture)) -Anel $an) }