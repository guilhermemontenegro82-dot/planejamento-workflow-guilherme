$ErrorActionPreference='Stop'
$inv=[Globalization.CultureInfo]::InvariantCulture
$d='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados'
$w="$d\2026-10-14\chequer-planilha-r1"
$rod='2026-10-14'
$base=@(Import-Csv -Delimiter ';' -Encoding UTF8 -Path "$d\base.csv")
$bh=@{}; foreach($r in $base){$bh[$r.chave]=$r}
$vals=[IO.File]::ReadAllLines("$w\planilha-valores.tsv",[Text.Encoding]::UTF8)
$fors=[IO.File]::ReadAllLines("$w\planilha-formulas.tsv",[Text.Encoding]::UTF8)
"linhas tsv: $($vals.Count)"
$rows=@(); $frows=@()
for($i=4;$i -lt $vals.Count;$i++){ if($vals[$i].Trim() -eq ''){continue}; $rows+=,($vals[$i] -split "`t",38); $frows+=,($fors[$i] -split "`t",38) }
"linhas de dados: $($rows.Count)"
function dt($s){ if($s -eq ''){return ''}; ([DateTime]::FromOADate([double]::Parse($s,$inv))).ToString('yyyy-MM-dd') }
$seen=@{}; $err=@()
$ord=@(); 
for($i=0;$i -lt $rows.Count;$i++){
  $r=$rows[$i]; $f=$frows[$i]; $ln=$i+5
  $ch=$r[36]
  if($seen.ContainsKey($ch)){$err+="DUP chave planilha $ch"}; $seen[$ch]=$ln
  if(-not $bh.ContainsKey($ch)){ $err+="L$ln chave $ch nao esta na base"; continue }
  $b=$bh[$ch]
  $ord+=$r[1]
  function num($s){ if($s -eq ''){''}else{ [double]::Parse($s,$inv).ToString('0.####',$inv) } }
  function numb($s){ if($s -eq ''){''}else{ [double]::Parse($s,$inv).ToString('0.####',$inv) } }
  if((num $r[9]) -ne (numb $b.preco)){ $err+="L$ln $ch PRECO plan=$($r[9]) base=$($b.preco)" }
  if((num $r[10]) -ne (numb $b.area_util)){ $err+="L$ln $ch AREA plan=$($r[10]) base=$($b.area_util)" }
  if((num $r[12]) -ne (numb $b.condominio_mes)){ $err+="L$ln $ch COND plan=$($r[12]) base=$($b.condominio_mes)" }
  if((num $r[13]) -ne (numb $b.iptu_mes)){ $err+="L$ln $ch IPTU plan=$($r[13]) base=$($b.iptu_mes)" }
  if($r[1] -ne $b.status){ $err+="L$ln $ch STATUS plan=$($r[1]) base=$($b.status)" }
  if($r[2] -ne $b.dentro_area){ $err+="L$ln $ch AREAINT plan=$($r[2]) base=$($b.dentro_area)" }
  if((dt $r[26]) -ne $b.primeira_captura){ $err+="L$ln $ch 1CAP plan=$(dt $r[26]) base=$($b.primeira_captura)" }
  if((dt $r[27]) -ne $b.ultima_verificacao){ $err+="L$ln $ch ULTVER plan=$(dt $r[27]) base=$($b.ultima_verificacao)" }
  if((dt $r[30]) -ne $b.removido_em){ $err+="L$ln $ch REMOV plan=$(dt $r[30]) base=$($b.removido_em)" }
  if((dt $r[29]) -ne $b.preco_alterado_em){ $err+="L$ln $ch MUDPRECO plan=$(dt $r[29]) base=$($b.preco_alterado_em)" }
  if((num $r[28]) -ne (numb $b.preco_anterior)){ $err+="L$ln $ch PRECOANT plan=$($r[28]) base=$($b.preco_anterior)" }
  # bairro
  $bexp=$b.bairro -replace '^Ipanema/Arpoador$','Arpoador (Copacabana)'
  if($r[4] -ne $bexp){ $err+="L$ln $ch BAIRRO plan=$($r[4]) base=$($b.bairro)" }
  # endereco
  $endexp = if($b.rua){ if($b.numero){"$($b.rua), $($b.numero)"}else{"$($b.rua), s/nº"} } else {''}
  if($r[5] -ne $endexp){ $err+="L$ln $ch ENDERECO plan=[$($r[5])] esperado=[$endexp]" }
  if($r[6] -ne $b.rua){ $err+="L$ln $ch RUA plan=[$($r[6])] base=[$($b.rua)]" }
  if($r[7] -ne $b.cep){ $err+="L$ln $ch CEP plan=[$($r[7])] base=[$($b.cep)]" }
  # link
  $m=[regex]::Match($f[34],'^=HYPERLINK\("([^"]*)"'); $url= if($m.Success){$m.Groups[1].Value}else{$f[34]}
  if($url -ne $b.link){ $err+="L$ln $ch LINK plan=[$url] base=[$($b.link)]" }
  $m2=[regex]::Match($f[35],'^=HYPERLINK\("([^"]*)"'); $url2= if($m2.Success){$m2.Groups[1].Value}else{$f[35]}
  if($url2 -ne $b.link_alt){ $err+="L$ln $ch LINKZAP plan=[$url2] base=[$($b.link_alt)]" }
  # manuais
  if($r[32] -ne $b.avaliacao_socios -or $r[33] -ne $b.observacoes){ $err+="L$ln $ch MANUAIS plan=[$($r[32])|$($r[33])] base=[$($b.avaliacao_socios)|$($b.observacoes)]" }
  # quartos etc
  foreach($p in @(@(19,'quartos'),@(20,'banheiros'),@(21,'vagas'))){ if((num $r[$p[0]]) -ne (numb $b.($p[1]))){ $err+="L$ln $ch $($p[1]) plan=$($r[$p[0]]) base=$($b.($p[1]))" } }
  if($r[22] -ne $b.andar){ $err+="L$ln $ch ANDAR plan=$($r[22]) base=$($b.andar)" }
  # tipo
  if($r[8] -ne $b.tipo){ $err+="L$ln $ch TIPO plan=$($r[8]) base=$($b.tipo)" }
  # formula L,O
  $v=$null
}
"chaves planilha unicas: $($seen.Count); base: $($bh.Count); chaves base faltando na planilha: " + @($base | ?{ -not $seen.ContainsKey($_.chave) }).Count
"diferencas planilha x base: $($err.Count)"
$err | select -First 40
# ordem
$s=($ord -join ',')
$trans=@(); for($i=1;$i -lt $ord.Count;$i++){ if($ord[$i] -ne $ord[$i-1]){ $trans+="$($ord[$i-1])->$($ord[$i]) @L$($i+5)" } }
"transicoes de status: " + ($trans -join ' ; ')
