$raiz='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$raiz\_dados\2026-10-16"
. "$raiz\Skills\scripts\area.ps1"
$c=Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8
$out=foreach($r in $c){
  $l = if($r.rua){ Test-RuaNaLista -Rua $r.rua -Numero $r.numero } else { $null }
  $res = Resolve-DentroArea -Lat $r.lat -Lon $r.lon -PrecisaoCoord $r.precisao_coord -Rua $r.rua -Numero $r.numero -BairroSite $r.bairro_site
  [pscustomobject]@{chave=$r.chave;rua=$r.rua;numero=$r.numero;prec=$r.precisao_coord;da=$r.dentro_area;mot=$r.motivo_area;sit=$(if($l){$l.situacao}else{'sem rua'});modulo=$res.dentro_area;mmot=$res.motivo_area}
}
$out | Export-Csv "$d\chequer-coleta-r1\area-recalc.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8