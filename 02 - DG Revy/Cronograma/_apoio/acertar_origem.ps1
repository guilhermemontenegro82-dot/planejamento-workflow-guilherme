# =====================================================================
#  Acerta um cronograma revisado: colunas Inicio/Termino/Semanas,
#  cabecalho A2 e legenda passam a refletir as BARRAS da grade.
#  Uso:  .\acertar_origem.ps1 -Obra RB
#  Backup em _apoio\<arquivo> (backup antes do acerto).xlsx
# =====================================================================
param([Parameter(Mandatory=$true)][ValidateSet('GS','PD','RB','VP')][string]$Obra)

$ErrorActionPreference = 'Stop'
$root = "D:\12- Claude - works\02 - DG Revy\Cronograma"
$ap   = Join-Path $root "_apoio"

$CRONO = @{
  GS = 'cronograma_gustavo_sampaio_403 - R02.xlsx'
  RB = 'cronograma_rainha_belgica_3 - R01.xlsx'
  VP = 'cronograma_visconde_piraja_452 - R01.xlsx'
  PD = 'cronograma_prudente_614_1R01.xlsx'
}
$src = Join-Path $root "Cronograma Físico\$($CRONO[$Obra])"
$bkp = Join-Path $ap ([IO.Path]::GetFileNameWithoutExtension($src) + " (backup antes do acerto).xlsx")

$COR_PREV = 15849134   # #AED6F1 previsto
$COR_REAL = 13995347   # #538DD5 realizado
function SetV($rng, $v) { [void]$rng.GetType().InvokeMember('Value2','SetProperty',$null,$rng,@($v)) }

Copy-Item -LiteralPath $src -Destination $bkp -Force
$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
$wb = $xl.Workbooks.Open($src)
$ws = $wb.Worksheets.Item(1)

$nSem = $ws.UsedRange.Columns.Count - 5
# etapas: da linha 5 ate a primeira sem numero na coluna A (18 desde a etapa
# Ar Condicionado, 03/11/2026); legenda e observacao vem logo abaixo
$ult = 4
for ($r = 5; $r -le 60; $r++) { if ($ws.Cells.Item($r,1).Value2 -is [double]) { $ult = $r } else { break } }
$rotS1 = (([string]$ws.Cells.Item(4,6).Text) -split "`n")[-1].Trim()
# ano vem da menor data de inicio ja registrada nas colunas C
$anos = @()
for ($r=5; $r -le $ult; $r++) { $t = [string]$ws.Cells.Item($r,3).Text; if ($t -match '/(\d{4})$') { $anos += [int]$Matches[1] } }
$ano = ($anos | Sort-Object)[0]
$iniObra = [datetime]::ParseExact("$rotS1/$ano", "dd/MM/yyyy", [System.Globalization.CultureInfo]::InvariantCulture)
function IniSem([int]$k) { return $iniObra.AddDays(7*($k-1)) }
function FimSem([int]$k) { return $iniObra.AddDays(7*($k-1) + 4) }   # sexta-feira

# As colunas C e D guardam a data como TEXTO. O setter Value2 do COM interpreta
# string de data em en-US, o que trocaria dia por mes (03/08 -> 8 de marco).
$ws.Range("C5:D$ult").NumberFormatLocal = "@"

$log = @(); $descont = @(); $semBarra = @()
for ($r = 5; $r -le $ult; $r++) {
  $n = $ws.Cells.Item($r,1).Value2
  if ($null -eq $n) { continue }
  $nome = ([string]$ws.Cells.Item($r,2).Value2).Trim()
  $wk = @()
  for ($k = 1; $k -le $nSem; $k++) {
    $cor = [string]$ws.Cells.Item($r, 5+$k).Interior.Color
    if ($cor -eq [string]$COR_REAL -or $cor -eq [string]$COR_PREV) { $wk += $k }
  }
  # item sem nenhuma celula pintada: nao ha o que ler da grade, as colunas de
  # data ficam como estavam e o caso e reportado no fim para decisao humana.
  # vermelho (255) = etapa suspensa/em estudo marcada pela coordenacao: nao e barra,
  # e as colunas de data ficam como estao ate a decisao
  $temVerm = $false
  for ($k = 1; $k -le $nSem; $k++) { if ([int64]$ws.Cells.Item($r, 5+$k).Interior.Color -eq 255) { $temVerm = $true } }
  if ($wk.Count -eq 0) { $semBarra += ("{0}. {1}{2}" -f [int]$n, $nome, $(if ($temVerm) { " [marcada em VERMELHO: suspensa/em estudo]" } else { "" })); continue }
  $antes = "$($ws.Cells.Item($r,3).Text) a $($ws.Cells.Item($r,4).Text) ($($ws.Cells.Item($r,5).Text)s)"
  $novoC = (IniSem $wk[0]).ToString("dd/MM/yyyy")
  $novoD = (FimSem $wk[-1]).ToString("dd/MM/yyyy")
  SetV $ws.Cells.Item($r,3) ($novoC)
  SetV $ws.Cells.Item($r,4) ($novoD)
  SetV $ws.Cells.Item($r,5) ([double]$wk.Count)
  $gap = $false
  for ($i=1; $i -lt $wk.Count; $i++) { if ($wk[$i] -ne $wk[$i-1] + 1) { $gap = $true } }
  if ($gap) { $descont += $nome }
  $depois = "$novoC a $novoD ($($wk.Count)s)"
  if ($antes -ne $depois) { $log += ("{0,2}. {1,-36} {2}  ->  {3}{4}" -f [int]$n, $nome, $antes, $depois, $(if($gap){"  [descontinuo]"}else{""})) }
}

# ---- cabecalho A2, reconstruido a partir da grade ----
$a2Antes = [string]$ws.Range("A2").Value2
# "... - R02" e "..._1R01" (Prudente, sem o hifen) precisam casar os dois
$rev = if ([IO.Path]::GetFileNameWithoutExtension($src) -match '(R\d+)\s*$') { $Matches[1] } else { "" }
$segs = @(($a2Antes -split '\|') | ForEach-Object { $_.Trim() } | Where-Object { $_ -match 'Área|Produtividade|⚠' })
$segs += if ($rev) { "Prazo: $nSem semanas (revisão $rev)" } else { "Prazo: $nSem semanas" }
$segs += "Início: " + $iniObra.ToString("dd/MM/yyyy")
$segs += "Término previsto: " + (FimSem $nSem).ToString("dd/MM/yyyy")
$a2Novo = $segs -join "   |   "
SetV $ws.Range("A2") ($a2Novo)

# ---- legenda com as duas cores ----
$fonte = $ws.Cells.Item(5,2).Font.Name
$rLeg = $ult + 2
SetV $ws.Cells.Item($rLeg,1) ("LEGENDA:")
$ws.Cells.Item($rLeg,1).Font.Bold = $true
$ws.Cells.Item($rLeg,1).Font.Name = $fonte
foreach ($par in @(@($rLeg, $COR_PREV, "Previsto"), @(($rLeg+1), $COR_REAL, "Realizado"))) {
  $lin = $par[0]
  SetV $ws.Cells.Item($lin,2) ("  ")
  $ws.Cells.Item($lin,2).Interior.Color = $par[1]
  SetV $ws.Cells.Item($lin,3) ($par[2])
  $ws.Cells.Item($lin,3).HorizontalAlignment = -4131
  $ws.Cells.Item($lin,3).Font.Name = $fonte
  $ws.Cells.Item($lin,3).Font.Size = 10
  $ws.Rows.Item($lin).RowHeight = 14.4
}

# ---- nota sobre etapas descontinuas ----
$rObs = $ult + 5
if ($descont.Count -gt 0) {
  SetV $ws.Cells.Item($rObs,1) ("Obs.: " + ($descont -join " e ") + " têm execução descontínua na grade; a coluna Semanas conta apenas as semanas com barra, e não o intervalo entre início e término.")
  $ws.Cells.Item($rObs,1).Font.Italic = $true
  $ws.Cells.Item($rObs,1).Font.Size = 9
}

$wb.Save(); $wb.Close($false); $xl.Quit()

"=== ACERTO DA ORIGEM - $($CRONO[$Obra]) ==="
"grade: $nSem semanas, S1 em " + $iniObra.ToString("dd/MM/yyyy") + ", termino " + (FimSem $nSem).ToString("dd/MM/yyyy")
""
"cabecalho A2:"
"   antes: $a2Antes"
"   agora: $a2Novo"
""
"linhas alteradas ($($log.Count)):"
$log | ForEach-Object { "   $_" }
""
"etapas descontinuas: " + $(if ($descont.Count) { $descont -join ", " } else { "nenhuma" })
"itens SEM BARRA na grade (datas mantidas como estavam): " + $(if ($semBarra.Count) { $semBarra -join " ; " } else { "nenhum" })
"legenda: entradas 'Previsto' e 'Realizado' gravadas nas linhas $rLeg e $($rLeg+1)"
"backup: $bkp"
