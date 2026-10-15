$ErrorActionPreference = 'Stop'
$raiz = 'D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'
$w = "$raiz\_dados\2026-10-15\chequer-coleta-r1"
. "$raiz\Skills\scripts\area.ps1"
foreach ($arq in 'amostra-sim.csv','amostra-nao.csv') {
  "=== $arq"
  foreach ($r in (Import-Csv "$w\$arq" -Delimiter ';' -Encoding UTF8)) {
    $lista = if ($r.rua -ne '') { Test-RuaNaLista -Rua $r.rua -Numero $r.numero } else { $null }
    $res = Resolve-DentroArea -Lat $r.lat -Lon $r.lon -PrecisaoCoord $r.precisao_coord -Rua $r.rua -Numero $r.numero -BairroSite $r.bairro_site
    "  $($r.chave) | $($r.rua), $($r.numero) | lista: situacao=$($lista.situacao) linha=$($lista.linha.rua)/$($lista.linha.faixa)/$($lista.linha.situacao)"
    "     consolidador: $($r.dentro_area) | $($r.motivo_area) | $($r.poligono)"
    "     modulo agora : $($res.dentro_area) | $($res.motivo_area) | $($res.poligono) | dist=$($res.distancia_m) passo=$($res.passo)"
    "     IGUAL=$($res.dentro_area -eq $r.dentro_area)"
  }
}
