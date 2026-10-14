$ErrorActionPreference='Stop'
$inv=[Globalization.CultureInfo]::InvariantCulture
$d='D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra\_dados'
$w="$d\2026-10-14\chequer-planilha-r1"
$rod='2026-10-14'
$base=@(Import-Csv -Delimiter ';' -Encoding UTF8 -Path "$d\base.csv"); $bh=@{}; foreach($r in $base){$bh[$r.chave]=$r}
$vals=[IO.File]::ReadAllLines("$w\planilha-valores.tsv",[Text.Encoding]::UTF8)
$fors=[IO.File]::ReadAllLines("$w\planilha-formulas.tsv",[Text.Encoding]::UTF8)
$cores=@([IO.File]::ReadAllLines("$w\planilha-cores.tsv",[Text.Encoding]::UTF8) | select -Skip 1)
function FaixaM2($v0){ if($v0 -eq $null){return ''}; $v=$v0; if($v -lt 10000){'1 · até 10 mil/m²'}elseif($v -lt 12000){'2 · 10 a 12 mil/m²'}elseif($v -lt 14000){'3 · 12 a 14 mil/m²'}elseif($v -lt 16000){'4 · 14 a 16 mil/m²'}elseif($v -lt 18000){'5 · 16 a 18 mil/m²'}elseif($v -lt 20000){'6 · 18 a 20 mil/m²'}elseif($v -lt 25000){'7 · 20 a 25 mil/m²'}else{'8 · acima de 25 mil/m²'} }
function FaixaPreco($v){ if($v -lt 500000 -or $v -gt 1100000){'7 · fora de 500 mil a 1,1 mi'}elseif($v -lt 600000){'1 · 500 a 600 mil'}elseif($v -lt 700000){'2 · 600 a 700 mil'}elseif($v -lt 800000){'3 · 700 a 800 mil'}elseif($v -lt 900000){'4 · 800 a 900 mil'}elseif($v -lt 1000000){'5 · 900 mil a 1 mi'}else{'6 · 1 a 1,1 mi'} }
function FaixaArea($v){ if($v -lt 35 -or $v -gt 70){'7 · fora de 35 a 70 m²'}elseif($v -lt 40){'1 · 35 a 40 m²'}elseif($v -lt 45){'2 · 40 a 45 m²'}elseif($v -lt 50){'3 · 45 a 50 m²'}elseif($v -lt 55){'4 · 50 a 55 m²'}elseif($v -lt 60){'5 · 55 a 60 m²'}else{'6 · 60 a 70 m²'} }
$err=@(); $nF=0; $nChk=0; $novoSet=@{}
$colorStat=@{}
for($i=4;$i -lt $vals.Count;$i++){
  $r=$vals[$i] -split "`t",38; $f=$fors[$i] -split "`t",38; $ln=$i+1; $ch=$r[36]
  $c=$cores[$i-4] -split "`t"
  # formulas
  $ex=$ln
  if($f[11] -ne "=IF(AND(ISNUMBER(J$ln),ISNUMBER(K$ln),K$ln>0),J$ln/K$ln,`"`")"){ $err+="L$ln VALOR/M2 formula: [$($f[11])]" }
  if($f[14] -ne "=IF(COUNT(M${ln}:N$ln)=0,`"`",SUM(M${ln}:N$ln))"){ $err+="L$ln CUSTO formula: [$($f[14])]" }
  if($f[18] -notmatch '^=IF\(AND\(ISNUMBER\(J'+$ln+'\),ISNUMBER\(K'+$ln+'\),ISNUMBER\(L'+$ln+'\)'){ $err+="L$ln FILTRO formula: [$($f[18])]" }
  $pr=$null;$ar=$null
  if($r[9] -ne ''){$pr=[double]::Parse($r[9],$inv)}; if($r[10] -ne ''){$ar=[double]::Parse($r[10],$inv)}
  # valor L
  $expL = if($pr -ne $null -and $ar -ne $null -and $ar -gt 0){ $pr/$ar } else { $null }
  if($expL -ne $null){ if($r[11] -eq '' -or [math]::Abs([double]::Parse($r[11],$inv)-$expL) -gt 0.01){ $err+="L$ln L=$($r[11]) esperado $expL" } } else { if($r[11] -ne ''){ $err+="L$ln L=$($r[11]) deveria ser vazio" } }
  $m=0;$n2=0;$cnt=0; if($r[12] -ne ''){$m=[double]::Parse($r[12],$inv);$cnt++}; if($r[13] -ne ''){$n2=[double]::Parse($r[13],$inv);$cnt++}
  if($cnt -eq 0){ if($r[14] -ne ''){ $err+="L$ln O=$($r[14]) deveria vazio" } } else { if($r[14] -eq '' -or [math]::Abs([double]::Parse($r[14],$inv)-($m+$n2)) -gt 0.01){ $err+="L$ln O=$($r[14]) esperado $($m+$n2)" } }
  # filtro
  $expS = if($pr -ne $null -and $ar -ne $null -and $expL -ne $null){ '✓' } else { '' }
  if($r[18] -ne $expS){ $err+="L$ln FILTRO=[$($r[18])] esperado [$expS]" }
  # faixas
  if($expL -ne $null){
    if($r[15] -ne (FaixaM2 $expL)){ $err+="L$ln FAIXA M2=[$($r[15])] esperado [$(FaixaM2 $expL)]" }
  } elseif($r[15] -ne ''){ $err+="L$ln FAIXA M2 deveria vazio" }
  if($pr -ne $null){ if($r[16] -ne (FaixaPreco $pr)){ $err+="L$ln FAIXA PRECO=[$($r[16])] esperado [$(FaixaPreco $pr)]" } } elseif($r[16] -ne ''){ $err+="L$ln FAIXA PRECO deveria vazio" }
  if($ar -ne $null){ if($r[17] -ne (FaixaArea $ar)){ $err+="L$ln FAIXA AREA=[$($r[17])] esperado [$(FaixaArea $ar)]" } } elseif($r[17] -ne ''){ $err+="L$ln FAIXA AREA deveria vazio" }
  # cores: corA(1) corB(2) corC? -> cols: linha, corA, corB, corE, corJ, corL, corAI(link)
  $b=$bh[$ch]; $st=$r[1]
  $key="$st|A=$($c[1])|B=$($c[2])|C?"; 
  $k2="$st/$($b.dentro_area)|A=$($c[1])|B=$($c[2])"
  if(-not $colorStat.ContainsKey($k2)){$colorStat[$k2]=0}; $colorStat[$k2]++
  if($r[34] -ne '' -and $f[34] -notmatch '^=HYPERLINK' ){ $err+="L$ln LINK sem HYPERLINK" }
  if($r[34] -eq '' -and $b.status -eq 'ATIVO'){ $err+="L$ln link vazio ATIVO" }
}
"erros formulas/valores/faixas: $($err.Count)"; $err | select -First 30
"-- cor por status/dentro_area (BGR int; 15132390=cinza230; 13561798=verde NOVO; 10284031=amarelo; 16777215 branco; -4142 sem cor?)"
$colorStat.GetEnumerator() | sort Name | %{ "$($_.Name) : $($_.Value)" }
