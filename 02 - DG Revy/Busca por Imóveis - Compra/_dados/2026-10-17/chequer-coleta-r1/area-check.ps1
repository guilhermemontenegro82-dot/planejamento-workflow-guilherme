$ErrorActionPreference='Stop'
$r='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra'; $d="$r\_dados\2026-10-17"; $w="$d\chequer-coleta-r1"
. "$r\Skills\scripts\area.ps1"
Import-Poligonos -Pasta "$r\Áreas de interesse\poligonos" | Out-Null
$inv=[Globalization.CultureInfo]::InvariantCulture
function ToN($s){ if([string]::IsNullOrWhiteSpace($s)){return $null}; [double]::Parse($s,$inv) }
$c=Import-Csv "$d\coleta.csv" -Delimiter ';' -Encoding UTF8
$out=@(); $naoRecomp=0; $dif=@()
foreach($x in $c){
  $prec=$x.precisao_coord
  $temC = ($x.lat -ne '' -and $x.lon -ne '' -and $prec -in 'exata','aproximada')
  $lista=$null; $sit=''
  if($x.rua){ $lista = Test-RuaNaLista -Rua $x.rua -Numero $x.numero; $sit=$lista.situacao }
  $rec=''
  if($temC){
    $res = Resolve-DentroArea -Lat (ToN $x.lat) -Lon (ToN $x.lon) -PrecisaoCoord $prec -Rua $x.rua -Numero $x.numero -BairroSite $x.bairro_site
    $rec=$res.dentro_area
    if($rec -ne $x.dentro_area){ $dif += "$($x.chave): coleta=$($x.dentro_area) recomputado=$rec | $($x.rua) $($x.numero) | $($x.motivo_area) || $($res.motivo_area)" }
  } else { $naoRecomp++ }
  $out += [pscustomobject]@{ chave=$x.chave; rua=$x.rua; numero=$x.numero; situacao=$sit; dentro=$x.dentro_area; recomp=$rec; prec=$prec; motivo=$x.motivo_area; fonte=$x.fonte }
}
"linhas $($c.Count); sem recomputo (sem coordenada exata/aprox): $naoRecomp; divergencias do recomputo: $($dif.Count)"
$dif | Select -First 15
"--- situacao da rua x dentro_area"
$out | Group situacao,dentro | Sort Name | %{ "$($_.Name): $($_.Count)" }
"--- ruas excluidas com dentro != NAO"
$ex=@($out | ?{ $_.situacao -eq 'excluída' -and $_.dentro -ne 'NAO' }); "count $($ex.Count)"; $ex | Select -First 10 | ft -AutoSize | Out-String -Width 250
"--- ruas excluidas total (todas NAO): " + @($out | ?{ $_.situacao -eq 'excluída' }).Count
$out | Export-Csv "$w\area-out.csv" -Delimiter ';' -NoTypeInformation -Encoding UTF8
