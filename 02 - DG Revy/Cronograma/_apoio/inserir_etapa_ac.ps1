# =====================================================================
#  Insere a etapa "Ar Condicionado" logo abaixo de Instalacoes Eletricas
#  (item 5) e renumera as seguintes (5..17 -> 6..18). Decisao do
#  Guilherme em 03/11/2026: separar AC de Eletrica no fisico e no FxF.
#  Uso:  .\inserir_etapa_ac.ps1 -Obra RB
#  Nao mexe em celula pintada (barra, vermelho): so refaz a faixa zebrada
#  das celulas vazias que trocaram de paridade com a insercao.
# =====================================================================
param([Parameter(Mandatory=$true)][ValidateSet('GS','PD','RB','VP')][string]$Obra)

$ErrorActionPreference = 'Stop'
$root = "D:\12- Claude - works\02 - DG Revy\Cronograma"
$CRONO = @{
  GS = 'cronograma_gustavo_sampaio_403 - R02.xlsx'
  RB = 'cronograma_rainha_belgica_3 - R01.xlsx'
  VP = 'cronograma_visconde_piraja_452 - R01.xlsx'
  PD = 'cronograma_prudente_614_1R01.xlsx'
}
# semanas da etapa nova, lidas da planilha financeira (lancamentos do Ronaldo e
# compra dos aparelhos) e confirmadas por ele: os aparelhos da Rainha e do
# Visconde ja estao instalados
$BARRAS = @{
  GS = @{ Real = @(8);          Prev = @(19) }   # infra 03/09; aparelhos junto com Acab. Eletricos
  PD = @{ Real = @(7,8,9,10);   Prev = @(24) }   # infra 12/08 a 03/09; aparelhos junto com Acab. Eletricos
  RB = @{ Real = @(5,9,21);     Prev = @() }     # infra 29/06 e 27/07; aparelhos na ultima semana de Acab. Eletricos
  VP = @{ Real = @(17);         Prev = @() }     # carga de gas R32 em 21/10
}
$COR_PREV = 15849134; $COR_REAL = 13995347; $COR_SUSP = 255
function SetV($rng, $v) { [void]$rng.GetType().InvokeMember('Value2','SetProperty',$null,$rng,@($v)) }

$src = Join-Path $root "Cronograma Físico\$($CRONO[$Obra])"
$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
$wb = $xl.Workbooks.Open($src)
$ws = $wb.Worksheets.Item(1)
try {
  $nSem = $ws.UsedRange.Columns.Count - 5
  $nCol = 5 + $nSem
  # linhas de etapa: da 5 ate a primeira sem numero na coluna A
  $ult = 4
  for ($r = 5; $r -le 60; $r++) { if ($ws.Cells.Item($r,1).Value2 -is [double]) { $ult = $r } else { break } }
  $rEle = 0
  for ($r = 5; $r -le $ult; $r++) { if (([string]$ws.Cells.Item($r,2).Value2) -match 'Instala..es El.tricas') { $rEle = $r } }
  if ($rEle -eq 0) { throw "Linha de Instalacoes Eletricas nao encontrada" }
  if (([string]$ws.Cells.Item($rEle+1,2).Value2) -match 'Ar Condicionado') { "ja inserida - nada a fazer"; return }

  # cor de celula vazia por coluna e paridade, lida antes da insercao
  $vazia = @{}
  foreach ($par in 0,1) {
    for ($c = 1; $c -le $nCol; $c++) {
      $cont = @{}
      for ($r = 5; $r -le $ult; $r++) {
        if ($r % 2 -ne $par) { continue }
        $cor = [string]$ws.Cells.Item($r,$c).Interior.Color
        if ($cor -in @([string]$COR_PREV, [string]$COR_REAL, [string]$COR_SUSP)) { continue }
        if (-not $cont.ContainsKey($cor)) { $cont[$cor] = 0 }; $cont[$cor]++
      }
      $vazia["$par|$c"] = ($cont.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    }
  }
  $coresVazias = @($vazia.Values | Sort-Object -Unique)

  $rNova = $rEle + 1
  [void]$ws.Rows.Item($rNova).Insert(-4121, 0)   # xlShiftDown, formato da linha de cima
  $ws.Rows.Item($rNova).RowHeight = $ws.Rows.Item($rEle).RowHeight
  $ultN = $ult + 1

  # paridade: a linha nova e todas as de baixo trocaram; so celulas vazias sao refeitas
  for ($r = $rNova; $r -le $ultN; $r++) {
    for ($c = 1; $c -le $nCol; $c++) {
      $cel = $ws.Cells.Item($r,$c)
      $cor = [string]$cel.Interior.Color
      $alvo = $vazia["$($r % 2)|$c"]
      if ($r -eq $rNova -or ($coresVazias -contains $cor)) {
        if ($cor -ne $alvo) { $cel.Interior.Color = [double]$alvo }
      }
    }
  }

  SetV $ws.Cells.Item($rNova,1) ([double]5)
  SetV $ws.Cells.Item($rNova,2) ("Ar Condicionado")
  for ($r = $rNova + 1; $r -le $ultN; $r++) { SetV $ws.Cells.Item($r,1) ([double]($r - 4)) }
  # C/D/E ficam para o acertar_origem.ps1, que le as barras
  $ws.Range("C$($rNova):D$($rNova)").NumberFormatLocal = "@"
  foreach ($k in $BARRAS[$Obra].Real) { $ws.Cells.Item($rNova, 5+$k).Interior.Color = $COR_REAL }
  foreach ($k in $BARRAS[$Obra].Prev) { $ws.Cells.Item($rNova, 5+$k).Interior.Color = $COR_PREV }

  $wb.Save()
  "=== $($CRONO[$Obra]) ==="
  "linha $rNova inserida: 5. Ar Condicionado  realizado S" + ($BARRAS[$Obra].Real -join ',S') + $(if ($BARRAS[$Obra].Prev.Count) { "  previsto S" + ($BARRAS[$Obra].Prev -join ',S') } else { "" })
  "etapas agora: 5..$ultN (18 itens)"
  $chk = @(); for ($r = 5; $r -le $ultN; $r++) { $chk += ("{0}.{1}" -f $ws.Cells.Item($r,1).Value2, ([string]$ws.Cells.Item($r,2).Value2).Substring(0,[math]::Min(12,([string]$ws.Cells.Item($r,2).Value2).Length))) }
  $chk -join ' | '
} finally {
  $wb.Close($false); $xl.Quit()
}
