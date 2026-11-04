# =====================================================================
#  Fisico x Financeiro - obras DG Revy
#  Le o avanco pelas BARRAS do cronograma (azul escuro = executado)
#  Uso:  .\gerar_fxf.ps1 -Obra GS        (GS | RB | VP)
#  param() precisa ser a primeira instrucao executavel do script
# =====================================================================
param([Parameter(Mandatory=$true)][ValidateSet('GS','PD','RB','VP')][string]$Obra)

$ErrorActionPreference = 'Stop'
# qualquer erro: diz a linha do script e fecha o Excel invisivel (sem isso fica orfao)
trap {
  Write-Host ("ERRO na linha " + $_.InvocationInfo.ScriptLineNumber + ": " + ([string]$_.InvocationInfo.Line).Trim())
  Write-Host ("   " + $_.Exception.Message)
  try { if ($null -ne $xl) { $xl.DisplayAlerts = $false; $xl.Quit() } } catch {}
  break
}

$root = "D:\12- Claude - works\02 - DG Revy\Cronograma"
$ap   = Join-Path $root "_apoio"
$dest = Join-Path $root "Físico x Financeiro"

$CONFIG = @{
  GS = @{ Titulo = 'GUSTAVO SAMPAIO 403'
          Crono  = 'cronograma_gustavo_sampaio_403 - R02.xlsx'
          Fin    = 'DG- Obra Gustavo Sampaio - Leme - 528 - 403 r1.xlsx'
          Saida  = 'FxF - Gustavo Sampaio 403'
          Rev    = 'R02'
          TemMDO = $true
          DG     = ''       }   # o Leme nao entra na planilha do Diogo
  RB = @{ Titulo = 'RAINHA DA BÉLGICA 601'
          Crono  = 'cronograma_rainha_belgica_3 - R01.xlsx'
          Fin    = 'DG- Obra Rainha da Bégica - 621 - 601.xlsx'
          Saida  = 'FxF - Rainha da Belgica 601'
          Rev    = 'R01'
          TemMDO = $true
          DG     = 'A' }        # coluna onde comeca a tabela da obra na planilha do Diogo
  VP = @{ Titulo = 'VISCONDE DE PIRAJÁ 452'
          Crono  = 'cronograma_visconde_piraja_452 - R01.xlsx'
          Fin    = 'DG- Obra Visconde de Pirajá - Ipanema - 452 - 509.xlsx'
          Saida  = 'FxF - Visconde de Piraja 452'
          Rev    = 'R01'
          TemMDO = $true
          DG     = 'G' }
  PD = @{ Titulo = 'PRUDENTE DE MORAIS 614'
          Crono  = 'cronograma_prudente_614_1R01.xlsx'
          Fin    = 'DG- Obra Prudente - Ipanema - 614 - 103.xlsx'
          Saida  = 'FxF - Prudente 614'
          Rev    = 'R01'
          TemMDO = $true
          DG     = 'M' }
}
# Planilha do Diogo (DG): "Custos Nao Contabilizados pelo GM", uma tabela por obra
# (item | descricao | fornecedor | data | valor), em Histórico de gastos\Custos a
# considerar. Entrou em 03/11/2026: traz os pagamentos de mao de obra e empreitadas
# (Bruno, Ivan, Tiago, marcenaria do Junior, esquadrias do Julio), projeto, ART,
# seguro, ferramentas e o acompanhamento tecnico. Nada disso esta na K4.
# O nome do arquivo esta em Unicode decomposto: resolver pela listagem, nunca por literal.
$DG_PASTA = Join-Path $root "Histórico de gastos\Custos a considerar"
# Classificacao dos itens do Diogo: classificacao_DG_<K>.tsv (ITEM CODE SHARE EQ).
# CODE = numero da etapa, IND, ou a chave de um contrato (BRUNO/IVAN/TIAGO/JUNIOR/JULIO):
# nesse caso e pagamento por conta do contrato, vira incorrido e nao e material.
# Correcoes pontuais de data na origem: celula F preenchida com o valor da nota.
# Sem isso o lancamento cai em "PRE-obra" e distorce a distribuicao semanal.
$FIXDATA = @{
  'RB|33' = 46190   # 17/06/2026 - F continha 10489,29; vizinhas sao 46189 e 46191
}

# Mao de obra fechada por empreitada, lida da aba QUADRO FECHAMENTOS da planilha
# financeira. Cada contrato cobre um conjunto de servicos do cronograma; o valor
# e dividido entre eles proporcionalmente ao MATERIAL ja gasto em cada um
# (premissa do Guilherme, 29/09/2026). A chave e casada pelo texto da coluna B.
# Numeracao com a etapa 5 = Ar Condicionado (inserida em 03/11/2026, logo abaixo
# de Instalacoes Eletricas; as seguintes subiram um numero). O AC fica fora de
# todos os contratos: aparelho, infra e instalacao sao de terceiro.
$CONTRATOS = @(
  @{ Chave = 'Bruno'
     Rotulo = 'Civil — Bruno'
     Escopo = @(1,2,3,4,6,7,8,15,18) }
  @{ Chave = 'Ivan'
     Rotulo = 'Pintura — Ivan'
     Escopo = @(13,17) }
  @{ Chave = 'Tiago'
     Rotulo = 'Revestimentos, bancadas, soleiras e portas — Tiago'
     Escopo = @(9,10,11,14) }
  # Empreitadas de fornecimento + instalacao que so existem na planilha do Diogo
  # (03/11/2026). O quadro nao traz valor fechado para elas: enquanto nao trouxer,
  # o contratado e o proprio pago (saldo zero) e a ressalva pede o valor. Direto =
  # vai inteiro ao servico do escopo, sem a divisao proporcional ao material.
  @{ Chave = 'Junior'
     Rotulo = 'Marcenaria — Junior'
     Escopo = @(16); Direto = $true; SoDG = $true }
  @{ Chave = 'Julio'
     Rotulo = 'Esquadrias, janelas e box — Julio'
     Escopo = @(12); Direto = $true; SoDG = $true }
)
# Valor contratado que prevalece sobre o quadro, com o motivo (vai para a ressalva).
# Pago acima do quadro NAO precisa entrar aqui: a regra do Guilherme (04/11/2026) e
# automatica — vale o pago, o quadro e desconsiderado e o desvio fica anotado.
$CONTRATO_FIXO = @{}
$N_ETAPAS = 18          # os escopos acima dependem desta numeracao
$N_AC     = 5           # etapa Ar Condicionado

# Revisao do PROPRIO Fisico x Financeiro, nao do cronograma: o Guilherme numera
# as emissoes do entregavel. Subir de numero a cada leva nova (decisao 29/09/2026).
$REV_FXF = 'R08'

$cfg    = $CONFIG[$Obra]
$rv     = $cfg.Rev            # rotulo da revisao do cronograma nos textos
$temMDO = [bool]$cfg.TemMDO   # a obra tem contrato de empreitada no quadro?
$temDG  = ([string]$cfg.DG) -ne ''   # a obra tem tabela na planilha do Diogo?
$fCrono = Join-Path $root "Cronograma Físico\$($cfg.Crono)"
$fFin   = $cfg.Fin
$rev    = " - $REV_FXF"
$saida  = Join-Path $dest "$($cfg.Saida)$rev.xlsx"

$HOJE  = [datetime]"2026-11-01"
$EPOCH = [datetime]"1899-12-30"

$COR_PREV = 15849134   # #AED6F1 - previsto
$COR_REAL = 13995347   # #538DD5 - realizado
$COR_SUSP = 255        # vermelho puro - etapa suspensa/em estudo (nao e barra)

# ---------- helpers COM (ver armadilhas conhecidas) ----------
function BGR([int]$r,[int]$g,[int]$b){ return $r + ($g * 256) + ($b * 65536) }
function SetV($rng, $v) { [void]$rng.GetType().InvokeMember('Value2','SetProperty',$null,$rng,@($v)) }
function AddSerie($chart, [string]$nome, $rngValores, $rngCategorias) {
  $s = $chart.SeriesCollection().NewSeries()
  $s.Values = $rngValores
  if ($null -ne $rngCategorias) { $s.XValues = $rngCategorias }
  $s.Name = $nome
  return $s
}
function ToDate($v) {
  if ($null -eq $v) { return $null }
  if ($v -is [double] -or $v -is [int]) { return $EPOCH.AddDays([double]$v) }
  $s = ([string]$v).Trim(); $d = [datetime]::MinValue
  $ci = [System.Globalization.CultureInfo]::InvariantCulture
  foreach ($f in @('dd/MM/yyyy','d/M/yyyy','dd/MM/yy')) { if ([datetime]::TryParseExact($s,$f,$ci,0,[ref]$d)) { return $d } }
  $dd = 0.0; if ([double]::TryParse($s,[ref]$dd)) { return $EPOCH.AddDays($dd) }
  throw "Data nao reconhecida: '$s'"
}

$C_HEAD   = BGR 31 56 100
$C_BAND   = BGR 242 242 242
$C_GANTT  = BGR 174 214 241    # previsto
$C_GANTTR = BGR 83 141 213     # realizado
$C_GANTTX = BGR 47 117 181
$C_MONEY  = BGR 252 228 214
$C_SVCHDR = BGR 217 225 242
$C_TOT    = BGR 255 242 204
$C_CINZA  = BGR 191 191 191
$C_CINZA2 = BGR 217 217 217
$C_DG     = BGR 229 216 243    # lilas: tudo que vem da planilha do Diogo
$C_DGHDR  = BGR 112 48 160     # roxo: cabecalho dos blocos da planilha do Diogo

$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false; $xl.ScreenUpdating = $false

# =====================================================================
# 1. CRONOGRAMA - leitura pelas barras
# =====================================================================
$wbC = $xl.Workbooks.Open($fCrono, 0, $true)
$wsC = $wbC.Worksheets.Item(1)
$subt  = [string]$wsC.Range("A2").Value2
$nSem  = $wsC.UsedRange.Columns.Count - 5
$svc = @()
# etapas: da linha 5 ate a primeira linha sem numero na coluna A
for ($r = 5; $r -le 60; $r++) {
  $n = $wsC.Cells.Item($r,1).Value2
  if (-not ($n -is [double])) { break }
  $wk = @(); $wkR = @(); $wkS = @(); $notaS = ""
  for ($k = 1; $k -le $nSem; $k++) {
    $celC = $wsC.Cells.Item($r, 5+$k)
    $cor = [string]$celC.Interior.Color
    if ($cor -eq [string]$COR_REAL) { $wk += $k; $wkR += $k }
    elseif ($cor -eq [string]$COR_PREV) { $wk += $k }
    elseif ($cor -eq [string]$COR_SUSP) {
      # vermelho = etapa suspensa/em estudo pela coordenacao; nao e barra, e o
      # comentario da celula (se houver) explica o motivo
      $wkS += $k
      if ($null -ne $celC.Comment) { $notaS = (([string]$celC.Comment.Text()) -replace '^[^:]+:\s*','' -replace '\s+',' ').Trim() }
    }
  }
  # descontinuidade: intervalo entre semanas com barra
  $gap = $false
  for ($gi = 1; $gi -lt $wk.Count; $gi++) { if ($wk[$gi] -ne $wk[$gi-1] + 1) { $gap = $true } }
  $svc += @{
    Gap = $gap
    N = [int]$n
    Nome = ([string]$wsC.Cells.Item($r,2).Value2).Trim()
    IniOrig = ToDate $wsC.Cells.Item($r,3).Value2
    Wk = $wk; WkR = $wkR
    WkS = $wkS; NotaS = $notaS
    Sem = $wk.Count; SemR = $wkR.Count
  }
}
# trava: escopos dos contratos e classificacao usam a numeracao de 18 etapas
$NS = $svc.Count
$svcAC = @($svc | Where-Object { $_.N -eq $N_AC })
if ($NS -ne $N_ETAPAS -or $svcAC.Count -ne 1 -or $svcAC[0].Nome -notmatch 'Ar Condicionado') {
  $wbC.Close($false); $xl.Quit()
  throw "Cronograma com $NS etapas (esperado $N_ETAPAS, item $N_AC = Ar Condicionado). Os escopos de `$CONTRATOS e as classificacoes dependem dessa numeracao."
}
# S1 comeca na menor data de inicio do plano original; confere com o rotulo da grade
$iniObra = ($svc | ForEach-Object { $_.IniOrig } | Sort-Object)[0]
$rotS1 = (([string]$wsC.Cells.Item(4,6).Text) -split "`n")[-1].Trim()
if ($rotS1 -ne $iniObra.ToString("dd/MM")) { throw "S1 da grade ('$rotS1') nao bate com o inicio ($($iniObra.ToString('dd/MM')))" }
$wbC.Close($false)

$semanas = @()
for ($k = 1; $k -le $nSem; $k++) {
  $s = $iniObra.AddDays(7*($k-1))
  $semanas += @{ K=$k; Ini=$s; Fim=$s.AddDays(6) }
}
function SemanaDe([datetime]$d) {
  if ($d -lt $iniObra) { return [int]0 }
  $k = [int]([math]::Floor(($d - $iniObra).Days / 7)) + 1
  if ($k -gt $nSem) { return [int]($nSem + 1) }
  return [int]$k
}
$semHoje = SemanaDe $HOJE
if ($semHoje -lt 1) { $semHoje = 1 }; if ($semHoje -gt $nSem) { $semHoje = $nSem }

# blocos contiguos de semanas -> "03/08 a 21/08, 28/09 a 09/10"
function PeriodoTexto($wk) {
  if ($wk.Count -eq 0) { return "-" }
  $blocos = @(); $ini = $wk[0]; $ant = $wk[0]
  for ($i=1; $i -lt $wk.Count; $i++) {
    if ($wk[$i] -ne $ant + 1) { $blocos += ,@($ini,$ant); $ini = $wk[$i] }
    $ant = $wk[$i]
  }
  $blocos += ,@($ini,$ant)
  return (($blocos | ForEach-Object {
    # semana util (seg a sex), como nos cronogramas de origem
    $a = $semanas[$_[0]-1].Ini.ToString("dd/MM"); $b = $semanas[$_[1]-1].Ini.AddDays(4).ToString("dd/MM")
    "$a a $b"
  }) -join ", ")
}

# =====================================================================
# 2. LANCAMENTOS
# =====================================================================
$CLS = @{}
# 4a coluna opcional: EQ=1 marca equipamento comprado pronto (ar-condicionado e
# sua infra, eletros, aquecedor) e mao de obra de terceiro. Continua sendo custo
# direto do servico, mas sai da base que divide a mao de obra do empreiteiro,
# porque nao e ele quem instala. Decisao do Guilherme em 29/09/2026.
$EQROW = @{}
Get-Content "$ap\classificacao_$Obra.tsv" -Encoding utf8 | Select-Object -Skip 1 | ForEach-Object {
  if ($_ -match '\S') {
    $p = $_ -split "`t"; $k = [int]$p[0]
    if (-not $CLS.ContainsKey($k)) { $CLS[$k] = @() }
    $CLS[$k] += ,@($p[1], [double]$p[2])
    if ($p.Count -ge 4 -and ([string]$p[3]).Trim() -eq '1') { $EQROW[$k] = $true }
  }
}
# O export dos lancamentos e derivado: se nao existir, reconstroi da planilha financeira.
# Assim o gerador nao depende de nenhum arquivo intermediario ser preservado.
if (-not (Test-Path "$ap\LANC_$Obra.tsv")) {
  Write-Host "LANC_$Obra.tsv ausente - reexportando da planilha de controle financeiro..."
  $wbF = $xl.Workbooks.Open((Join-Path $root "Histórico de gastos\$fFin"), 0, $true)
  $wsF = $wbF.Worksheets.Item("LANÇAMENTO")
  $lastF = $wsF.UsedRange.Rows.Count
  $vF = $wsF.Range("A1:M$lastF").Value2
  $out = New-Object System.Collections.Generic.List[string]
  $out.Add("#K4`t" + $vF.GetValue(4,11))
  $out.Add("#ENDERECO`t" + $vF.GetValue(5,2))
  $out.Add("ROW`tITEM`tDESC`tFORN`tNOTA`tDATA`tVALOR`tMATMDO`tQUEM")
  for ($rF = 8; $rF -le $lastF; $rF++) {
    $dF = $vF.GetValue($rF,3); $vlF = $vF.GetValue($rF,7)
    if (($null -eq $dF -or ([string]$dF).Trim() -eq "") -and ($null -eq $vlF)) { continue }
    $campos = @($rF, $vF.GetValue($rF,2), $dF, $vF.GetValue($rF,4), $vF.GetValue($rF,5),
                $vF.GetValue($rF,6), $vlF, $vF.GetValue($rF,8), $vF.GetValue($rF,9))
    $out.Add(($campos | ForEach-Object { if ($null -eq $_) { "" } else { ([string]$_) -replace "[`t`r`n]"," " } }) -join "`t")
  }
  [System.IO.File]::WriteAllLines("$ap\LANC_$Obra.tsv", $out, (New-Object System.Text.UTF8Encoding($false)))
  $wbF.Close($false)
  Write-Host ("   reexportado: " + ($out.Count - 3) + " lancamentos")
}

$lin = @(); $k4 = 0.0; $ender = ''
foreach ($l in (Get-Content "$ap\LANC_$Obra.tsv" -Encoding utf8)) {
  if ($l -like "#K4*")       { $k4 = [double](($l -split "`t")[1]); continue }
  if ($l -like "#ENDERECO*") { $ender = ($l -split "`t")[1]; continue }
  if ($l -like "#*" -or $l -like "ROW`t*" -or $l -notmatch '\S') { continue }
  $p = $l -split "`t"
  $val = 0.0; if ($p[6] -ne '') { $val = [double]$p[6] }
  $ser = $p[5]
  $fk  = "$Obra|$($p[0])"
  $corrigida = $FIXDATA.ContainsKey($fk)
  if ($corrigida) { $ser = $FIXDATA[$fk] }
  $lin += @{ Row=[int]$p[0]; Item=$p[1]; Desc=$p[2]; Forn=$p[3]; Data=$EPOCH.AddDays([double]$ser); Val=$val; Fix=$corrigida }
}

# trava: data fora de uma janela plausivel denuncia celula F preenchida com outra coisa
$limInf = $iniObra.AddYears(-1)
$limSup = $HOJE.AddYears(1)
$datasRuins = @($lin | Where-Object { $_.Data -lt $limInf -or $_.Data -gt $limSup })
if ($datasRuins.Count -gt 0) {
  $q = ($datasRuins | ForEach-Object { "   L$($_.Row)  " + $_.Data.ToString("dd/MM/yyyy") + "  R$ " + ("{0:N2}" -f $_.Val) + "  " + $_.Desc })
  throw ("Data implausivel na coluna F da planilha financeira (fora de " + $limInf.ToString("dd/MM/yyyy") + " a " + $limSup.ToString("dd/MM/yyyy") + "):`n" + ($q -join "`n") + "`nCorrija na origem ou acrescente a linha em `$FIXDATA.")
}

$ultimoLanc = ($lin | ForEach-Object { $_.Data } | Sort-Object -Descending)[0]
$gastoSem = @{}; 0..($nSem+1) | ForEach-Object { $gastoSem[$_] = 0.0 }
foreach ($x in $lin) { $gastoSem[(SemanaDe $x.Data)] += $x.Val }

# ---- 2b. planilha do Diogo: lida direto do xlsx, uma tabela por obra ----
$dgLin = @(); $dgArq = ''; $dgCls = @{}; $dgEq = @{}
if ($temDG) {
  $dgF = @(Get-ChildItem -LiteralPath $DG_PASTA -Filter "*.xlsx" | Where-Object { $_.Name -notlike '~$*' })
  if ($dgF.Count -ne 1) { throw "Esperado exatamente 1 arquivo .xlsx em '$DG_PASTA' (planilha do Diogo); encontrados: $($dgF.Count)." }
  $dgArq = $dgF[0].Name
  $wbD = $xl.Workbooks.Open($dgF[0].FullName, 0, $true)
  $wsD = $wbD.Worksheets.Item(1)
  $c0 = [int][char]($cfg.DG) - 64
  $rotObra = ([string]$wsD.Cells.Item(1,$c0).Value2).Trim()
  $vD = $wsD.Range($wsD.Cells.Item(2,$c0), $wsD.Cells.Item(200,$c0+4)).Value2
  for ($rD = 1; $rD -le 199; $rD++) {
    $it = $vD.GetValue($rD,1); if ($null -eq $it) { continue }
    $vlD = $vD.GetValue($rD,5); $dtD = $vD.GetValue($rD,4)
    if (-not ($dtD -is [double])) { throw "Planilha do Diogo, obra $rotObra, item ${it}: data nao numerica ('$dtD')." }
    $dgLin += @{ Item=[int]$it; Desc=([string]$vD.GetValue($rD,2)).Trim(); Forn=([string]$vD.GetValue($rD,3)).Trim()
                 Data=$EPOCH.AddDays([double]$dtD); Val=$(if ($null -eq $vlD) { 0.0 } else { [double]$vlD }) }
  }
  $wbD.Close($false)
  # confere se a coluna e mesmo a da obra: o titulo da tabela precisa casar com o nome
  $chaveObra = @{ RB='Rainha'; VP='Visconde'; PD='Prudente' }[$Obra]
  if ($rotObra -notmatch $chaveObra) { throw "Planilha do Diogo: a coluna $($cfg.DG) tem o titulo '$rotObra', esperado '$chaveObra'." }
  Get-Content "$ap\classificacao_DG_$Obra.tsv" -Encoding utf8 | Select-Object -Skip 1 | ForEach-Object {
    if ($_ -match '\S') {
      $p = $_ -split "`t"; $k = [int]$p[0]
      if (-not $dgCls.ContainsKey($k)) { $dgCls[$k] = @() }
      $dgCls[$k] += ,@(([string]$p[1]).Trim(), [double]$p[2])
      if ($p.Count -ge 4 -and ([string]$p[3]).Trim() -eq '1') { $dgEq[$k] = $true }
    }
  }
  $semClassDG = @($dgLin | Where-Object { -not $dgCls.ContainsKey($_.Item) })
  if ($semClassDG.Count -gt 0) {
    $det = ($semClassDG | ForEach-Object { "   item $($_.Item)  R$ " + ("{0:N2}" -f $_.Val) + "  " + $_.Desc + " / " + $_.Forn })
    throw ("Ha $($semClassDG.Count) item(ns) da planilha do Diogo sem classificacao em classificacao_DG_$Obra.tsv:`n" + ($det -join "`n"))
  }
  $ruimDG = @($dgLin | Where-Object { $_.Data -lt $limInf -or $_.Data -gt $limSup })
  if ($ruimDG.Count -gt 0) { throw ("Data implausivel na planilha do Diogo: " + (($ruimDG | ForEach-Object { "item $($_.Item) " + $_.Data.ToString("dd/MM/yyyy") }) -join "; ")) }
}
$dgTot = 0.0; foreach ($x in $dgLin) { $dgTot += $x.Val }

# =====================================================================
# 3. APROPRIACAO POR SERVICO
# =====================================================================
$dir = @{}; 1..$NS | ForEach-Object { $dir[$_] = 0.0 }
$dirEq = @{}; 1..$NS | ForEach-Object { $dirEq[$_] = 0.0 }   # parcela de equipamento
$indPool = 0.0
$aloc = @{}
# Mao de obra de equipe ja PAGA pela aba LANCAMENTO (so o Gustavo Sampaio tem).
# Quando a obra tem contrato de empreitada no quadro, esses pagamentos sao parcela
# do proprio contrato: precisam sair do custo de material para nao contar duas vezes.
$mdoPagoTot = 0.0
$mdoPagoSem = @{}; 0..($nSem+1) | ForEach-Object { $mdoPagoSem[$_] = 0.0 }
# trava: nenhum lancamento pode ficar sem classificacao. Sem isso um lancamento
# novo na planilha financeira entraria no total semanal e sumiria do custo por servico.
$semClass = @($lin | Where-Object { -not $CLS.ContainsKey($_.Row) })
if ($semClass.Count -gt 0) {
  $det = ($semClass | ForEach-Object { "   L$($_.Row)  R$ " + ("{0:N2}" -f $_.Val) + "  " + $_.Desc })
  throw ("Ha $($semClass.Count) lancamento(s) sem classificacao em classificacao_$Obra.tsv:`n" + ($det -join "`n"))
}

foreach ($x in $lin) {
  $parts = $CLS[$x.Row]
  $det = @(); $accRow = 0.0
  for ($pi = 0; $pi -lt $parts.Count; $pi++) {
    $code = $parts[$pi][0]; $sh = [double]$parts[$pi][1]
    $v = if ($pi -eq $parts.Count - 1) { [math]::Round($x.Val - $accRow, 2) } else { [math]::Round($x.Val * $sh, 2) }
    $accRow += $v
    if ($code -eq 'IND') { $indPool += $v; $det += @{ C='IND'; V=$v } }
    elseif ($code -eq 'ACOMP') {
      # acompanhamento tecnico: saiu da planilha de controle em 03/11/2026 (controle
      # do Diogo, a parte). A linha fica como historico, sempre com valor zero.
      if ([math]::Abs($x.Val) -gt 0.005) { throw ("L$($x.Row) esta classificada como ACOMP (acompanhamento tecnico retirado da base), mas tem valor R$ " + ("{0:N2}" -f $x.Val) + " na origem: '$($x.Desc)'. Conferir a planilha financeira ou reclassificar.") }
      $det += @{ C='ACOMP'; V=0.0 }
    }
    elseif ($code -eq 'MDOSEM' -and $temMDO) {
      # e adiantamento do contrato de empreitada: nao e material, nao vai a servico
      $kp = SemanaDe $x.Data
      if ($kp -lt 0) { $kp = 0 }; if ($kp -gt $nSem+1) { $kp = $nSem+1 }
      $mdoPagoTot += $v
      $mdoPagoSem[$kp] += $v
      $det += @{ C='MDOPG'; V=$v }
    }
    elseif ($code -eq 'MDOSEM') {
      $k = SemanaDe $x.Data
      $ativos = @($svc | Where-Object { $_.Wk -contains $k })
      if ($ativos.Count -eq 0) { $indPool += $v; $det += @{ C='IND'; V=$v } }
      else {
        $q = [math]::Round($v / $ativos.Count, 2); $acc = 0.0
        for ($i=0; $i -lt $ativos.Count; $i++) {
          $vv = if ($i -eq $ativos.Count-1) { [math]::Round($v - $acc,2) } else { $q }
          $acc += $vv; $dir[$ativos[$i].N] += $vv
          $det += @{ C=[string]$ativos[$i].N; V=$vv }
        }
      }
    }
    else {
      $dir[[int]$code] += $v
      if ($EQROW.ContainsKey($x.Row)) { $dirEq[[int]$code] += $v }
      $det += @{ C=$code; V=$v }
    }
  }
  $aloc[$x.Row] = $det
}

# ---- itens da planilha do Diogo: material/terceiros/indiretos vao aos servicos
# como qualquer lancamento; pagamento por conta de contrato vira "pago" do contrato
$dgAloc = @{}; $dgMatTot = 0.0; $dgIndTot = 0.0
$dgPago = @{}; $dgPagoSem = @{}; 0..($nSem+1) | ForEach-Object { $dgPagoSem[$_] = 0.0 }
$gastoSemDG = @{}; 0..($nSem+1) | ForEach-Object { $gastoSemDG[$_] = 0.0 }
$chavesCt = @($CONTRATOS | ForEach-Object { $_.Chave })
foreach ($x in $dgLin) {
  $parts = $dgCls[$x.Item]
  $det = @(); $accRow = 0.0
  $kp = SemanaDe $x.Data; if ($kp -lt 0) { $kp = 0 }; if ($kp -gt $nSem+1) { $kp = $nSem+1 }
  for ($pi = 0; $pi -lt $parts.Count; $pi++) {
    $code = $parts[$pi][0]; $sh = [double]$parts[$pi][1]
    $v = if ($pi -eq $parts.Count - 1) { [math]::Round($x.Val - $accRow, 2) } else { [math]::Round($x.Val * $sh, 2) }
    $accRow += $v
    $ctHit = @($chavesCt | Where-Object { $_ -ieq $code })
    if ($ctHit.Count -eq 1) {
      $ch = $ctHit[0]
      if (-not $dgPago.ContainsKey($ch)) { $dgPago[$ch] = 0.0 }
      $dgPago[$ch] += $v; $dgPagoSem[$kp] += $v
      $det += @{ C="PG:$ch"; V=$v }
    }
    elseif ($code -eq 'IND') { $indPool += $v; $dgIndTot += $v; $dgMatTot += $v; $gastoSemDG[$kp] += $v; $det += @{ C='IND'; V=$v } }
    elseif ($code -match '^\d+$') {
      $dir[[int]$code] += $v
      if ($dgEq.ContainsKey($x.Item)) { $dirEq[[int]$code] += $v }
      $dgMatTot += $v; $gastoSemDG[$kp] += $v
      $det += @{ C=$code; V=$v }
    }
    else { throw "classificacao_DG_$Obra.tsv: codigo '$code' no item $($x.Item) nao e etapa, IND nem chave de contrato." }
  }
  $dgAloc[$x.Item] = $det
}
$dgMatTot = [math]::Round($dgMatTot, 2)
$dgPagoTot = 0.0; foreach ($kk in $dgPago.Keys) { $dgPagoTot += $dgPago[$kk] }

# rateio: base = servicos com pelo menos uma semana REALIZADA
$iniciados = @($svc | Where-Object { $_.SemR -gt 0 })
$baseRat = 0.0; foreach ($s in $iniciados) { $baseRat += $dir[$s.N] }
$rat = @{}; 1..$NS | ForEach-Object { $rat[$_] = 0.0 }
$fator = 0.0
if ($baseRat -gt 0) {
  $fator = $indPool / $baseRat; $acc = 0.0
  foreach ($s in $iniciados) { $rat[$s.N] = [math]::Round($dir[$s.N] * $fator, 2); $acc += $rat[$s.N] }
  # residuo de arredondamento vai ao servico iniciado de maior base, nunca a um sem material
  $maior = @($iniciados | Sort-Object { $dir[$_.N] } -Descending)[0]
  $rat[$maior.N] = [math]::Round($rat[$maior.N] + ($indPool - $acc), 2)
}
$tot = @{}; 1..$NS | ForEach-Object { $tot[$_] = [math]::Round($dir[$_] + $rat[$_], 2) }
$somaTot = 0.0; 1..$NS | ForEach-Object { $somaTot += $tot[$_] }
$somaSem = 0.0; 0..($nSem+1) | ForEach-Object { $somaSem += $gastoSem[$_] }
# desembolso de MATERIAL = tudo que saiu menos a mao de obra paga por contrato;
# com a planilha do Diogo, soma-se o que ela traz de material/terceiros/indiretos
# (os pagamentos de contrato dela ficam fora, sao o "pago" dos contratos)
$matTot = [math]::Round($k4 - $mdoPagoTot + $dgMatTot, 2)
$gastoSemMat = @{}; 0..($nSem+1) | ForEach-Object { $gastoSemMat[$_] = [math]::Round($gastoSem[$_] - $mdoPagoSem[$_] + $gastoSemDG[$_], 2) }

# =====================================================================
# 3b. MAO DE OBRA CONTRATADA (aba QUADRO FECHAMENTOS)
# =====================================================================
$mdoC   = @{}; 1..$NS | ForEach-Object { $mdoC[$_] = 0.0 }   # contratada, integral
$mdoI   = @{}; 1..$NS | ForEach-Object { $mdoI[$_] = 0.0 }   # incorrida ate hoje
$mdoSem = @{}; 0..($nSem+1) | ForEach-Object { $mdoSem[$_] = 0.0 }
$mdoDet = @()          # uma entrada por contrato x servico, para a aba 5
$mdoOrf = @()          # contratos sem material no escopo: nada a apropriar
$mdoTotC = 0.0; $mdoTotI = 0.0; $mdoNaoAprop = 0.0; $mdoNaoApropPago = 0.0
$ctAtivos = @(); $ctResumo = @()   # contratos em vigor nesta obra e o resumo (fechado/pago/saldo)

if ($temMDO) {
  $wbQ = $xl.Workbooks.Open((Join-Path $root "Histórico de gastos\$fFin"), 0, $true)
  $wsQ = $null
  foreach ($w in $wbQ.Worksheets) { if ($w.Name -match 'FECHAMENTO') { $wsQ = $w } }
  if ($null -eq $wsQ) { $wbQ.Close($false); throw "Aba QUADRO FECHAMENTOS nao encontrada em '$fFin'." }
  $ultQ = $wsQ.UsedRange.Row + $wsQ.UsedRange.Rows.Count - 1
  $valQ = @{}
  foreach ($ct in $CONTRATOS) {
    for ($rq = 1; $rq -le $ultQ; $rq++) {
      $txt = [string]$wsQ.Cells.Item($rq,2).Value2
      if ($txt -notmatch [regex]::Escape($ct.Chave)) { continue }
      $vq = $wsQ.Cells.Item($rq,3).Value2
      if ($vq -is [double] -and $vq -gt 0) { $valQ[$ct.Chave] = [double]$vq; break }
    }
  }
  $wbQ.Close($false)
  # contratos que so existem na planilha do Diogo entram se ela trouxer pagamento;
  # os do quadro precisam estar la (a checagem aborta se algum sumir)
  $ctAtivos = @()
  foreach ($ct in $CONTRATOS) {
    if ($ct.SoDG) {
      if ($temDG -and $dgPago.ContainsKey($ct.Chave) -and $dgPago[$ct.Chave] -gt 0) { $ctAtivos += $ct }
      elseif ($valQ.ContainsKey($ct.Chave)) { $ctAtivos += $ct }
      continue
    }
    $ctAtivos += $ct
  }
  $faltam = @($ctAtivos | Where-Object { -not $_.SoDG -and -not $valQ.ContainsKey($_.Chave) } | ForEach-Object { $_.Chave })
  if ($faltam.Count -gt 0) {
    throw ("Contrato(s) de mao de obra nao encontrado(s) na aba QUADRO FECHAMENTOS de '$fFin': " +
           ($faltam -join ", ") + ". A busca casa o texto da coluna B e le o valor da coluna C. " +
           "Se o quadro mudou de nome, ajustar `$CONTRATOS; se a obra nao tem esse contrato, marcar TemMDO = `$false.")
  }

  # resumo por contrato: valor fechado, de onde veio, pago (planilha do Diogo) e saldo
  $ctResumo = @()
  foreach ($ct in $ctAtivos) {
    $pg = if ($dgPago.ContainsKey($ct.Chave)) { [math]::Round($dgPago[$ct.Chave], 2) } else { 0.0 }
    $fonte = 'aba QUADRO FECHAMENTOS'; $motivo = ''
    $v = 0.0
    if ($CONTRATO_FIXO.ContainsKey("$Obra|$($ct.Chave)")) {
      $v = [double]$CONTRATO_FIXO["$Obra|$($ct.Chave)"].Val; $motivo = $CONTRATO_FIXO["$Obra|$($ct.Chave)"].Motivo
      $fonte = 'valor fixado nesta planilha'
    } elseif ($valQ.ContainsKey($ct.Chave)) { $v = $valQ[$ct.Chave] }
    else {
      # so na planilha do Diogo, sem valor fechado no quadro: contratado = pago
      $v = $pg; $fonte = 'planilha do Diogo (pago = contratado)'
      $motivo = 'o quadro de fechamentos não traz valor fechado para esta empreitada; enquanto não trouxer, o contratado é o próprio valor pago e o saldo aparece zerado'
    }
    # pago acima do combinado: vale o pago, o quadro e desconsiderado e o desvio fica
    # rastreavel (aba 5, aba 7 e ressalva) — regra do Guilherme, 04/11/2026
    $desvio = 0.0; $vQuadro = 0.0
    if ($temDG -and $pg -gt $v + 0.005) {
      $vQuadro = $v; $desvio = [math]::Round($pg - $v, 2); $v = $pg
      $fonte = 'planilha do Diogo — DESVIO sobre o quadro'
      $motivo = ("DESVIO: o quadro de fechamentos registra R$ " + ("{0:N2}" -f $vQuadro) + " combinados, mas a planilha do Diogo mostra R$ " + ("{0:N2}" -f $pg) + " pagos — R$ " + ("{0:N2}" -f $desvio) + " (" + ("{0:P0}" -f $(if ($vQuadro -gt 0) { $desvio / $vQuadro } else { 0 })) + ") acima do combinado. O quadro foi desconsiderado e o pago vale como contrato; convém apurar o motivo com o Diogo")
    }
    $pct = if ($v -gt 0) { $pg / $v } else { 0.0 }
    $ctResumo += @{ Chave = $ct.Chave; Rotulo = $ct.Rotulo; Val = $v; Pago = $pg; Pct = $pct; Saldo = [math]::Round($v - $pg, 2); Fonte = $fonte; Motivo = $motivo; Escopo = $ct.Escopo; Desvio = $desvio; VQuadro = $vQuadro }
  }

  foreach ($cr in $ctResumo) {
    $ct = @($ctAtivos | Where-Object { $_.Chave -eq $cr.Chave })[0]
    $v = $cr.Val
    $mdoTotC += $v
    if ($ct.Direto) {
      # empreitada de fornecimento + instalacao: vai inteira ao(s) servico(s) do escopo
      $alvos = @($ct.Escopo); $acc = 0.0
      for ($i = 0; $i -lt $alvos.Count; $i++) {
        $c = $alvos[$i]
        $q = if ($i -eq $alvos.Count - 1) { [math]::Round($v - $acc, 2) } else { [math]::Round($v / $alvos.Count, 2) }
        $acc += $q; $mdoC[$c] += $q
        $mdoDet += @{ Rotulo = $ct.Rotulo; Chave = $ct.Chave; N = $c; Val = $q; Mat = 0.0; Base = 0.0; Pct = (1 / $alvos.Count); Contrato = $v; Direto = $true; Inc = 0.0 }
      }
      continue
    }
    # divisao proporcional ao material ja gasto, DESCONTADO o equipamento que o
    # empreiteiro nao instala: servico sem material elegivel fica de fora
    $alvos = @($ct.Escopo | Where-Object { ($dir[$_] - $dirEq[$_]) -gt 0 })
    $base  = 0.0; foreach ($c in $alvos) { $base += ($dir[$c] - $dirEq[$c]) }
    if ($alvos.Count -eq 0 -or $base -le 0) {
      $mdoNaoAprop += $v
      $mdoOrf += @{ Rotulo = $ct.Rotulo; Val = $v; Chave = $ct.Chave }
      continue
    }
    $acc = 0.0
    for ($i = 0; $i -lt $alvos.Count; $i++) {
      $c = $alvos[$i]
      # a ultima parcela absorve o residuo de arredondamento
      $mEleg = $dir[$c] - $dirEq[$c]
      $q = if ($i -eq $alvos.Count - 1) { [math]::Round($v - $acc, 2) } else { [math]::Round($v * $mEleg / $base, 2) }
      $acc += $q
      $mdoC[$c] += $q
      $mdoDet += @{ Rotulo = $ct.Rotulo; Chave = $ct.Chave; N = $c; Val = $q; Mat = $mEleg; Base = $base; Pct = ($mEleg / $base); Contrato = $v; Direto = $false; Inc = 0.0 }
    }
  }

  if ($temDG) {
    # incorrida = fatia contratada x fracao PAGA do contrato (planilha do Diogo);
    # decisao do Guilherme em 03/11/2026: o pago e o incorrido
    $pctCt = @{}; foreach ($cr in $ctResumo) { $pctCt[$cr.Chave] = $cr.Pct }
    # por contrato: a soma das parcelas incorridas tem de bater com o pago ao centavo;
    # o residuo de arredondamento vai a maior parcela
    foreach ($cr in $ctResumo) {
      $dets = @($mdoDet | Where-Object { $_.Chave -eq $cr.Chave })
      if ($dets.Count -eq 0) { continue }
      $acc = 0.0
      foreach ($d in $dets) { $d.Inc = [math]::Round($d.Val * $cr.Pct, 2); $acc += $d.Inc }
      $maiorD = @($dets | Sort-Object { $_.Val } -Descending)[0]   # @(): contrato de 1 servico vira escalar
      $maiorD.Inc = [math]::Round($maiorD.Inc + ($cr.Pago - $acc), 2)
      foreach ($d in $dets) { $mdoI[$d.N] += $d.Inc }
    }
    # contrato nao apropriado (sem material no escopo) mas ja pago: o pago fica em linha propria
    $mdoNaoApropPago = 0.0
    foreach ($o in $mdoOrf) { $mdoNaoApropPago += [math]::Round($o.Val * $pctCt[$o.Chave], 2) }
  } else {
    # incorrida = fatia contratada x fracao de semanas ja executadas do servico
    foreach ($s in $svc) {
      if ($s.Sem -gt 0 -and $mdoC[$s.N] -gt 0) { $mdoI[$s.N] = [math]::Round($mdoC[$s.N] * $s.SemR / $s.Sem, 2) }
    }
    $mdoNaoApropPago = 0.0
  }
  1..$NS | ForEach-Object { $mdoTotI += $mdoI[$_] }

  # distribuicao no tempo: a fatia de cada servico se espalha por suas semanas
  foreach ($s in $svc) {
    if ($s.Sem -le 0 -or $mdoC[$s.N] -le 0) { continue }
    $q = $mdoC[$s.N] / $s.Sem
    foreach ($k in $s.Wk) { $mdoSem[$k] += $q }
  }
}
$totMistoSvc = @{}; 1..$NS | ForEach-Object { $totMistoSvc[$_] = [math]::Round($tot[$_] + $mdoC[$_], 2) }
# servicos do escopo de algum contrato que ficaram sem MDO por nao terem material
$semMat = @()
# equipamento so importa onde ha contrato: no Ar Condicionado (fora de todos os
# escopos) a marca EQ nao tira nada de ninguem
# (empreitada Direto, como marcenaria e esquadrias, nao divide por material: EQ nao importa la)
$ctProp = @($ctAtivos | Where-Object { -not $_.Direto })
$noEscopo = @(); foreach ($ct in $ctProp) { $noEscopo += $ct.Escopo }
$eqTot = 0.0; 1..$NS | ForEach-Object { if ($noEscopo -contains $_) { $eqTot += $dirEq[$_] } }
$acompRows = @($lin | Where-Object { ($CLS[$_.Row] | ForEach-Object { $_[0] }) -contains 'ACOMP' })
$eqDet = @()
if ($temMDO) {
  foreach ($ct in $ctProp) {
    foreach ($c in $ct.Escopo) {
      if (($dir[$c] - $dirEq[$c]) -le 0) { $nm = @($svc | Where-Object { $_.N -eq $c }); if ($nm.Count -gt 0) { $semMat += "$c. $($nm[0].Nome)" } }
      if ($dirEq[$c] -gt 0) { $nm = @($svc | Where-Object { $_.N -eq $c }); if ($nm.Count -gt 0) { $eqDet += ("$c. $($nm[0].Nome): R$ " + ("{0:N2}" -f $dirEq[$c])) } }
    }
  }
}

# =====================================================================
# 4. AVANCO FISICO
# =====================================================================
$totSvcSem = 0; foreach ($s in $svc) { $totSvcSem += $s.Sem }
$totSvcSemR = 0; foreach ($s in $svc) { $totSvcSemR += $s.SemR }
$fisPrev = @{}; $fisReal = @{}
for ($k = 1; $k -le $nSem; $k++) {
  $p = 0; $rl = 0
  foreach ($s in $svc) {
    $p  += @($s.Wk  | Where-Object { $_ -le $k }).Count
    $rl += @($s.WkR | Where-Object { $_ -le $k }).Count
  }
  $fisPrev[$k] = $p / $totSvcSem
  $fisReal[$k] = $rl / $totSvcSem
}
$pctPrevHoje = $fisPrev[$semHoje]
$pctRealHoje = $fisReal[$semHoje]
# material extrapola com o avanco fisico; a mao de obra e preco fechado, entra cheia
$custoProjMat = if ($pctRealHoje -gt 0) { $matTot / $pctRealHoje } else { 0 }
$custoProj = [math]::Round($custoProjMat + $mdoTotC, 2)
# custo ate a data: material + contratos incorridos (pago, se ha planilha do Diogo)
$custoAteData = [math]::Round($matTot + $mdoTotI + $mdoNaoApropPago, 2)
# rotulos: com a planilha do Diogo os contratos incluem empreitadas de fornecimento
$rotC = if ($temDG) { "CONTRATOS FECHADOS (R$)" } else { "MDO CONTRATADA (R$)" }
$rotI = if ($temDG) { "CONTRATOS PAGOS — INCORRIDO (R$)" } else { "MDO INCORRIDA (R$)" }

# =====================================================================
# 5. MONTAGEM DO ARQUIVO
# =====================================================================
$wb = $xl.Workbooks.Add()
while ($wb.Worksheets.Count -gt 1) { $wb.Worksheets.Item($wb.Worksheets.Count).Delete() }
$TIT = $cfg.Titulo

# indice de coluna -> letra (Range("A3:L12") em texto e o que o COM aceita sem reclamar)
function ColLetra([int]$i) {
  $s = ""
  while ($i -gt 0) { $m = ($i - 1) % 26; $s = [char](65 + $m) + $s; $i = [int](($i - $m - 1) / 26) }
  return $s
}
function Titulo($ws, $rng, $txt, $sz) {
  $ws.Range($rng).Merge(); $c = $ws.Range($rng)
  SetV $c ($txt)
  $c.Font.Bold = $true; $c.Font.Size = $sz; $c.Font.Color = 16777215
  $c.Interior.Color = $C_HEAD; $c.HorizontalAlignment = -4131
  $c.VerticalAlignment = -4108; $c.IndentLevel = 1
}
function Hdr($ws, $rng) {
  $c = $ws.Range($rng)
  $c.Font.Bold = $true; $c.Font.Color = 16777215; $c.Interior.Color = $C_HEAD
  $c.HorizontalAlignment = -4108; $c.VerticalAlignment = -4108; $c.WrapText = $true
  $c.Borders.LineStyle = 1; $c.Borders.Color = 16777215; $c.Borders.Weight = 2
}

# ------------------------------------------------------------ 1. RESUMO
$ws1 = $wb.Worksheets.Item(1); $ws1.Name = "1. Resumo"; $ws1.Tab.Color = $C_HEAD
$ws1.Cells.Font.Name = "Calibri"; $ws1.Cells.Font.Size = 10
Titulo $ws1 "B2:H3" "FÍSICO x FINANCEIRO  |  $TIT" 16
$ws1.Range("B4:H4").Merge(); SetV $ws1.Range("B4") ($ender)
$ws1.Range("B4").Font.Italic = $true; $ws1.Range("B4").Font.Size = 9; $ws1.Range("B4").IndentLevel = 1
# o cabecalho de origem pode trazer prazo/termino do plano anterior:
# reconstroi a linha a partir da grade, que e o dado real
$segs = @(($subt -split '\|') | ForEach-Object { $_.Trim() } | Where-Object { $_ -match 'Área|Produtividade|⚠' })
$fimObra = $semanas[$nSem-1].Ini.AddDays(4)
$segs += "Prazo ($rv): $nSem semanas"
$segs += "Início: " + $iniObra.ToString("dd/MM/yyyy")
$segs += "Término previsto: " + $fimObra.ToString("dd/MM/yyyy")
$ws1.Range("B5:H5").Merge(); SetV $ws1.Range("B5") (($segs -join "  |  "))
$ws1.Range("B5").Font.Size = 9; $ws1.Range("B5").IndentLevel = 1
$ws1.Range("B6:H6").Merge()
$txtPos = "Posição em " + $HOJE.ToString("dd/MM/yyyy") + "  ·  Cronograma físico revisão $rv (avanço lido pelas barras)  ·  Financeiro: aba LANÇAMENTO (col. C descrição / F data / G valor), " + $lin.Count + " lançamentos até " + $ultimoLanc.ToString("dd/MM/yyyy")
if ($temDG) { $txtPos += "  ·  Planilha do Diogo: " + $dgLin.Count + " itens (ver aba 7)" }
SetV $ws1.Range("B6") ($txtPos)
$ws1.Range("B6").Font.Size = 8; $ws1.Range("B6").Font.Italic = $true; $ws1.Range("B6").IndentLevel = 1

# (comecar vazio e acrescentar com a virgula unaria: @( @(a,b,c) ) achata o array)
$kpi = @()
$kpi += ,@($(if ($mdoPagoTot -gt 0) { "Total desembolsado até a data (material + mão de obra paga)" } elseif ($temDG) { "Desembolsado em material — aba LANÇAMENTO (célula K4)" } else { "Total desembolsado em material até a data" }), $k4, "R$")
if ($temDG) {
  $kpi += ,@("Planilha do Diogo: material, terceiros e indiretos", $dgMatTot, "R$")
  $kpi += ,@("Material total considerado (K4 + planilha do Diogo)", $matTot, "R$")
}
$kpi += ,@("Avanço físico REALIZADO", $pctRealHoje, "%")
$kpi += ,@("Avanço físico previsto para a data ($rv)", $pctPrevHoje, "%")
$kpi += ,@("Semana corrente do cronograma", "S$semHoje de S$nSem", "T")
$kpi += ,@("Custo direto de material alocado a serviços", ($somaTot - $indPool), "R$")
$kpi += ,@("Custos indiretos rateados", $indPool, "R$")
$kpi += ,@("Fator de rateio sobre custo direto", $fator, "%")
if ($temMDO -and $temDG) {
  $kpi += ,@("Contratos FECHADOS (mão de obra + empreitadas)", $mdoTotC, "R$")
  $kpi += ,@("Contratos PAGOS = incorrido (planilha do Diogo)", $dgPagoTot, "R$")
  $kpi += ,@("Saldo a pagar dos contratos", ($mdoTotC - $dgPagoTot), "R$")
  $kpi += ,@("Custo da obra até a data (material + contratos pagos)", $custoAteData, "R$")
} elseif ($temMDO) {
  $kpi += ,@("Mão de obra CONTRATADA (quadro de fechamentos)", $mdoTotC, "R$")
  $kpi += ,@("Mão de obra INCORRIDA até a data", $mdoTotI, "R$")
  if ($mdoPagoTot -gt 0) {
    $kpi += ,@("Mão de obra JÁ PAGA (dentro do contrato)", $mdoPagoTot, "R$")
    $kpi += ,@("Saldo de mão de obra a pagar", ($mdoTotC - $mdoPagoTot), "R$")
  }
  $kpi += ,@("Custo da obra até a data (material + MDO incorrida)", $custoAteData, "R$")
}
$kpi += ,@("Custo projetado da obra (extrapolação)", $custoProj, "R$")
$r = 8
$ws1.Range("B$($r):D$($r)").Merge(); $ws1.Range("E$($r):H$($r)").Merge()
SetV $ws1.Range("B$r") ("INDICADOR"); SetV $ws1.Range("E$r") ("VALOR")
Hdr $ws1 "B$($r):H$($r)"
$ws1.Range("B$r").HorizontalAlignment = -4131; $ws1.Range("B$r").IndentLevel = 1
$r++
$rKpi0 = $r          # primeira linha de indicador; o bloco cresce com a MDO
foreach ($k in $kpi) {
  $ws1.Range("B$($r):D$($r)").Merge(); $ws1.Range("E$($r):H$($r)").Merge()
  SetV $ws1.Range("B$r") ($k[0]); $ws1.Range("B$r").IndentLevel = 1
  SetV $ws1.Range("E$r") ($k[1])
  if ($k[2] -eq "R$") { $ws1.Range("E$r").NumberFormatLocal = '"R$" #.##0,00' }
  elseif ($k[2] -eq "%") { $ws1.Range("E$r").NumberFormatLocal = '0,0%' }
  $ws1.Range("E$r").Font.Bold = $true
  $ws1.Range("E$r").HorizontalAlignment = -4152; $ws1.Range("E$r").IndentLevel = 1
  $ws1.Range("B$($r):H$($r)").Borders.LineStyle = 1
  $ws1.Range("B$($r):H$($r)").Borders.Color = $C_CINZA
  if ($r % 2 -eq 0) { $ws1.Range("B$($r):H$($r)").Interior.Color = $C_BAND }
  $r++
}
$ws1.Range("E$($r-1)").Font.Italic = $true
$ws1.Range("E$($rKpi0+$(if ($temDG) { 3 } else { 1 }))").Interior.Color = BGR 226 240 217   # destaque do realizado
$r++
$ws1.Range("B$($r):H$($r)").Merge(); SetV $ws1.Range("B$r") ("CONFERÊNCIA DE FECHAMENTO")
Hdr $ws1 "B$($r):H$($r)"
$ws1.Range("B$r").HorizontalAlignment = -4131; $ws1.Range("B$r").IndentLevel = 1
$r++
$rotPorSvc = if ($mdoPagoTot -gt 0) { "Soma da distribuição POR SERVIÇO + mão de obra já paga" } else { "Soma da distribuição POR SERVIÇO (material + rateio)" }
$confLin = @(
  @("Total da coluna G (aba LANÇAMENTO)", $somaSem),
  @("Célula K4 da planilha de controle financeiro", $k4))
if ($temDG) {
  $confLin += ,@("(+) Planilha do Diogo: material, terceiros e indiretos — fora da K4", $dgMatTot)
  $confLin += ,@("⇒ Material total a distribuir", ($k4 + $dgMatTot))
}
$confLin += ,@("Soma da distribuição SEMANAL", ($somaSem + $dgMatTot))
$confLin += ,@($rotPorSvc, ($somaTot + $mdoPagoTot))
foreach ($c in $confLin) {
  $ws1.Range("B$($r):E$($r)").Merge(); $ws1.Range("F$($r):H$($r)").Merge()
  SetV $ws1.Range("B$r") ($c[0]); $ws1.Range("B$r").IndentLevel = 1
  SetV $ws1.Range("F$r") ($c[1]); $ws1.Range("F$r").NumberFormatLocal = '"R$" #.##0,00'
  $ws1.Range("F$r").HorizontalAlignment = -4152; $ws1.Range("F$r").IndentLevel = 1
  $ws1.Range("B$($r):H$($r)").Borders.LineStyle = 1
  $ws1.Range("B$($r):H$($r)").Borders.Color = $C_CINZA
  $r++
}
$ws1.Range("B$($r):E$($r)").Merge(); $ws1.Range("F$($r):H$($r)").Merge()
$difS = [math]::Round($somaSem - $k4, 2); $difV = [math]::Round($somaTot + $mdoPagoTot - $k4 - $dgMatTot, 2)
$okk = ([math]::Abs($difS) -lt 0.01 -and [math]::Abs($difV) -lt 0.01)
$msgConf = if ($okk -and $temDG) { "SEM DIVERGÊNCIA  —  as distribuições fecham com K4 + planilha do Diogo" } elseif ($okk) { "SEM DIVERGÊNCIA  —  as três distribuições fecham com a célula K4" } else { "DIVERGÊNCIA ENCONTRADA — verificar" }
SetV $ws1.Range("B$r") ($msgConf)
SetV $ws1.Range("F$r") ([math]::Max([math]::Abs($difS), [math]::Abs($difV)))
$ws1.Range("F$r").NumberFormatLocal = '"R$" #.##0,00'
$ws1.Range("B$($r):H$($r)").Font.Bold = $true
$ws1.Range("B$($r):H$($r)").Interior.Color = if ($okk) { BGR 226 240 217 } else { BGR 255 199 206 }
$ws1.Range("B$($r):H$($r)").Borders.LineStyle = 1
$ws1.Range("B$r").IndentLevel = 1
$ws1.Range("F$r").HorizontalAlignment = -4152; $ws1.Range("F$r").IndentLevel = 1
if ($temMDO) {
  $r += 2
  $ws1.Range("B$($r):H$($r)").Merge(); SetV $ws1.Range("B$r") ($(if ($temDG) { "PREMISSAS: CONTRATOS E PLANILHA DO DIOGO" } else { "PREMISSA DE DIVISÃO DA MÃO DE OBRA" }))
  Hdr $ws1 "B$($r):H$($r)"
  $ws1.Range("B$r").HorizontalAlignment = -4131; $ws1.Range("B$r").IndentLevel = 1
  $r++
  $prem = @()
  $prem += ("Os contratos de mão de obra são fechados por escopo, sem preço por serviço. Os valores vêm da aba QUADRO FECHAMENTOS da planilha de controle financeiro: " +
            (($ctProp | ForEach-Object { $_.Rotulo }) -join "; ") + ".")
  $prem += ("Cada contrato é dividido entre os serviços do seu escopo de forma PROPORCIONAL AO MATERIAL já gasto em cada um. Exemplo de leitura: se um serviço concentra 30% do material do escopo daquele contrato, ele recebe 30% da mão de obra contratada.")
  $prem += ("Consequência aceita: serviço cujo material ainda não foi comprado não recebe mão de obra nesta rodada, e passa a receber quando o material entrar. A divisão portanto se ajusta a cada atualização, e só se estabiliza quando toda a compra estiver feita.")
  if ($temDG) {
    $prem += ("Os pagamentos desses contratos não passam pela aba LANÇAMENTO: vêm da planilha do Diogo ('$dgArq'). CONTRATO FECHADO é o valor cheio; CONTRATO PAGO é o que o Diogo registrou até a data, e é esse pago que a planilha trata como INCORRIDO — repartido entre os serviços na mesma proporção do contratado. Saldo = fechado − pago.")
    $ctDir = @($ctAtivos | Where-Object { $_.Direto })
    if ($ctDir.Count -gt 0) {
      $prem += ("Empreitadas de fornecimento + instalação que só existem na planilha do Diogo (" + (($ctDir | ForEach-Object { $_.Rotulo }) -join "; ") + ") entram como contrato do serviço correspondente, inteiras, sem divisão por material. O quadro de fechamentos ainda não traz o valor fechado delas: até lá, fechado = pago.")
    }
    $prem += ("A célula K4 continua sendo só a aba LANÇAMENTO. Por isso a conferência do material é K4 + itens de material/terceiros/indiretos da planilha do Diogo. Os pagamentos de contrato ficam fora dessa conta, no bloco de contratos.")
  } else {
    $prem += ("MDO CONTRATADA é o valor cheio do contrato apropriado ao serviço. MDO INCORRIDA é essa fatia multiplicada pela fração de semanas já executadas do serviço — é a parcela que corresponde ao avanço físico de hoje.")
    $prem += ("A mão de obra ainda não foi desembolsada: no quadro de fechamentos ela aparece com total pago zerado. Por isso a conferência com a célula K4 vale para a coluna de MATERIAL, e não para o custo total.")
  }
  if ($mdoNaoAprop -gt 0) {
    $prem += ("Nesta obra, R$ " + ("{0:N2}" -f $mdoNaoAprop) + " de contrato não puderam ser apropriados porque nenhum serviço do escopo tem material comprado: " +
              (($mdoOrf | ForEach-Object { $_.Rotulo }) -join "; ") + ". O valor consta da aba 3 em linha própria, fora do rateio.")
  }
  foreach ($t in $prem) {
    $ws1.Range("B$($r):H$($r)").Merge(); SetV $ws1.Range("B$r") ($t)
    $ws1.Range("B$r").WrapText = $true; $ws1.Range("B$r").Font.Size = 9
    $ws1.Range("B$r").IndentLevel = 1; $ws1.Range("B$r").VerticalAlignment = -4160
    $ws1.Rows.Item($r).RowHeight = 13 * [math]::Ceiling($t.Length / 120)
    $ws1.Range("B$($r):H$($r)").Borders.LineStyle = 1
    $ws1.Range("B$($r):H$($r)").Borders.Color = $C_CINZA
    $r++
  }
}
$ws1.Columns.Item(1).ColumnWidth = 2; $ws1.Columns.Item(2).ColumnWidth = 22
3..8 | ForEach-Object { $ws1.Columns.Item($_).ColumnWidth = 13 }
$ws1.Rows.Item(2).RowHeight = 22; $ws1.Rows.Item(3).RowHeight = 10

# ------------------------------------------- 2. CRONOGRAMA x GASTO SEMANAL
$ws2 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
$ws2.Name = "2. Cronograma x Gasto Semanal"; $ws2.Tab.Color = $C_GANTTX
$ws2.Cells.Font.Name = "Calibri"; $ws2.Cells.Font.Size = 9
$hasPre = ($gastoSem[0] -gt 0) -or ($gastoSemDG[0] -gt 0) -or ($dgPagoSem[0] -gt 0)
$col0 = 2; $colNome = 3; $colPre = 4
$colS1 = if ($hasPre) { 5 } else { 4 }
$colTot = $colS1 + $nSem; $ultCol = $colTot
$lastColLetter = $ws2.Cells.Item(1,$ultCol).Address($false,$false) -replace '\d',''
Titulo $ws2 "B2:$($lastColLetter)3" "CRONOGRAMA FÍSICO x DESEMBOLSO SEMANAL  |  $TIT" 14
$ws2.Range("B4:$($lastColLetter)4").Merge()
$notaW2 = "Barras conforme cronograma revisão ${rv}: azul escuro = semana executada, azul claro = semana prevista. Linhas inferiores = desembolso real da semana, extraído da aba LANÇAMENTO pela coluna F (data) e coluna G (valor)."
if ($temDG) { $notaW2 += " A linha 'planilha do Diogo' traz o material, terceiros e indiretos que não passam pela aba LANÇAMENTO; a linha de contratos pagos traz os pagamentos de mão de obra e empreitadas registrados pelo Diogo, na semana em que ocorreram. O acumulado soma as três." }
elseif ($temMDO) { $notaW2 += " A mão de obra contratada de cada serviço é espalhada em partes iguais pelas semanas em que ele aparece na grade — é apropriação no tempo, não pagamento: o quadro de fechamentos ainda registra total pago zerado." }
SetV $ws2.Range("B4") ($notaW2)
$ws2.Range("B4").Font.Size = 8; $ws2.Range("B4").Font.Italic = $true; $ws2.Range("B4").IndentLevel = 1

$hr = 6
$ws2.Range($ws2.Cells.Item($hr+1,$col0), $ws2.Cells.Item($hr+1,$ultCol)).NumberFormatLocal = "@"
SetV $ws2.Cells.Item($hr,$col0) ("#")
SetV $ws2.Cells.Item($hr,$colNome) ("SERVIÇO")
if ($hasPre) { SetV $ws2.Cells.Item($hr,$colPre) ("PRÉ"); SetV $ws2.Cells.Item($hr+1,$colPre) ("obra") }
for ($k=1; $k -le $nSem; $k++) {
  SetV $ws2.Cells.Item($hr,$colS1+$k-1) ("S$k")
  SetV $ws2.Cells.Item($hr+1,$colS1+$k-1) ($semanas[$k-1].Ini.ToString("dd/MM"))
}
SetV $ws2.Cells.Item($hr+1,$colNome) ("início da semana")
Hdr $ws2 $ws2.Range($ws2.Cells.Item($hr,$col0), $ws2.Cells.Item($hr+1,$ultCol)).Address($false,$false)
$ws2.Range($ws2.Cells.Item($hr,$colTot), $ws2.Cells.Item($hr+1,$colTot)).Merge()
SetV $ws2.Cells.Item($hr,$colTot) ($(if ($temDG) { "CUSTO TOTAL DO SERVIÇO — MATERIAL + CONTRATOS (R$)" } elseif ($temMDO) { "CUSTO TOTAL DO SERVIÇO — MATERIAL + MDO (R$)" } else { "CUSTO TOTAL DO SERVIÇO (R$)" }))
$ws2.Cells.Item($hr+1,$colNome).Font.Bold = $false; $ws2.Cells.Item($hr+1,$colNome).Font.Size = 8

$rr = $hr + 2
foreach ($s in $svc) {
  SetV $ws2.Cells.Item($rr,$col0) ($s.N)
  SetV $ws2.Cells.Item($rr,$colNome) ($s.Nome)
  SetV $ws2.Cells.Item($rr,$colTot) ($(if ($temMDO) { $totMistoSvc[$s.N] } else { $tot[$s.N] }))
  $ws2.Cells.Item($rr,$colTot).NumberFormatLocal = '"R$" #.##0,00'
  foreach ($k in $s.Wk) {
    $ws2.Cells.Item($rr,$colS1+$k-1).Interior.Color = if ($s.WkR -contains $k) { $C_GANTTR } else { $C_GANTT }
  }
  $rng = $ws2.Range($ws2.Cells.Item($rr,$col0), $ws2.Cells.Item($rr,$ultCol))
  $rng.Borders.LineStyle = 1; $rng.Borders.Color = $C_CINZA
  $ws2.Cells.Item($rr,$col0).HorizontalAlignment = -4108
  $ws2.Cells.Item($rr,$colNome).IndentLevel = 1
  $rr++
}
$rFimSvc = $rr - 1
$rr++
$rowGasto = $rr
# com a planilha do Diogo a primeira linha e so a aba LANCAMENTO (fecha com a K4);
# a linha seguinte traz o material/terceiros/indiretos dela
$gastoSemGM = @{}; 0..($nSem+1) | ForEach-Object { $gastoSemGM[$_] = [math]::Round($gastoSem[$_] - $mdoPagoSem[$_], 2) }
SetV $ws2.Cells.Item($rr,$colNome) ($(if ($temDG) { "DESEMBOLSO DE MATERIAL NA SEMANA — aba LANÇAMENTO (R$)" } elseif ($temMDO) { "DESEMBOLSO DE MATERIAL NA SEMANA (R$)" } else { "DESEMBOLSO NA SEMANA (R$)" }))
if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) ($gastoSemGM[0]) }
for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ($gastoSemGM[$k]) }
SetV $ws2.Cells.Item($rr,$colTot) ([math]::Round($k4 - $mdoPagoTot, 2))
$rr++
$rowDG = 0
if ($temDG) {
  $rowDG = $rr
  SetV $ws2.Cells.Item($rr,$colNome) ("PLANILHA DO DIOGO — MATERIAL, TERCEIROS E INDIRETOS NA SEMANA (R$)")
  if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) ($gastoSemDG[0]) }
  for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ([math]::Round($gastoSemDG[$k],2)) }
  SetV $ws2.Cells.Item($rr,$colTot) ($dgMatTot)
  $rr++
}
# pagamentos de mao de obra: na aba LANCAMENTO (Leme) sao informativos, ja estao
# dentro da MDO contratada; na planilha do Diogo sao o incorrido e entram no acumulado
$rowPago = 0
if ($mdoPagoTot -gt 0 -or $dgPagoTot -gt 0) {
  $rowPago = $rr
  $pagoSemRow = if ($temDG) { $dgPagoSem } else { $mdoPagoSem }
  SetV $ws2.Cells.Item($rr,$colNome) ($(if ($temDG) { "CONTRATOS PAGOS NA SEMANA — planilha do Diogo (R$)" } else { "MÃO DE OBRA PAGA NA SEMANA (R$)" }))
  if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) ([math]::Round($pagoSemRow[0],2)) }
  for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ([math]::Round($pagoSemRow[$k],2)) }
  SetV $ws2.Cells.Item($rr,$colTot) ([math]::Round($(if ($temDG) { $dgPagoTot } else { $mdoPagoTot }),2))
  $rr++
}
$rowMdo = 0
if ($temMDO -and -not $temDG) {
  $rowMdo = $rr
  SetV $ws2.Cells.Item($rr,$colNome) ("MÃO DE OBRA APROPRIADA NA SEMANA (R$)")
  for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ([math]::Round($mdoSem[$k],2)) }
  SetV $ws2.Cells.Item($rr,$colTot) ([math]::Round(($mdoTotC - $mdoNaoAprop),2))
  $rr++
}
$rowAcum = $rr
SetV $ws2.Cells.Item($rr,$colNome) ($(if ($temDG) { "CUSTO ACUMULADO — MATERIAL + CONTRATOS PAGOS (R$)" } elseif ($temMDO) { "CUSTO ACUMULADO — MATERIAL + MDO (R$)" } else { "DESEMBOLSO ACUMULADO (R$)" }))
# serie acumulada: material (LANCAMENTO + Diogo) mais contratos pagos (Diogo) ou MDO apropriada (Leme)
$acumSem = @{}; $ac = 0.0
for ($k=0; $k -le $nSem; $k++) {
  $ac += $gastoSemMat[$k] + $(if ($temDG) { $dgPagoSem[$k] } else { $mdoSem[$k] })
  $acumSem[$k] = [math]::Round($ac, 2)
}
if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) ($acumSem[0]) }
for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ($acumSem[$k]) }
SetV $ws2.Cells.Item($rr,$colTot) ($acumSem[$nSem])
$rr++
$rowPct = $rr
SetV $ws2.Cells.Item($rr,$colNome) ($(if ($temMDO) { "% DO MATERIAL DESEMBOLSADO" } else { "% DO TOTAL DESEMBOLSADO" }))
$ac = 0.0
$denPct = if ($matTot -gt 0) { $matTot } else { 1 }
if ($hasPre) { $ac += $gastoSemMat[0]; SetV $ws2.Cells.Item($rr,$colPre) ($ac/$denPct) }
for ($k=1; $k -le $nSem; $k++) { $ac += $gastoSemMat[$k]; SetV $ws2.Cells.Item($rr,$colS1+$k-1) ($ac/$denPct) }
SetV $ws2.Cells.Item($rr,$colTot) (1)
$rr++
$rowFisP = $rr
SetV $ws2.Cells.Item($rr,$colNome) ("% FÍSICO PREVISTO ACUMULADO ($rv)")
if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) (0) }
for ($k=1; $k -le $nSem; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ($fisPrev[$k]) }
SetV $ws2.Cells.Item($rr,$colTot) (1)
$rr++
$rowFisR = $rr
SetV $ws2.Cells.Item($rr,$colNome) ("% FÍSICO REALIZADO ACUMULADO")
if ($hasPre) { SetV $ws2.Cells.Item($rr,$colPre) (0) }
for ($k=1; $k -le $semHoje; $k++) { SetV $ws2.Cells.Item($rr,$colS1+$k-1) ($fisReal[$k]) }
SetV $ws2.Cells.Item($rr,$colTot) ($pctRealHoje)

$blk = $ws2.Range($ws2.Cells.Item($rowGasto,$col0), $ws2.Cells.Item($rowFisR,$ultCol))
$blk.Font.Bold = $true; $blk.Borders.LineStyle = 1; $blk.Borders.Color = $C_CINZA
$ws2.Range($ws2.Cells.Item($rowGasto,$colPre), $ws2.Cells.Item($rowAcum,$ultCol)).NumberFormatLocal = '#.##0'
$ws2.Range($ws2.Cells.Item($rowPct,$colPre), $ws2.Cells.Item($rowFisR,$ultCol)).NumberFormatLocal = '0%'
$ws2.Range($ws2.Cells.Item($rowGasto,$col0), $ws2.Cells.Item($rowGasto,$ultCol)).Interior.Color = $C_MONEY
$ws2.Range($ws2.Cells.Item($rowAcum,$col0), $ws2.Cells.Item($rowAcum,$ultCol)).Interior.Color = $C_MONEY
if ($rowMdo -gt 0) { $ws2.Range($ws2.Cells.Item($rowMdo,$col0), $ws2.Cells.Item($rowMdo,$ultCol)).Interior.Color = BGR 226 239 218 }
if ($rowPago -gt 0) { $ws2.Range($ws2.Cells.Item($rowPago,$col0), $ws2.Cells.Item($rowPago,$ultCol)).Interior.Color = $(if ($temDG) { $C_DG } else { BGR 255 242 204 }) }
if ($rowDG -gt 0) { $ws2.Range($ws2.Cells.Item($rowDG,$col0), $ws2.Cells.Item($rowDG,$ultCol)).Interior.Color = $C_DG }
$ws2.Range($ws2.Cells.Item($rowPct,$col0), $ws2.Cells.Item($rowPct,$ultCol)).Interior.Color = $C_TOT
$ws2.Range($ws2.Cells.Item($rowFisP,$col0), $ws2.Cells.Item($rowFisP,$ultCol)).Interior.Color = $C_SVCHDR
$ws2.Range($ws2.Cells.Item($rowFisR,$col0), $ws2.Cells.Item($rowFisR,$ultCol)).Interior.Color = BGR 226 240 217
$ws2.Range($ws2.Cells.Item($rowGasto,$colNome), $ws2.Cells.Item($rowFisR,$colNome)).IndentLevel = 1

$rr += 2
SetV $ws2.Cells.Item($rr,$colNome) ("LEGENDA:")
$ws2.Cells.Item($rr,$colNome).Font.Bold = $true
$ws2.Cells.Item($rr,$colS1).Interior.Color = $C_GANTTR
SetV $ws2.Cells.Item($rr,$colS1+1) ("semana executada (realizado)")
$ws2.Cells.Item($rr+1,$colS1).Interior.Color = $C_GANTT
SetV $ws2.Cells.Item($rr+1,$colS1+1) ("semana prevista (a executar)")
$ws2.Range($ws2.Cells.Item($rr,$colS1+1),$ws2.Cells.Item($rr+1,$colS1+1)).Font.Size = 8

$ws2.Columns.Item(1).ColumnWidth = 2
$ws2.Columns.Item($col0).ColumnWidth = 3.5
$ws2.Columns.Item($colNome).ColumnWidth = 34
if ($hasPre) { $ws2.Columns.Item($colPre).ColumnWidth = 7 }
for ($k=0; $k -lt $nSem; $k++) { $ws2.Columns.Item($colS1+$k).ColumnWidth = 6.2 }
$ws2.Columns.Item($colTot).ColumnWidth = 15
$ws2.Rows.Item($hr).RowHeight = 16; $ws2.Rows.Item(2).RowHeight = 20
$ws2.Range($ws2.Cells.Item($hr+2,$colS1),$ws2.Cells.Item($rFimSvc,$colS1+$nSem-1)).HorizontalAlignment = -4108
$ws2.Activate()
$ws2.Cells.Item($hr+2,$colS1).Select() | Out-Null
$xl.ActiveWindow.FreezePanes = $true
$ws2.PageSetup.Orientation = 2; $ws2.PageSetup.Zoom = $false
$ws2.PageSetup.FitToPagesWide = 1; $ws2.PageSetup.FitToPagesTall = $false

# --------------------------------------------------- 3. CUSTO POR SERVICO
$ws3 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
$ws3.Name = "3. Custo por Serviço"; $ws3.Tab.Color = BGR 197 90 17
$ws3.Cells.Font.Name = "Calibri"; $ws3.Cells.Font.Size = 10
# com mao de obra a tabela vai ate a coluna K; sem ela, permanece em I
$cf3 = if ($temMDO) { "K" } else { "I" }
$cMat3 = 6; $cRat3 = 7
$cMdoI3 = 8; $cMdoC3 = 9
$cTot3 = if ($temMDO) { 10 } else { 8 }
$cPct3 = if ($temMDO) { 11 } else { 9 }
$LTot3 = if ($temMDO) { "J" } else { "H" }
$LPct3 = if ($temMDO) { "K" } else { "I" }
Titulo $ws3 "B2:$($cf3)3" "CUSTO POR SERVIÇO DO CRONOGRAMA  |  $TIT" 14
$ws3.Range("B4:$($cf3)4").Merge()
$notaW3 = "Custo direto = insumos e serviços vinculados à disciplina pela descrição (coluna C da aba LANÇAMENTO). Rateio = indiretos distribuídos proporcionalmente ao custo direto dos serviços já iniciados, conforme o realizado da revisão $rv."
if ($temDG) { $notaW3 += " Material inclui os itens de material, terceiros e indiretos da planilha do Diogo. CONTRATOS FECHADOS = fatia do contrato apropriada ao serviço (mão de obra dividida proporcionalmente ao material do escopo; empreitadas de fornecimento inteiras no serviço). CONTRATOS PAGOS = essa fatia x fração paga do contrato segundo a planilha do Diogo — é o incorrido. A conferência do material é K4 + planilha do Diogo." }
elseif ($temMDO) { $notaW3 += " MDO CONTRATADA = fatia do contrato de empreitada apropriada ao serviço, dividida proporcionalmente ao material gasto no escopo daquele contrato. MDO INCORRIDA = essa fatia x fração de semanas já executadas. A conferência com a K4 vale para material + rateio; a mão de obra ainda não foi paga." }
SetV $ws3.Range("B4") ($notaW3)
$ws3.Range("B4").Font.Size = 8; $ws3.Range("B4").Font.Italic = $true; $ws3.Range("B4").IndentLevel = 1
$ws3.Range("B4").WrapText = $true
if ($temMDO) { $ws3.Rows.Item(4).RowHeight = 26 }
$hr3 = 6
$cab = if ($temMDO) {
  @("#","SERVIÇO","PERÍODO NO CRONOGRAMA ($rv)","STATUS","MATERIAL DIRETO (R$)","RATEIO INDIRETOS (R$)",$rotI,$rotC,$(if ($temDG) { "CUSTO TOTAL — MAT + CONTRATOS (R$)" } else { "CUSTO TOTAL — MAT + MDO (R$)" }),"% DO TOTAL")
} else {
  @("#","SERVIÇO","PERÍODO NO CRONOGRAMA ($rv)","STATUS","CUSTO DIRETO (R$)","RATEIO INDIRETOS (R$)","CUSTO TOTAL (R$)","% DO TOTAL")
}
for ($i=0; $i -lt $cab.Count; $i++) { $cRef = $ws3.Cells.Item($hr3, 2+$i); SetV $cRef ($cab[$i]) }
Hdr $ws3 "B$($hr3):$($cf3)$($hr3)"
$ws3.Rows.Item($hr3).RowHeight = 30
$rr = $hr3 + 1; $p3 = $rr
foreach ($s in $svc) {
  $st = if ($s.SemR -eq 0) { "A iniciar" }
        elseif ($s.SemR -eq $s.Sem) { "Executado" }
        else { "Em execução ($($s.SemR) de $($s.Sem) sem.)" }
  SetV $ws3.Cells.Item($rr,2) ($s.N)
  SetV $ws3.Cells.Item($rr,3) ($s.Nome)
  SetV $ws3.Cells.Item($rr,4) ((PeriodoTexto $s.Wk))
  SetV $ws3.Cells.Item($rr,5) ($st)
  SetV $ws3.Cells.Item($rr,$cMat3) ($dir[$s.N])
  SetV $ws3.Cells.Item($rr,$cRat3) ($rat[$s.N])
  if ($temMDO) {
    SetV $ws3.Cells.Item($rr,$cMdoI3) ($mdoI[$s.N])
    SetV $ws3.Cells.Item($rr,$cMdoC3) ($mdoC[$s.N])
  }
  $tt = if ($temMDO) { $totMistoSvc[$s.N] } else { $tot[$s.N] }
  $den = if ($temMDO) { $matTot + $mdoTotC } else { $k4 }
  SetV $ws3.Cells.Item($rr,$cTot3) ($tt)
  SetV $ws3.Cells.Item($rr,$cPct3) ($(if ($den -gt 0) { $tt/$den } else { 0 }))
  if ($s.SemR -eq 0) { $ws3.Range("B$($rr):$($cf3)$($rr)").Font.Color = BGR 128 128 128 }
  $rr++
}
$rFim3 = $rr - 1
$ws3.Range("B$($p3):$($cf3)$($rFim3)").Borders.LineStyle = 1
$ws3.Range("B$($p3):$($cf3)$($rFim3)").Borders.Color = $C_CINZA
$ws3.Range("F$($p3):$($LTot3)$($rFim3)").NumberFormatLocal = '"R$" #.##0,00'
$ws3.Range("$($LPct3)$($p3):$($LPct3)$($rFim3)").NumberFormatLocal = '0,0%'
$ws3.Range("B$($p3):B$($rFim3)").HorizontalAlignment = -4108
$ws3.Range("D$($p3):E$($rFim3)").HorizontalAlignment = -4108
$ws3.Range("C$($p3):C$($rFim3)").IndentLevel = 1
# linha propria para o contrato que nao pode ser apropriado por falta de material

if ($temMDO -and $mdoNaoAprop -gt 0) {

  SetV $ws3.Cells.Item($rr,3) ("Mão de obra contratada ainda não apropriada (nenhum serviço do escopo tem material comprado)")
  SetV $ws3.Cells.Item($rr,5) ((($mdoOrf | ForEach-Object { $_.Rotulo }) -join "; "))
  SetV $ws3.Cells.Item($rr,$cMdoC3) ($mdoNaoAprop)
  if ($mdoNaoApropPago -gt 0) { SetV $ws3.Cells.Item($rr,$cMdoI3) ($mdoNaoApropPago) }
  SetV $ws3.Cells.Item($rr,$cTot3) ($mdoNaoAprop)
  $denO = $matTot + $mdoTotC
  SetV $ws3.Cells.Item($rr,$cPct3) ($(if ($denO -gt 0) { $mdoNaoAprop/$denO } else { 0 }))
  $ws3.Range("$($LPct3)$($rr)").NumberFormatLocal = '0,0%'
  $ws3.Range("B$($rr):$($cf3)$($rr)").Font.Italic = $true
  $ws3.Range("B$($rr):$($cf3)$($rr)").Interior.Color = BGR 255 242 204
  $ws3.Range("B$($rr):$($cf3)$($rr)").Borders.LineStyle = 1
  $ws3.Range("B$($rr):$($cf3)$($rr)").Borders.Color = $C_CINZA
  $ws3.Range("F$($rr):$($LTot3)$($rr)").NumberFormatLocal = '"R$" #.##0,00'
  $ws3.Range("C$rr").IndentLevel = 1
  $rr++
}
$rUlt3 = $rr - 1
SetV $ws3.Cells.Item($rr,3) ("TOTAL GERAL DA OBRA")
$Lmat = ColLetra $cMat3; $Lrat = ColLetra $cRat3
foreach ($cc in @($cMat3, $cRat3, $cTot3, $cPct3) + $(if ($temMDO) { @($cMdoI3, $cMdoC3) } else { @() })) {
  $L = ColLetra $cc
  $ws3.Cells.Item($rr,$cc).Formula = "=SUM($L$($p3):$L$($rUlt3))"
}
$ws3.Range("B$($rr):$($cf3)$($rr)").Font.Bold = $true
$ws3.Range("B$($rr):$($cf3)$($rr)").Interior.Color = $C_TOT
$ws3.Range("B$($rr):$($cf3)$($rr)").Borders.LineStyle = 1
$ws3.Range("F$($rr):$($LTot3)$($rr)").NumberFormatLocal = '"R$" #.##0,00'
$ws3.Range("$($LPct3)$($rr):$($LPct3)$($rr)").NumberFormatLocal = '0,0%'
$ws3.Range("C$rr").IndentLevel = 1
$rTot3 = $rr; $rr++
# mao de obra ja paga pela aba LANCAMENTO: memorando fora da soma, porque e
# parcela da MDO contratada que ja consta acima — somar de novo duplicaria
$rPago3 = 0
if ($mdoPagoTot -gt 0) {
  $rPago3 = $rr
  SetV $ws3.Cells.Item($rr,3) ("(+) Mão de obra de equipe JÁ PAGA pela aba LANÇAMENTO, por conta do contrato acima")
  SetV $ws3.Cells.Item($rr,$cTot3) ($mdoPagoTot)
  $ws3.Range("$($LTot3)$rr").NumberFormatLocal = '"R$" #.##0,00'
  $ws3.Range("C$($rr):$($LTot3)$($rr)").Font.Italic = $true; $ws3.Range("C$rr").IndentLevel = 1
  $ws3.Range("C$($rr):$($LTot3)$($rr)").Interior.Color = BGR 255 242 204
  $rr++
}
$rotConf = if ($mdoPagoTot -gt 0) {
  "Conferência: material + rateio + mão de obra já paga = célula K4 da planilha de controle financeiro"
} elseif ($temMDO) {
  "Conferência do MATERIAL (direto + rateio): célula K4 da planilha de controle financeiro"
} else {
  "Conferência: célula K4 da planilha de controle financeiro"
}
SetV $ws3.Cells.Item($rr,3) ($rotConf)
SetV $ws3.Cells.Item($rr,$cTot3) ($k4)
$ws3.Range("$($LTot3)$rr").NumberFormatLocal = '"R$" #.##0,00'
$ws3.Range("C$($rr):$($LTot3)$($rr)").Font.Italic = $true; $ws3.Range("C$rr").IndentLevel = 1
$rConf3 = $rr; $rr++
$rDG3 = 0
if ($temDG) {
  $rDG3 = $rr
  SetV $ws3.Cells.Item($rr,3) ("(+) Planilha do Diogo: material, terceiros e indiretos que não passam pela aba LANÇAMENTO")
  SetV $ws3.Cells.Item($rr,$cTot3) ($dgMatTot)
  $ws3.Range("$($LTot3)$rr").NumberFormatLocal = '"R$" #.##0,00'
  $ws3.Range("C$($rr):$($LTot3)$($rr)").Font.Italic = $true; $ws3.Range("C$rr").IndentLevel = 1
  $ws3.Range("C$($rr):$($LTot3)$($rr)").Interior.Color = $C_DG
  $rr++
}
SetV $ws3.Cells.Item($rr,3) ("Diferença")
$Lm = ColLetra $cMat3; $Lr = ColLetra $cRat3
$parcPago = if ($rPago3 -gt 0) { "+$($LTot3)$rPago3" } else { "" }
$parcDG = if ($rDG3 -gt 0) { "-$($LTot3)$rDG3" } else { "" }
$ws3.Cells.Item($rr,$cTot3).Formula = "=$Lm$rTot3+$Lr$rTot3$parcPago-$($LTot3)$rConf3$parcDG"
$ws3.Range("$($LTot3)$rr").NumberFormatLocal = '"R$" #.##0,00'
$ws3.Range("C$($rr):$($LTot3)$($rr)").Font.Bold = $true
$ws3.Range("C$($rr):$($LTot3)$($rr)").Interior.Color = BGR 226 240 217
$ws3.Range("C$rr").IndentLevel = 1
$ws3.Columns.Item(1).ColumnWidth = 2;  $ws3.Columns.Item(2).ColumnWidth = 4
$ws3.Columns.Item(3).ColumnWidth = 36; $ws3.Columns.Item(4).ColumnWidth = 36   # 3 blocos de datas (AC) cabem
$ws3.Columns.Item(5).ColumnWidth = 22; $ws3.Columns.Item(6).ColumnWidth = 16
$ws3.Columns.Item(7).ColumnWidth = 17
if ($temMDO) {
  $ws3.Columns.Item(8).ColumnWidth = 16; $ws3.Columns.Item(9).ColumnWidth = 17
  $ws3.Columns.Item(10).ColumnWidth = 19; $ws3.Columns.Item(11).ColumnWidth = 10
} else {
  $ws3.Columns.Item(8).ColumnWidth = 16; $ws3.Columns.Item(9).ColumnWidth = 10
}
$colGraf3 = if ($temMDO) { 13 } else { 11 }
$co = $ws3.ChartObjects().Add(($ws3.Cells.Item(6,$colGraf3).Left), ($ws3.Rows.Item(6).Top), 660, 430)
# 58 = xlBarStacked. NAO usar 57 (xlBarClustered) com Overlap=100: aquilo nao
# empilha, desenha as series sobrepostas a partir do zero, e a maior esconde as
# outras — a barra passa a medir max(serie) em vez da soma.
$ch = $co.Chart; $ch.ChartType = 58
$catR3 = $ws3.Range("C$($p3):C$($rFim3)")
$LMat = ColLetra $cMat3; $LRat = ColLetra $cRat3
[void](AddSerie $ch "Material direto"     $ws3.Range("$LMat$($p3):$LMat$($rFim3)") $catR3)
[void](AddSerie $ch "Rateio de indiretos" $ws3.Range("$LRat$($p3):$LRat$($rFim3)") $catR3)
if ($temMDO) {
  $LMi = ColLetra $cMdoI3
  [void](AddSerie $ch $(if ($temDG) { "Contratos pagos (incorrido)" } else { "Mão de obra incorrida" }) $ws3.Range("$LMi$($p3):$LMi$($rFim3)") $catR3)
}
$ch.HasTitle = $true
$ch.ChartTitle.Text = if ($temDG) { "Custo por serviço — material + rateio + contratos pagos (empilhado)" } elseif ($temMDO) { "Custo por serviço — material + rateio + mão de obra (empilhado)" } else { "Custo por serviço — material + rateio de indiretos (empilhado)" }
$ch.ChartTitle.Font.Size = 11
$ch.ChartGroups(1).GapWidth = 40
# categorias de cima para baixo na ordem da tabela (1. Demolicao no topo)
try { $ch.Axes(1).ReversePlotOrder = $true; $ch.Axes(1).Crosses = 2 } catch { }
$ch.SeriesCollection(1).Format.Fill.ForeColor.RGB = $C_GANTTX
$ch.SeriesCollection(2).Format.Fill.ForeColor.RGB = BGR 237 125 49
if ($temMDO) { $ch.SeriesCollection(3).Format.Fill.ForeColor.RGB = BGR 112 173 71 }
$ch.HasLegend = $true; $ch.Legend.Position = -4107
$ch.Axes(1).TickLabels.Font.Size = 8; $ch.Axes(2).TickLabels.Font.Size = 8
$ch.Axes(2).TickLabels.NumberFormatLocal = '#.##0'

# ------------------------------------------------------------- 4. CURVA S
$ws4 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
$ws4.Name = "4. Curva S"; $ws4.Tab.Color = BGR 112 173 71
$ws4.Cells.Font.Name = "Calibri"; $ws4.Cells.Font.Size = 10
Titulo $ws4 "B2:H3" "CURVA S — FÍSICO PREVISTO x REALIZADO x DESEMBOLSO  |  $TIT" 13
$ws4.Range("B4:H4").Merge()
$notaW4 = "Físico previsto e realizado: % acumulado ponderado pela duração (semanas) de cada serviço no cronograma revisão $rv. Financeiro: % acumulado do desembolso medido contra o custo projetado de R$ " + ("{0:N2}" -f $custoProj) + ", obtido extrapolando o desembolso atual pelo avanço físico REALIZADO de " + ("{0:P1}" -f $pctRealHoje) + "."
if ($temDG) {
  $notaW4 = "Físico previsto e realizado: % acumulado ponderado pela duração (semanas) de cada serviço no cronograma revisão $rv. Financeiro: acumulado de MATERIAL (aba LANÇAMENTO + planilha do Diogo) mais CONTRATOS PAGOS na data do pagamento (planilha do Diogo), medido contra o custo projetado de R$ " + ("{0:N2}" -f $custoProj) + " = R$ " + ("{0:N2}" -f $custoProjMat) + " de material (extrapolação do desembolso atual pelo avanço físico REALIZADO de " + ("{0:P1}" -f $pctRealHoje) + ") mais R$ " + ("{0:N2}" -f $mdoTotC) + " de contratos fechados."
} elseif ($temMDO) {
  $notaW4 = "Físico previsto e realizado: % acumulado ponderado pela duração (semanas) de cada serviço no cronograma revisão $rv. Financeiro: acumulado de MATERIAL desembolsado mais MÃO DE OBRA apropriada no tempo, medido contra o custo projetado de R$ " + ("{0:N2}" -f $custoProj) + " = R$ " + ("{0:N2}" -f $custoProjMat) + " de material (extrapolação do desembolso atual pelo avanço físico REALIZADO de " + ("{0:P1}" -f $pctRealHoje) + ") mais R$ " + ("{0:N2}" -f $mdoTotC) + " de mão de obra já contratada por preço fechado."
}
SetV $ws4.Range("B4") ($notaW4)
$ws4.Range("B4").Font.Size = 8; $ws4.Range("B4").Font.Italic = $true
$ws4.Range("B4").IndentLevel = 1; $ws4.Rows.Item(4).RowHeight = 26; $ws4.Range("B4").WrapText = $true
$hr4 = 6
$rotAcum4 = if ($temDG) { "CUSTO ACUM. — MAT + CONTRATOS PAGOS (R$)" } elseif ($temMDO) { "CUSTO ACUM. — MAT + MDO (R$)" } else { "DESEMBOLSO ACUM. (R$)" }
$cab4 = @("SEMANA","INÍCIO","FÍSICO PREVISTO ACUM. (%)","FÍSICO REALIZADO ACUM. (%)",$rotAcum4,"FINANCEIRO ACUM. (%)","DESVIO FIN. x FÍSICO (pp)")
for ($i=0; $i -lt $cab4.Count; $i++) { $cRef = $ws4.Cells.Item($hr4, 2+$i); SetV $cRef ($cab4[$i]) }
Hdr $ws4 "B$($hr4):H$($hr4)"
$ws4.Rows.Item($hr4).RowHeight = 30
$rr = $hr4 + 1; $p1 = $rr
$ws4.Range("C$($p1):C$($p1 + $nSem)").NumberFormatLocal = "@"
for ($k=1; $k -le $nSem; $k++) {
  $ac = $acumSem[$k]   # mesma serie da aba 2
  SetV $ws4.Cells.Item($rr,2) ("S$k")
  SetV $ws4.Cells.Item($rr,3) ($semanas[$k-1].Ini.ToString("dd/MM/yy"))
  SetV $ws4.Cells.Item($rr,4) ($fisPrev[$k])
  if ($k -le $semHoje) {
    SetV $ws4.Cells.Item($rr,5) ($fisReal[$k])
    SetV $ws4.Cells.Item($rr,6) ($ac)
    $fin = if ($custoProj -gt 0) { $ac/$custoProj } else { 0 }
    SetV $ws4.Cells.Item($rr,7) ($fin)
    SetV $ws4.Cells.Item($rr,8) ($fin - $fisReal[$k])
  }
  $rr++
}
$rFim4 = $rr - 1
$ws4.Range("B$($p1):H$($rFim4)").Borders.LineStyle = 1
$ws4.Range("B$($p1):H$($rFim4)").Borders.Color = $C_CINZA
$ws4.Range("D$($p1):E$($rFim4)").NumberFormatLocal = '0,0%'
$ws4.Range("F$($p1):F$($rFim4)").NumberFormatLocal = '"R$" #.##0'
$ws4.Range("G$($p1):H$($rFim4)").NumberFormatLocal = '0,0%'
$ws4.Range("B$($p1):C$($rFim4)").HorizontalAlignment = -4108
$ws4.Range("E$($p1):E$($p1+$semHoje-1)").Interior.Color = BGR 226 240 217
$ws4.Columns.Item(1).ColumnWidth = 2;  $ws4.Columns.Item(2).ColumnWidth = 9
$ws4.Columns.Item(3).ColumnWidth = 11; $ws4.Columns.Item(4).ColumnWidth = 21
$ws4.Columns.Item(5).ColumnWidth = 21; $ws4.Columns.Item(6).ColumnWidth = 20
$ws4.Columns.Item(7).ColumnWidth = 19; $ws4.Columns.Item(8).ColumnWidth = 15
$co4 = $ws4.ChartObjects().Add(($ws4.Cells.Item(6,10).Left), ($ws4.Rows.Item(6).Top), 640, 420)
$ch4 = $co4.Chart; $ch4.ChartType = 4
$catR4 = $ws4.Range("B$($p1):B$($rFim4)")
[void](AddSerie $ch4 "Físico previsto ($rv)" $ws4.Range("D$($p1):D$($rFim4)") $catR4)
[void](AddSerie $ch4 "Físico realizado"      $ws4.Range("E$($p1):E$($rFim4)") $catR4)
[void](AddSerie $ch4 "Financeiro realizado"  $ws4.Range("G$($p1):G$($rFim4)") $catR4)
$ch4.HasTitle = $true
$ch4.ChartTitle.Text = "Curva S — físico previsto x realizado x financeiro"
$ch4.ChartTitle.Font.Size = 12
$ch4.SeriesCollection(1).Format.Line.ForeColor.RGB = $C_GANTT
$ch4.SeriesCollection(1).Format.Line.Weight = 2.5
$ch4.SeriesCollection(2).Format.Line.ForeColor.RGB = $C_GANTTR
$ch4.SeriesCollection(2).Format.Line.Weight = 3
$ch4.SeriesCollection(3).Format.Line.ForeColor.RGB = BGR 237 125 49
$ch4.SeriesCollection(3).Format.Line.Weight = 2.5
$ch4.Axes(2).TickLabels.NumberFormatLocal = '0%'
$ch4.Axes(2).MinimumScale = 0; $ch4.Axes(2).MaximumScale = 1
$ch4.Axes(1).TickLabels.Font.Size = 8; $ch4.Axes(2).TickLabels.Font.Size = 8
$ch4.HasLegend = $true; $ch4.Legend.Position = -4107

# ------------------------------------------- 5. LANCAMENTOS CLASSIFICADOS
$ws5 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
$ws5.Name = "5. Lançamentos Classificados"; $ws5.Tab.Color = BGR 128 128 128
$ws5.Cells.Font.Name = "Calibri"; $ws5.Cells.Font.Size = 9
Titulo $ws5 "B2:K3" "RASTREABILIDADE — TODOS OS LANÇAMENTOS CLASSIFICADOS  |  $TIT" 13
$ws5.Range("B4:K4").Merge()
SetV $ws5.Range("B4") ("Cada linha corresponde a uma linha da aba LANÇAMENTO da planilha de controle financeiro. 'Linha orig.' permite conferência direta na planilha de origem.")
$ws5.Range("B4").Font.Size = 8; $ws5.Range("B4").Font.Italic = $true; $ws5.Range("B4").IndentLevel = 1
$hr5 = 6
$cab5 = @("LINHA ORIG.","ITEM","DATA","SEMANA","DESCRIÇÃO (col. C)","FORNECEDOR","VALOR (col. G)","SERVIÇO ALOCADO","VALOR ALOCADO","OBS.")
for ($i=0; $i -lt $cab5.Count; $i++) { $cRef = $ws5.Cells.Item($hr5, 2+$i); SetV $cRef ($cab5[$i]) }
Hdr $ws5 "B$($hr5):K$($hr5)"
$ws5.Rows.Item($hr5).RowHeight = 26
$nomeSvc = @{}; foreach ($s in $svc) { $nomeSvc[[string]$s.N] = "$($s.N). $($s.Nome)" }
$nomeSvc['IND'] = "INDIRETO (rateado)"
$nomeSvc['MDOPG'] = "MÃO DE OBRA PAGA (por conta do contrato)"
$nomeSvc['ACOMP'] = "FORA DA BASE (acompanhamento técnico)"
foreach ($ct in $CONTRATOS) { $nomeSvc["PG:$($ct.Chave)"] = "CONTRATO PAGO — " + $ct.Rotulo }
$rr = $hr5 + 1; $p5 = $rr
$ws5.Range("D$($p5):D$($p5 + 2*$lin.Count + 5)").NumberFormatLocal = "@"
$mdoRows = @(); $CLS.Keys | ForEach-Object { if (($CLS[$_] | ForEach-Object { $_[0] }) -contains 'MDOSEM') { $mdoRows += $_ } }
foreach ($x in ($lin | Sort-Object { $_.Data }, { $_.Row })) {
  $kk = SemanaDe $x.Data
  $rot = if ($kk -eq 0) { "Pré-obra" } elseif ($kk -gt $nSem) { "Após S$nSem" } else { "S$kk" }
  $det = $aloc[$x.Row]; $first = $true
  foreach ($d in $det) {
    SetV $ws5.Cells.Item($rr,2) ($x.Row)
    SetV $ws5.Cells.Item($rr,3) ($x.Item)
    SetV $ws5.Cells.Item($rr,4) ($x.Data.ToString("dd/MM/yyyy"))
    SetV $ws5.Cells.Item($rr,5) ($rot)
    SetV $ws5.Cells.Item($rr,6) ($x.Desc)
    SetV $ws5.Cells.Item($rr,7) ($x.Forn)
    if ($first) { SetV $ws5.Cells.Item($rr,8) ($x.Val) }
    SetV $ws5.Cells.Item($rr,9) ($nomeSvc[$d.C])
    SetV $ws5.Cells.Item($rr,10) ($d.V)
    $obs = @()
    if ($x.Fix) { $obs += "data corrigida: a célula F da origem continha o valor da nota" }
    if ($mdoRows -contains $x.Row -and $temMDO) { $obs += "pagamento de mão de obra de equipe por conta do contrato de empreitada — não é material e não recebe rateio; já está contemplado na MDO contratada da aba 3" }
    elseif ($mdoRows -contains $x.Row) { $obs += "mão de obra da semana, dividida entre os serviços ativos em $rot ($rv)" }
    elseif ($det.Count -gt 1) { $obs += "rateio entre disciplinas" }
    if ($EQROW.ContainsKey($x.Row) -and $noEscopo -contains [int]("0" + ($d.C -replace '\D',''))) { $obs += "equipamento ou mão de obra de terceiro: fora da base que divide a mão de obra do empreiteiro" }
    if ($d.C -eq 'ACOMP') { $obs += "acompanhamento técnico: valor retirado da planilha de controle — passa a ser acompanhado pelo Diogo (DG) em planilha à parte; linha mantida como histórico" }
    elseif ($x.Val -eq 0) { $obs += "estornado/cancelado — valor zero na origem" }
    SetV $ws5.Cells.Item($rr,11) (($obs -join "; "))
    $first = $false; $rr++
  }
}
$rFim5 = $rr - 1
$ws5.Range("B$($p5):K$($rFim5)").Borders.LineStyle = 1
$ws5.Range("B$($p5):K$($rFim5)").Borders.Color = $C_CINZA2
$ws5.Range("H$($p5):H$($rFim5)").NumberFormatLocal = '"R$" #.##0,00'
$ws5.Range("J$($p5):J$($rFim5)").NumberFormatLocal = '"R$" #.##0,00'
$ws5.Range("B$($p5):E$($rFim5)").HorizontalAlignment = -4108
SetV $ws5.Cells.Item($rr,7) ($(if ($temMDO) { "TOTAL DOS LANÇAMENTOS (confere com a K4)" } else { "TOTAL" }))
$ws5.Cells.Item($rr,8).Formula  = "=SUM(H$($p5):H$($rFim5))"
$ws5.Cells.Item($rr,10).Formula = "=SUM(J$($p5):J$($rFim5))"
$ws5.Range("G$($rr):K$($rr)").Font.Bold = $true
$ws5.Range("G$($rr):K$($rr)").Interior.Color = $C_TOT
$ws5.Range("H$($rr):J$($rr)").NumberFormatLocal = '"R$" #.##0,00'
$ws5.Range("G$($rr):K$($rr)").Borders.LineStyle = 1

# ---- bloco separado: planilha do Diogo (lilas), item a item
if ($temDG) {
  $rr += 3
  $ws5.Range("B$($rr):K$($rr)").Merge()
  SetV $ws5.Range("B$rr") ("CUSTOS VIA PLANILHA DO DIOGO — '$dgArq', tabela '$rotObra' (não passam pela aba LANÇAMENTO). Material, terceiros e indiretos somam ao material da obra; pagamentos de contrato são o INCORRIDO dos contratos do bloco abaixo.")
  Hdr $ws5 "B$($rr):K$($rr)"; $ws5.Range("B$($rr):K$($rr)").Interior.Color = $C_DGHDR
  $ws5.Range("B$rr").HorizontalAlignment = -4131; $ws5.Range("B$rr").IndentLevel = 1
  $rr++
  $pD5 = $rr
  $ws5.Range("D$($pD5):D$($pD5 + 2*$dgLin.Count + 5)").NumberFormatLocal = "@"
  foreach ($x in ($dgLin | Sort-Object { $_.Data }, { $_.Item })) {
    $kk = SemanaDe $x.Data
    $rot = if ($kk -eq 0) { "Pré-obra" } elseif ($kk -gt $nSem) { "Após S$nSem" } else { "S$kk" }
    $det = $dgAloc[$x.Item]; $first = $true
    foreach ($d in $det) {
      SetV $ws5.Cells.Item($rr,2) ("DG " + $x.Item)
      SetV $ws5.Cells.Item($rr,3) ("Diogo")
      SetV $ws5.Cells.Item($rr,4) ($x.Data.ToString("dd/MM/yyyy"))
      SetV $ws5.Cells.Item($rr,5) ($rot)
      SetV $ws5.Cells.Item($rr,6) ($x.Desc)
      SetV $ws5.Cells.Item($rr,7) ($x.Forn)
      if ($first) { SetV $ws5.Cells.Item($rr,8) ($x.Val) }
      SetV $ws5.Cells.Item($rr,9) ($nomeSvc[$d.C])
      SetV $ws5.Cells.Item($rr,10) ($d.V)
      $obs = @("planilha do Diogo, item " + $x.Item)
      if ($d.C -like 'PG:*') { $obs += "pagamento por conta do contrato: é o incorrido do contrato, não é material e não recebe rateio" }
      elseif ($x.Desc -match '(?i)acompanhamento') { $obs += "acompanhamento técnico: entra como indireto pela planilha do Diogo (decisão de 03/11/2026)" }
      elseif ($d.C -eq 'IND') { $obs += "indireto: entra no rateio" }
      if ($dgEq.ContainsKey($x.Item) -and $noEscopo -contains [int]("0" + ($d.C -replace '\D',''))) { $obs += "terceiro/equipamento: fora da base que divide a mão de obra do empreiteiro" }
      if ($det.Count -gt 1) { $obs += "rateio entre disciplinas" }
      SetV $ws5.Cells.Item($rr,11) (($obs -join "; "))
      $first = $false; $rr++
    }
  }
  $rFimD5 = $rr - 1
  $ws5.Range("B$($pD5):K$($rFimD5)").Interior.Color = $C_DG
  $ws5.Range("B$($pD5):K$($rFimD5)").Borders.LineStyle = 1
  $ws5.Range("B$($pD5):K$($rFimD5)").Borders.Color = $C_CINZA2
  $ws5.Range("H$($pD5):H$($rFimD5)").NumberFormatLocal = '"R$" #.##0,00'
  $ws5.Range("J$($pD5):J$($rFimD5)").NumberFormatLocal = '"R$" #.##0,00'
  $ws5.Range("B$($pD5):E$($rFimD5)").HorizontalAlignment = -4108
  foreach ($tl in @(
      @("TOTAL DA PLANILHA DO DIOGO", $dgTot, $true),
      @("   dos quais material, terceiros e indiretos — somam ao material (fora da K4)", $dgMatTot, $false),
      @("   dos quais pagamentos de contratos — incorrido dos contratos", $dgPagoTot, $false))) {
    SetV $ws5.Cells.Item($rr,7) ($tl[0]); SetV $ws5.Cells.Item($rr,10) ($tl[1])
    $ws5.Range("G$($rr):K$($rr)").Interior.Color = $(if ($tl[2]) { $C_TOT } else { $C_DG })
    $ws5.Range("G$($rr):K$($rr)").Font.Bold = $tl[2]; $ws5.Range("G$($rr):K$($rr)").Font.Italic = -not $tl[2]
    $ws5.Range("J$($rr)").NumberFormatLocal = '"R$" #.##0,00'
    $ws5.Range("G$($rr):K$($rr)").Borders.LineStyle = 1
    $rr++
  }
}

# ---- bloco separado: mao de obra contratada, que nao entra no total do material
if ($temMDO) {
  $rr += 3
  $ws5.Range("B$($rr):K$($rr)").Merge()
  SetV $ws5.Range("B$rr") ($(if ($temDG) { "CONTRATOS FECHADOS — origem: aba QUADRO FECHAMENTOS (mão de obra) e planilha do Diogo (empreitadas de fornecimento); o PAGO vem da planilha do Diogo e é o incorrido. Não entra no total de material acima." } else { "MÃO DE OBRA CONTRATADA — origem: aba QUADRO FECHAMENTOS da planilha de controle financeiro (não entra no total de material acima)" }))
  Hdr $ws5 "B$($rr):K$($rr)"
  $ws5.Range("B$rr").HorizontalAlignment = -4131; $ws5.Range("B$rr").IndentLevel = 1
  $rr++
  $pM5 = $rr
  $ordem = @($mdoDet | Sort-Object @{E={$_.Chave}}, @{E={[int]$_.N}})
  $chaveAnt = ""
  $pctCtTxt = @{}; foreach ($cr in $ctResumo) { $pctCtTxt[$cr.Chave] = $cr }
  foreach ($d in $ordem) {
    $nm = @($svc | Where-Object { $_.N -eq $d.N })
    $nomeS = if ($nm.Count -gt 0) { "$($d.N). $($nm[0].Nome)" } else { "$($d.N)." }
    SetV $ws5.Cells.Item($rr,2) ($(if ($d.Direto) { "Diogo" } else { "quadro" }))
    SetV $ws5.Cells.Item($rr,3) ($(if ($d.Direto) { "EMPR" } else { "MDO" }))
    SetV $ws5.Cells.Item($rr,5) ($(if ($nm.Count -gt 0) { (PeriodoTexto $nm[0].Wk) } else { "" }))
    SetV $ws5.Cells.Item($rr,6) ($(if ($d.Direto) { "Empreitada contratada — " } else { "Mão de obra contratada — " }) + $d.Rotulo)
    SetV $ws5.Cells.Item($rr,7) ($d.Chave)
    if ($d.Chave -ne $chaveAnt) { SetV $ws5.Cells.Item($rr,8) ($d.Contrato); $chaveAnt = $d.Chave }
    SetV $ws5.Cells.Item($rr,9) ($nomeS)
    SetV $ws5.Cells.Item($rr,10) ($d.Val)
    $obsM = if ($d.Direto) { "empreitada inteira no serviço do escopo (sem divisão por material)" } else { "proporcional ao material: R$ " + ("{0:N2}" -f $d.Mat) + " de R$ " + ("{0:N2}" -f $d.Base) + " do escopo = " + ("{0:P1}" -f $d.Pct) }
    if ($temDG -and $pctCtTxt.ContainsKey($d.Chave)) {
      $cr = $pctCtTxt[$d.Chave]
      $obsM += "; pago " + ("{0:P1}" -f $cr.Pct) + " do contrato (planilha do Diogo) → incorrido neste serviço R$ " + ("{0:N2}" -f $d.Inc)
      if ($cr.Desvio -gt 0) { $obsM += "; DESVIO: combinado R$ " + ("{0:N2}" -f $cr.VQuadro) + " no quadro, pago R$ " + ("{0:N2}" -f $cr.Pago) + " (+R$ " + ("{0:N2}" -f $cr.Desvio) + ")" }
    }
    if ($temDG -and $pctCtTxt.ContainsKey($d.Chave) -and $pctCtTxt[$d.Chave].Desvio -gt 0) { $ws5.Range("B$($rr):K$($rr)").Interior.Color = BGR 255 199 206 }
    SetV $ws5.Cells.Item($rr,11) ($obsM)
    if ($d.Direto) { $ws5.Range("B$($rr):K$($rr)").Interior.Color = $C_DG }
    $rr++
  }
  foreach ($o in $mdoOrf) {
    SetV $ws5.Cells.Item($rr,2) ("quadro")
    SetV $ws5.Cells.Item($rr,3) ("MDO")
    SetV $ws5.Cells.Item($rr,6) ("Mão de obra contratada — " + $o.Rotulo)
    SetV $ws5.Cells.Item($rr,8) ($o.Val)
    SetV $ws5.Cells.Item($rr,9) ("NÃO APROPRIADA")
    SetV $ws5.Cells.Item($rr,10) ($o.Val)
    SetV $ws5.Cells.Item($rr,11) ("nenhum serviço do escopo tem material comprado; será apropriada quando o material entrar")
    $ws5.Range("B$($rr):K$($rr)").Font.Italic = $true
    $ws5.Range("B$($rr):K$($rr)").Interior.Color = BGR 255 242 204
    $rr++
  }
  $rFimM5 = $rr - 1
  $ws5.Range("B$($pM5):K$($rFimM5)").Borders.LineStyle = 1
  $ws5.Range("B$($pM5):K$($rFimM5)").Borders.Color = $C_CINZA2
  $ws5.Range("H$($pM5):J$($rFimM5)").NumberFormatLocal = '"R$" #.##0,00'
  $ws5.Range("B$($pM5):E$($rFimM5)").HorizontalAlignment = -4108
  SetV $ws5.Cells.Item($rr,7) ("TOTAL DA MÃO DE OBRA CONTRATADA")
  $ws5.Cells.Item($rr,8).Formula  = "=SUM(H$($pM5):H$($rFimM5))"
  $ws5.Cells.Item($rr,10).Formula = "=SUM(J$($pM5):J$($rFimM5))"
  $ws5.Range("G$($rr):K$($rr)").Font.Bold = $true
  $ws5.Range("G$($rr):K$($rr)").Interior.Color = $C_TOT
  $ws5.Range("H$($rr):J$($rr)").NumberFormatLocal = '"R$" #.##0,00'
  $ws5.Range("G$($rr):K$($rr)").Borders.LineStyle = 1
}
$ws5.Columns.Item(1).ColumnWidth = 2;  $ws5.Columns.Item(2).ColumnWidth = 9
$ws5.Columns.Item(3).ColumnWidth = 6;  $ws5.Columns.Item(4).ColumnWidth = 11
$ws5.Columns.Item(5).ColumnWidth = 9;  $ws5.Columns.Item(6).ColumnWidth = 62
$ws5.Columns.Item(7).ColumnWidth = 26; $ws5.Columns.Item(8).ColumnWidth = 13
$ws5.Columns.Item(9).ColumnWidth = 30; $ws5.Columns.Item(10).ColumnWidth = 13
$ws5.Columns.Item(11).ColumnWidth = 44
$ws5.Range("B$($hr5):K$($rFim5)").AutoFilter() | Out-Null
$ws5.Activate(); $ws5.Range("B$p5").Select() | Out-Null
$xl.ActiveWindow.FreezePanes = $true

# --------------------------------------------------------- 6. CRITERIOS
$ws6 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
$ws6.Name = "6. Critérios"; $ws6.Tab.Color = BGR 68 84 106
$ws6.Cells.Font.Name = "Calibri"; $ws6.Cells.Font.Size = 10
Titulo $ws6 "B2:F3" "CRITÉRIOS DE APROPRIAÇÃO E RASTREABILIDADE" 13

# --- textos que dependem do que esta obra tem ---
$txtMDO = if ($mdoRows.Count -gt 0) {
  "Pagamentos semanais de equipe própria são distribuídos em partes iguais entre os serviços com barra na semana do pagamento, segundo o cronograma revisado. Como a revisão registra a execução real, essa distribuição acompanha o que de fato ocorreu em campo."
} else {
  "Esta obra não tem mão de obra de equipe própria lançada: esse controle é feito em outro setor da empresa. Todos os lançamentos desta base são materiais ou serviços contratados de terceiros."
}

$descont = @($svc | Where-Object { $_.Gap } | ForEach-Object { $_.Nome })
$antecip = @($svc | Where-Object { $_.SemR -eq 0 -and $dir[$_.N] -gt 0 } | ForEach-Object { $_.Nome })

$ressalvas = @()
$ressalvas += ("O peso físico de cada serviço é a sua duração em semanas, não o seu custo. Uma semana vale sempre " + ("{0:P1}" -f (1/$totSvcSem)) + ", seja da Limpeza Final ou das Instalações Elétricas — que respondem por " + ("{0:P1}" -f ($tot[4]/$k4)) + " do desembolso. Por isso " + ("{0:P1}" -f $pctRealHoje) + " de avanço físico não significa que essa proporção do dinheiro foi gasta.")
$ressalvas += "Por consequência da ressalva anterior, o custo projetado tende a ser conservador quando os materiais de maior valor já foram adquiridos. Deve ser lido como ordem de grandeza."
$ressalvas += "Lançamentos estornados ou cancelados constam da aba 5 com valor zero, preservando a numeração de origem."
$sAC = $svcAC[0]
$ressalvas += ("Desde a emissão R07 o ar-condicionado é a etapa $N_AC do cronograma, logo abaixo de Instalações Elétricas, e as etapas seguintes subiram um número (Hidráulica passou a 6, Limpeza Final a 18). Aparelhos, infra e instalação somam R$ " + ("{0:N2}" -f $dir[$N_AC]) + " de custo direto que até a R06 estavam em Instalações Elétricas. A etapa acrescentou $($sAC.Sem) semana(s)-serviço à grade, por isso o avanço físico desta emissão não é diretamente comparável com o das anteriores. As barras foram propostas a partir da planilha financeira (semanas dos lançamentos de infra, de instalação e da compra de gás) e convém conferi-las no cronograma: " + (PeriodoTexto $sAC.Wk) + ".")
if ($acompRows.Count -gt 0) {
  $ressalvas += ("O acompanhamento técnico saiu desta base em 03/11/2026: a planilha de controle financeiro manteve as $($acompRows.Count) linhas de pagamento como histórico, mas retirou o valor, que passa a ser controlado pelo Diogo (DG) em planilha à parte. Com isso a célula K4, os indiretos, o fator de rateio e o custo projetado ficam menores que nas emissões anteriores sem que nada tenha mudado em campo.")
}
if ($descont.Count -gt 0) {
  $ressalvas += ("Etapas com execução descontínua nesta revisão: " + ($descont -join "; ") + ". Elas retornam ao cronograma após um intervalo, e a aba 3 mostra os blocos de datas de cada uma.")
}
if ($antecip.Count -gt 0) {
  $ressalvas += ("Serviços ainda não iniciados podem exibir custo direto sem rateio de indiretos: é material adquirido antecipadamente. Nesta obra: " + ($antecip -join ", ") + ".")
}
# Etapa sem nenhuma celula pintada nao entra no denominador do avanco fisico:
# o percentual fica superestimado e o leitor precisa saber disso.
# etapa marcada em VERMELHO pela coordenacao: suspensa ou em estudo, com o motivo no comentario da celula
$suspensas = @($svc | Where-Object { $_.WkS.Count -gt 0 })
foreach ($s in $suspensas) {
  $rotS = ($s.WkS | ForEach-Object { "S$_ (" + $semanas[$_-1].Ini.ToString("dd/MM") + ")" }) -join ", "
  $tx = "Etapa $($s.N). $($s.Nome) está marcada em VERMELHO na grade em $rotS — sinal da coordenação de etapa suspensa ou em estudo, não é barra de execução."
  if ($s.NotaS -ne "") { $tx += " Nota deixada na célula: """ + $s.NotaS + """." }
  if ($s.Sem -eq 0) { $tx += " Enquanto não houver barra, a etapa fica fora dos $totSvcSem pontos que formam os 100% da obra e o avanço físico está superestimado nessa medida." }
  $ressalvas += $tx
}
$semGrade = @($svc | Where-Object { $_.Sem -eq 0 -and $_.WkS.Count -eq 0 } | ForEach-Object { "$($_.N). $($_.Nome)" })
if ($semGrade.Count -gt 0) {
  $ressalvas += ("Etapa(s) sem nenhuma semana pintada na grade do cronograma: " + ($semGrade -join "; ") + ". Como o avanço físico conta células pintadas, essa(s) etapa(s) não entra(m) nos $totSvcSem pontos que formam os 100% da obra — o percentual de avanço está superestimado nessa medida, e a aba 3 mostra período '-'. Convém pintar no cronograma de origem as semanas previstas dessa(s) etapa(s).")
}
# A semana corrente conta como devida inteira desde a segunda-feira. Atualizacao
# feita no meio da semana faz o previsto passar o realizado por artefato de calendario.
$cellsSemAtual = 0
foreach ($s in $svc) { if (($s.Wk -contains $semHoje) -and -not ($s.WkR -contains $semHoje)) { $cellsSemAtual++ } }
if ($cellsSemAtual -gt 0 -and $pctPrevHoje -gt $pctRealHoje) {
  $gapPts = [math]::Round(($pctPrevHoje - $pctRealHoje) * $totSvcSem)
  $iniSA = $semanas[$semHoje-1].Ini
  $tx = ("A semana corrente S$semHoje começou em " + $iniSA.ToString("dd/MM/yyyy") + " e suas células previstas já contam como devidas por inteiro — a planilha mede o físico em semanas cheias, sem fração. Nesta data-base há $cellsSemAtual célula(s) prevista(s) em S$semHoje ainda não marcada(s) como executada(s)")
  if ($gapPts -le $cellsSemAtual) {
    $tx += (", e o desvio de " + ("{0:P1}" -f ($pctPrevHoje - $pctRealHoje)) + " entre previsto e realizado vem inteiramente daí. É artefato de calendário, não atraso: a semana está em curso.")
  } else {
    $tx += (". Do desvio total de " + ("{0:P1}" -f ($pctPrevHoje - $pctRealHoje)) + ", $cellsSemAtual ponto(s) correspondem à semana em curso; o restante é atraso efetivo em semanas já encerradas.")
  }
  $ressalvas += $tx
}
$nFix = @($lin | Where-Object { $_.Fix }).Count
if ($nFix -gt 0) {
  $ressalvas += ("$nFix lançamento(s) tiveram a data corrigida por esta planilha: na origem, a coluna F foi preenchida com o valor da nota em vez da data. A data adotada é a das linhas vizinhas e está sinalizada na aba 5. Convém acertar a planilha financeira.")
}
if ($mdoRows.Count -eq 0 -and -not $temMDO) {
  $ressalvas += "A mão de obra de equipe própria não integra esta base: é controlada em outro setor da empresa. Os custos por serviço, o fator de rateio e o custo projetado cobrem apenas materiais e serviços de terceiros, e o custo final da obra será maior que o apurado aqui."
}
if ($temMDO) {
  if ($temDG) {
    $ressalvas += ("Os contratos entram por VALOR FECHADO (R$ " + ("{0:N2}" -f $mdoTotC) + ") e o incorrido é o PAGO segundo a planilha do Diogo (R$ " + ("{0:N2}" -f $dgPagoTot) + ", " + ("{0:P1}" -f $(if ($mdoTotC -gt 0) { $dgPagoTot / $mdoTotC } else { 0 })) + "), não a fração de semanas executadas. O quadro de fechamentos da planilha de controle continua com 'total pago' zerado: a planilha do Diogo é a fonte dos pagamentos. Detalhe contrato a contrato na aba 7.")
    foreach ($cr in @($ctResumo | Where-Object { $_.Motivo -ne '' })) {
      $ressalvas += ("Contrato " + $cr.Rotulo + ": valor fechado de R$ " + ("{0:N2}" -f $cr.Val) + " — " + $cr.Motivo + ".")
    }
    $preDG = @($dgLin | Where-Object { (SemanaDe $_.Data) -eq 0 })
    if ($preDG.Count -gt 0) {
      $ressalvas += ("Na planilha do Diogo há " + $preDG.Count + " item(ns) com data anterior ao início da obra (" + $iniObra.ToString("dd/MM/yyyy") + "): " + (($preDG | ForEach-Object { $_.Desc + " (" + $_.Data.ToString("dd/MM") + ", R$ " + ("{0:N2}" -f $_.Val) + ")" }) -join "; ") + ". Entram na coluna PRÉ-obra.")
    }
  } elseif ($mdoPagoTot -gt 0) {
    $ressalvas += ("A mão de obra entra por CONTRATO FECHADO: R$ " + ("{0:N2}" -f $mdoTotC) + " lidos da aba QUADRO FECHAMENTOS. Desse total, R$ " + ("{0:N2}" -f $mdoPagoTot) + " já foram pagos e estão lançados na aba LANÇAMENTO como pagamentos de equipe, restando R$ " + ("{0:N2}" -f ($mdoTotC - $mdoPagoTot)) + " de saldo. Esses pagamentos foram RETIRADOS do custo de material para não contar duas vezes, e por isso a conferência com a K4 é material + rateio + mão de obra já paga. Atenção: o quadro de fechamentos registra esse contrato com total pago zerado — convém acertar a origem.")
  } else {
    $ressalvas += ("A mão de obra entra por CONTRATO FECHADO, não por desembolso: R$ " + ("{0:N2}" -f $mdoTotC) + " de empreitada lidos da aba QUADRO FECHAMENTOS, onde o total pago ainda aparece zerado. Por isso a conferência com a célula K4 vale para a coluna de material, e não para o custo total. O que já se pode dizer incorrido, pela fração de semanas executadas de cada serviço, é R$ " + ("{0:N2}" -f $mdoTotI) + ".")
  }
  if ($eqTot -gt 0) {
    $ressalvas += ("R$ " + ("{0:N2}" -f $eqTot) + " de equipamento comprado pronto e de mão de obra de terceiro — eletros, Alexas, aquecedor, instaladores avulsos — continuam como custo direto do serviço, mas foram RETIRADOS da base que divide a mão de obra do empreiteiro, porque não é ele quem instala. Sem esse desconto, um serviço que concentra compra de equipamento puxaria mão de obra que não lhe corresponde. Onde incide: " + ($eqDet -join "; ") + ".")
  }
  $ressalvas += ("A divisão da mão de obra entre serviços é proporcional ao MATERIAL já gasto no escopo de cada contrato, descontado o equipamento, premissa registrada na aba 1. Ela se move a cada atualização: uma compra grande de material desloca mão de obra para aquele serviço, sem que nada tenha mudado em campo. A divisão só se estabiliza quando toda a compra estiver feita.")
  if ($semMat.Count -gt 0) {
    $ressalvas += ("Consequência direta dessa premissa nesta obra: " + (($semMat | Sort-Object -Unique) -join "; ") + " estão no escopo de um contrato mas ainda não têm material comprado, e por isso aparecem com mão de obra zero. Não significa que não terão custo de mão de obra.")
  }
  $fora = @()
  foreach ($s in $svc) {
    $dentro = $false
    foreach ($ct in $ctAtivos) { if ($ct.Escopo -contains $s.N) { $dentro = $true } }
    # o AC tambem e fora de contrato, mas a mao de obra do instalador ja esta no custo dele
    if (-not $dentro -and $s.N -ne $N_AC) { $fora += "$($s.N). $($s.Nome)" }
  }
  if ($fora.Count -gt 0) {
    $ressalvas += ("Serviços fora de todos os contratos de mão de obra conhecidos, que portanto aparecem só com material: " + ($fora -join "; ") + ". Quando esses contratos forem fechados, o custo desses serviços sobe.")
  }
  $ressalvas += ("O custo projetado soma duas naturezas: R$ " + ("{0:N2}" -f $custoProjMat) + " de material, que é extrapolação do desembolso pelo avanço físico, mais R$ " + ("{0:N2}" -f $mdoTotC) + " de " + $(if ($temDG) { "contratos fechados (mão de obra e empreitadas), que é preço já firmado" } else { "mão de obra, que é preço já fechado" }) + ". A segunda parcela é firme; a primeira é ordem de grandeza.")
}

$txtCustoProj = if ($temMDO) {
  ("Duas parcelas somadas. Material: desembolso acumulado ÷ avanço físico realizado, extrapolação linear de R$ " + ("{0:N2}" -f $custoProjMat) + ". " + $(if ($temDG) { "Contratos" } else { "Mão de obra" }) + ": os contratos já fechados, R$ " + ("{0:N2}" -f $mdoTotC) + ", que entram cheios por serem preço firme. Total de R$ " + ("{0:N2}" -f $custoProj) + ": a parcela de contratos é firme, a de material é ordem de grandeza.")
} else {
  "Desembolso acumulado ÷ avanço físico realizado. É uma extrapolação linear, não um orçamento."
}
$dgAcomp = @($dgLin | Where-Object { $_.Desc -match '(?i)acompanhamento' })
$dgAcompTot = 0.0; foreach ($x in $dgAcomp) { $dgAcompTot += $x.Val }
$txtAcomp = if ($temDG -and $dgAcomp.Count -gt 0) {
  ("Saiu da aba LANÇAMENTO em 03/11/2026 (as " + $acompRows.Count + " linhas de origem ficaram como histórico, com valor zero, e aparecem na aba 5 como 'FORA DA BASE') e passou a vir da planilha do Diogo: " + $dgAcomp.Count + " pagamentos, R$ " + ("{0:N2}" -f $dgAcompTot) + ", que entram como custo INDIRETO e vão para o rateio — decisão do Guilherme em 03/11/2026, ao acoplar a planilha do Diogo.")
} elseif ($acompRows.Count -gt 0) {
  ("Fora desta base desde 03/11/2026. A planilha de controle financeiro passou a registrar só os custos diretos aplicados na obra; os pagamentos de acompanhamento técnico são acompanhados pelo Diogo (DG) em planilha à parte. As " + $acompRows.Count + " linhas de origem (" + (($acompRows | ForEach-Object { "L$($_.Row)" }) -join ", ") + ") foram mantidas como histórico, com valor zero, e aparecem na aba 5 como 'FORA DA BASE'.")
} else {
  "Nesta obra o acompanhamento técnico continua lançado na planilha de controle financeiro e entra no rateio de indiretos, como nas emissões anteriores (o Leme segue um critério de lançamento próprio)."
}
$txtRateio = if ($temDG) {
  "Acompanhamento técnico (pela planilha do Diogo), administração, projeto, ART, seguros, ferramentas, EPI, fretes, material de proteção e consumíveis sem vínculo a uma disciplina — venham da aba LANÇAMENTO ou da planilha do Diogo."
} elseif ($acompRows.Count -gt 0) {
  "Administração, projeto, ART, seguros, ferramentas, EPI, fretes, material de proteção e consumíveis sem vínculo a uma disciplina. O acompanhamento técnico NÃO entra: deixou de ser custo desta base (ver abaixo)."
} else {
  "Acompanhamento técnico, administração, projeto, ART, seguros, ferramentas, EPI, fretes, material de proteção e consumíveis sem vínculo a uma disciplina."
}
$txt = @(
  @("1. FONTE DOS DADOS",""),
  @("Origem financeira", ("Aba LANÇAMENTO do arquivo '$fFin'. Coluna C (descrição), coluna F (data) e coluna G (valor da nota). Base considerada: $($lin.Count) lançamentos, com desembolsos até $($ultimoLanc.ToString('dd/MM/yyyy'))." + $(if ($temDG) { " Mais a planilha do Diogo ('$dgArq', tabela '$rotObra'): " + $dgLin.Count + " itens, R$ " + ("{0:N2}" -f $dgTot) + " — ver aba 7." } else { "" }))),
  @("Origem física", "Arquivo '$($cfg.Crono)', com $($svc.Count) serviços distribuídos em $nSem semanas."),
  @("Leitura do cronograma", "O avanço é lido pelas BARRAS da grade semanal: azul escuro = semana executada, azul claro = semana prevista. As colunas Início, Término e Semanas do arquivo de origem foram acertadas para refletir essas barras."),
  @("Conferência", "A soma da coluna G é confrontada com a célula K4 da planilha de origem, e as duas distribuições (semanal e por serviço) fecham com esse mesmo total."),
  @("",""),
  @("2. DISTRIBUIÇÃO SEMANAL",""),
  @("Definição de semana", ("Semana S1 inicia em " + $iniObra.ToString("dd/MM/yyyy") + ", conforme o rótulo da grade; as demais em intervalos de 7 dias corridos. A última, S$nSem, vai de " + $semanas[$nSem-1].Ini.ToString("dd/MM/yyyy") + " a " + $semanas[$nSem-1].Ini.AddDays(4).ToString("dd/MM/yyyy") + ".")),
  @("Enquadramento", "Cada lançamento é alocado à semana que contém a data da coluna F. Desembolsos anteriores à S1 formam a coluna 'PRÉ-obra'."),
  @("",""),
  @("3. APROPRIAÇÃO POR SERVIÇO — CUSTO DIRETO",""),
  @("Critério", "Leitura da descrição (coluna C) e identificação do insumo ou serviço. Ex.: tijolo, cimento, areia e argamassa de assentamento vão para Alvenaria; tubos, conexões, registros, louças e metais vão para Instalações Hidráulicas e Esgoto."),
  @("Notas com mais de uma disciplina", "Quando a descrição reúne insumos de disciplinas distintas, o valor é dividido proporcionalmente entre elas. Cada parcela aparece em linha própria na aba 5, com a observação 'rateio entre disciplinas'."),
  @("Ar Condicionado", "Etapa própria no cronograma (item 5) desde a emissão R07: aparelhos, infraestrutura frigorígena, carga de gás e mão de obra do instalador. Até a R06 tudo isso estava em 'Instalações Elétricas', o que inflava aquela etapa. A desmontagem de aparelhos antigos permanece em 'Demolição'. Fica fora dos contratos de empreitada."),
  @("Gás, louças, metais e acessórios", "Apropriados em 'Instalações Hidráulicas e Esgoto'."),
  @("Iluminação, automação e eletros", "Spots, fitas de LED, trilhos, drivers, interruptores inteligentes e assistentes de voz apropriados em 'Iluminação e Acabamentos Elétricos'."),
  @("Rodapés", "Apropriados em 'Instalação de Revestimentos'."),
  @("Caçambas e remoção de entulho", "Apropriados integralmente em 'Demolição', inclusive as locações ocorridas em semanas posteriores à etapa de demolição, por decisão da coordenação da obra. A remoção de entulho executada por prestador segue o mesmo critério da caçamba. Não entram no rateio de indiretos."),
  @("Sacos de entulho e de ráfia", "Permanecem como custo indireto e entram no rateio: são consumíveis de uso contínuo ao longo da obra, e não o serviço de retirada em si."),
  @("Mão de obra de equipe", $txtMDO),
  @("",""),
  @("4. RATEIO DOS CUSTOS INDIRETOS",""),
  @("O que entra no rateio", $txtRateio),
  @("Base de rateio", "Proporcional ao custo direto dos serviços com pelo menos uma semana já executada na revisão $rv. Serviços ainda não iniciados não recebem rateio, mas mantêm como custo direto o material comprado antecipadamente."),
  @("Fator aplicado", "Indiretos ÷ custo direto dos serviços já iniciados."),
  @("Acompanhamento técnico", $txtAcomp),
  @("",""),
  @("5. AVANÇO FÍSICO E CURVA S",""),
  @("Unidade de medida", "Cada célula pintada na grade do cronograma vale um ponto e equivale a uma semana de um serviço: a $($svc[0].Nome), pintada em $($svc[0].Sem) semana(s), vale $($svc[0].Sem). A soma de todas as células pintadas das $($svc.Count) etapas é $totSvcSem, e esse total representa 100% da obra. Todo percentual físico desta planilha é uma regra de três sobre esses $totSvcSem pontos."),
  @("Físico realizado", ("Contagem das células azul-escuras, marcadas como executadas pela coordenação: $totSvcSemR de $totSvcSem = " + ("{0:P1}" -f $pctRealHoje) + ". É medição de campo registrada no cronograma, não estimativa.")),
  @("Físico previsto", ("Mesma contagem, incluindo as células claras: todas as células pintadas até a semana em questão ÷ $totSvcSem. Quando várias frentes correm na mesma semana, o avanço salta vários pontos de uma vez — é o que dá à curva o formato de S. Na data-base, S$semHoje de S$nSem, o previsto é " + ("{0:P1}" -f $pctPrevHoje) + ".")),
  @("Por que previsto = realizado hoje", "Ao revisar o cronograma, o passado foi repintado com o que de fato ocorreu. Tecnicamente é um re-baseline: o desvio físico fica zerado por construção até a semana corrente e passa a existir apenas daqui para frente, se a execução divergir das barras claras."),
  @("Custo projetado", $txtCustoProj),
  @("","")
)
if ($temMDO) {
  $txt += ,@($(if ($temDG) { "6. CONTRATOS: MÃO DE OBRA E EMPREITADAS" } else { "6. MÃO DE OBRA CONTRATADA" }),"")
  $txt += ,@("Origem", ("Aba QUADRO FECHAMENTOS da planilha de controle financeiro. São contratos de empreitada por escopo, sem preço por serviço: " + (($ctProp | ForEach-Object { $_.Rotulo }) -join " · ") + $(if ($temDG -and @($ctAtivos | Where-Object { $_.Direto }).Count -gt 0) { ". Mais as empreitadas de fornecimento + instalação que só constam da planilha do Diogo: " + ((@($ctAtivos | Where-Object { $_.Direto }) | ForEach-Object { $_.Rotulo }) -join " · ") } else { "" }) + ". Total de R$ " + ("{0:N2}" -f $mdoTotC) + "."))
  $txt += ,@("Escopo de cada contrato", (($ctAtivos | ForEach-Object { $ct = $_; $_.Rotulo + ": itens " + (($ct.Escopo | Sort-Object) -join ", ") }) -join "   |   "))
  $txt += ,@("Premissa de divisão", ("O valor de cada contrato de mão de obra é dividido entre os serviços do seu escopo de forma proporcional ao MATERIAL já gasto em cada um. Um serviço que concentra 30% do material elegível do escopo recebe 30% da mão de obra daquele contrato. Serviço sem material comprado não recebe nada nesta rodada, e passa a receber quando o material entrar." + $(if ($temDG) { " Empreitada de fornecimento (marcenaria, esquadrias) vai inteira ao serviço do escopo." } else { "" })))
  $txt += ,@("Material que não conta", ("Equipamento comprado pronto e mão de obra de terceiro não entram na base de divisão, porque não é o empreiteiro quem os instala: eletrodomésticos, Alexas, aquecedor de água, instaladores avulsos. O ar-condicionado já não precisa dessa marca: desde a R07 é etapa própria, fora de todos os contratos. Eles continuam como custo direto do serviço e recebem rateio de indiretos normalmente — apenas não puxam mão de obra. Nesta obra são R$ " + ("{0:N2}" -f $eqTot) + ", identificados na aba 5 pela observação 'equipamento'."))
  if ($temDG) {
    $txt += ,@("Contrato fechado", "A fatia cheia do contrato apropriada ao serviço. É compromisso firme, independe do avanço. Valor do quadro de fechamentos; para as empreitadas que o quadro ainda não registra, o valor pago pela planilha do Diogo.")
    $txt += ,@("Contrato pago = incorrido", "Os pagamentos registrados na planilha do Diogo até a data. A fatia de cada serviço é multiplicada pela fração paga do contrato (pago ÷ fechado), e é esse valor que aparece empilhado no gráfico da aba 3 e no custo da obra até a data. Decisão do Guilherme em 03/11/2026: o que foi pago é o incorrido; a fração de semanas executadas deixou de ser usada.")
    $txt += ,@("Distribuição no tempo", "Nas abas 2 e 4 os contratos entram pela data de cada pagamento registrado na planilha do Diogo — é desembolso real, não apropriação.")
  } else {
    $txt += ,@("MDO contratada", "A fatia cheia do contrato apropriada ao serviço. É compromisso firme, independe do avanço.")
    $txt += ,@("MDO incorrida", "A fatia contratada multiplicada pela fração de semanas já executadas do serviço. É a parcela que corresponde ao avanço físico de hoje, e é ela que aparece empilhada no gráfico da aba 3.")
    $txt += ,@("Distribuição no tempo", "Nas abas 2 e 4, a fatia de cada serviço é espalhada em partes iguais pelas semanas em que ele aparece na grade. É apropriação no tempo, não pagamento.")
  }
  if ($temDG) {
    $txt += ,@("Conferência", ("A célula K4 continua sendo só a aba LANÇAMENTO. O material total da obra é K4 + R$ " + ("{0:N2}" -f $dgMatTot) + " de material, terceiros e indiretos da planilha do Diogo. Os contratos (R$ " + ("{0:N2}" -f $mdoTotC) + " fechados, R$ " + ("{0:N2}" -f $dgPagoTot) + " pagos) ficam fora dessa conta, em bloco próprio na aba 5."))
  } elseif ($mdoPagoTot -gt 0) {
    $txt += ,@("Mão de obra já paga", ("Esta obra é a única com pagamentos de equipe lançados na aba LANÇAMENTO: R$ " + ("{0:N2}" -f $mdoPagoTot) + " em " + $mdoRows.Count + " lançamentos. Eles são adiantamento do contrato do Bruno, não compra de material, e por isso saem da coluna de material e não recebem rateio de indiretos. Aparecem na aba 5 com o serviço alocado 'MÃO DE OBRA PAGA (por conta do contrato)'. Saldo a pagar: R$ " + ("{0:N2}" -f ($mdoTotC - $mdoPagoTot)) + "."))
    $txt += ,@("Conferência", ("A célula K4 soma tudo que saiu do caixa, material e mão de obra. Por isso o confronto aqui é material + rateio + mão de obra já paga = K4. A MDO contratada que ainda não foi paga fica fora dessa conta, e na aba 5 ocupa um bloco separado com subtotal próprio de R$ " + ("{0:N2}" -f $mdoTotC) + "."))
  } else {
    $txt += ,@("Conferência", ("A mão de obra NÃO entra no confronto com a célula K4, que continua valendo para o material. Na aba 5 ela ocupa um bloco separado, com subtotal próprio de R$ " + ("{0:N2}" -f $mdoTotC) + "."))
  }
  if ($mdoNaoAprop -gt 0) {
    $txt += ,@("Não apropriado", ("R$ " + ("{0:N2}" -f $mdoNaoAprop) + " de contrato ficaram sem serviço de destino porque nenhum item do escopo tem material comprado: " + (($mdoOrf | ForEach-Object { $_.Rotulo }) -join "; ") + ". O valor está em linha própria na aba 3, fora do rateio, para que o total dos contratos continue fechando."))
  }
  $txt += ,@("","")
  $txt += ,@("7. RESSALVAS","")
} else {
  $txt += ,@("6. RESSALVAS","")
}
$i = 1
foreach ($rsv in $ressalvas) { $txt += ,@("Ressalva $i", $rsv); $i++ }
# trava: em PowerShell a virgula liga mais forte que o '+', entao
# @("rotulo", "a" + $x + "b") produz 4 elementos em vez de 2 e o texto sai truncado.
# Concatenacao dentro do array precisa vir entre parenteses.
$malFormados = @($txt | Where-Object { $_.Count -ne 2 })
if ($malFormados.Count -gt 0) {
  $q = ($malFormados | ForEach-Object { "   [$($_[0])] tem $($_.Count) elementos" })
  throw ("Entradas mal formadas na aba Critérios (concatenacao sem parenteses):`n" + ($q -join "`n"))
}

$rr = 5
foreach ($t in $txt) {
  if ($t[0] -eq "" -and $t[1] -eq "") { $rr++; continue }
  if ($t[1] -eq "") {
    $ws6.Range("B$($rr):F$($rr)").Merge(); SetV $ws6.Range("B$rr") ($t[0])
    $ws6.Range("B$($rr):F$($rr)").Font.Bold = $true
    $ws6.Range("B$($rr):F$($rr)").Interior.Color = $C_SVCHDR
    $ws6.Range("B$rr").IndentLevel = 1
    $ws6.Range("B$($rr):F$($rr)").Borders.LineStyle = 1
    $ws6.Range("B$($rr):F$($rr)").Borders.Color = $C_CINZA
  } else {
    $ws6.Range("C$($rr):F$($rr)").Merge()
    SetV $ws6.Range("B$rr") ($t[0]); SetV $ws6.Range("C$rr") ($t[1])
    $ws6.Range("B$rr").Font.Bold = $true
    $ws6.Range("B$($rr):F$($rr)").VerticalAlignment = -4160
    $ws6.Range("C$rr").WrapText = $true
    $ws6.Range("B$rr").IndentLevel = 1; $ws6.Range("C$rr").IndentLevel = 1
    $ws6.Range("B$($rr):F$($rr)").Borders.LineStyle = 1
    $ws6.Range("B$($rr):F$($rr)").Borders.Color = $C_CINZA2
    $nl = [math]::Ceiling(([string]$t[1]).Length / 86); if ($nl -lt 1) { $nl = 1 }
    $ws6.Rows.Item($rr).RowHeight = ($nl * 13) + 6
  }
  $rr++
}
$ws6.Columns.Item(1).ColumnWidth = 2; $ws6.Columns.Item(2).ColumnWidth = 30
3..6 | ForEach-Object { $ws6.Columns.Item($_).ColumnWidth = 22 }

# --------------------------------------------- 7. PLANILHA DO DIOGO (resumo)
$abas = @($ws1,$ws2,$ws3,$ws4,$ws5,$ws6)
if ($temDG) {
  $ws7 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $wb.Worksheets.Item($wb.Worksheets.Count))
  $ws7.Name = "7. Planilha do Diogo"; $ws7.Tab.Color = $C_DGHDR
  $ws7.Cells.Font.Name = "Calibri"; $ws7.Cells.Font.Size = 10
  Titulo $ws7 "B2:H3" "COMO A PLANILHA DO DIOGO FOI ACOPLADA A ESTE CONTROLE  |  $TIT" 13
  $ws7.Range("B2:H3").Interior.Color = $C_DGHDR
  $ws7.Range("B4:H4").Merge()
  $dgMin = ($dgLin | ForEach-Object { $_.Data } | Sort-Object)[0]; $dgMax = ($dgLin | ForEach-Object { $_.Data } | Sort-Object -Descending)[0]
  SetV $ws7.Range("B4") ("Arquivo '$dgArq' (pasta Histórico de gastos\Custos a considerar), tabela '$rotObra': " + $dgLin.Count + " itens, R$ " + ("{0:N2}" -f $dgTot) + ", de " + $dgMin.ToString("dd/MM/yyyy") + " a " + $dgMax.ToString("dd/MM/yyyy") + ". Tudo o que vem dela está em LILÁS nas abas 2, 3 e 5.")
  $ws7.Range("B4").Font.Size = 9; $ws7.Range("B4").Font.Italic = $true; $ws7.Range("B4").IndentLevel = 1; $ws7.Range("B4").WrapText = $true
  $ws7.Rows.Item(4).RowHeight = 28

  function Sec7($r, $t) { $ws7.Range("B$($r):H$($r)").Merge(); SetV $ws7.Range("B$r") ($t); $ws7.Range("B$($r):H$($r)").Font.Bold = $true; $ws7.Range("B$($r):H$($r)").Interior.Color = $C_SVCHDR; $ws7.Range("B$r").IndentLevel = 1; $ws7.Range("B$($r):H$($r)").Borders.LineStyle = 1; $ws7.Range("B$($r):H$($r)").Borders.Color = $C_CINZA }
  function Par7($r, $t) { $ws7.Range("B$($r):H$($r)").Merge(); SetV $ws7.Range("B$r") ($t); $ws7.Range("B$r").WrapText = $true; $ws7.Range("B$r").IndentLevel = 1; $ws7.Range("B$r").VerticalAlignment = -4160; $nl7 = [int][math]::Ceiling(([string]$t).Length / 125); if ($nl7 -lt 1) { $nl7 = 1 }; $ws7.Rows.Item($r).RowHeight = [double](14 * $nl7 + 4) }
  function Cab7($r, $cols) { for ($i=0; $i -lt $cols.Count; $i++) { SetV $ws7.Cells.Item($r, 2+$i) ($cols[$i]) }; Hdr $ws7 "B$($r):$(ColLetra (1+$cols.Count))$($r)"; $ws7.Rows.Item($r).RowHeight = 28 }

  $r = 6
  Sec7 $r "1. O QUE É E POR QUE ENTROU"; $r++
  Par7 $r "A planilha de controle financeiro (aba LANÇAMENTO, célula K4) registra as compras de material e os serviços pagos pelo Guilherme. Os pagamentos de mão de obra, as empreitadas de fornecimento (marcenaria, esquadrias), o projeto, as ARTs, os seguros, algumas ferramentas e o acompanhamento técnico são pagos e controlados pelo Diogo, em planilha própria — e por isso não estavam neste Físico x Financeiro. Em 03/11/2026 o Guilherme pediu que essa planilha fosse acoplada: cada item dela foi lido, classificado por disciplina e somado ao controle, sem alterar nenhuma das duas planilhas de origem."; $r += 2

  Sec7 $r "2. PARA ONDE FOI CADA ITEM"; $r++
  Cab7 $r @("CATEGORIA","ITENS","VALOR (R$)","ONDE ENTROU NO CONTROLE","EFEITO"); $r++
  $p7 = $r
  # agrupa pelas alocacoes: contrato pago, acompanhamento, indiretos, custo direto por servico
  $grp = [ordered]@{}
  foreach ($x in $dgLin) {
    foreach ($d in $dgAloc[$x.Item]) {
      if ($d.C -like 'PG:*') { $ch = $d.C.Substring(3); $ct = @($CONTRATOS | Where-Object { $_.Chave -eq $ch })[0]; $kG = "Pagamento do contrato — " + $ct.Rotulo; $onde = "Bloco de contratos (abas 3 e 5): é o PAGO do contrato, e o pago é o incorrido"; $ef = "Não soma ao material; abate o saldo do contrato" }
      elseif ($x.Desc -match '(?i)acompanhamento') { $kG = "Acompanhamento técnico"; $onde = "Custo indireto — rateio entre os serviços iniciados"; $ef = "Soma ao material total e ao fator de rateio" }
      elseif ($d.C -eq 'IND') { $kG = "Indiretos: projeto, ART, seguro, ferramentas, diversos"; $onde = "Custo indireto — rateio entre os serviços iniciados"; $ef = "Soma ao material total e ao fator de rateio" }
      else { $kG = "Custo direto — " + $nomeSvc[$d.C]; $onde = "Material direto do serviço (aba 3)"; $ef = "Soma ao material total do serviço" }
      if (-not $grp.Contains($kG)) { $grp[$kG] = @{ N = 0; V = 0.0; Onde = $onde; Ef = $ef } }
      $grp[$kG].N++; $grp[$kG].V += $d.V
    }
  }
  foreach ($kG in $grp.Keys) {
    SetV $ws7.Cells.Item($r,2) ($kG); SetV $ws7.Cells.Item($r,3) ($grp[$kG].N); SetV $ws7.Cells.Item($r,4) ([math]::Round($grp[$kG].V,2))
    SetV $ws7.Cells.Item($r,5) ($grp[$kG].Onde); SetV $ws7.Cells.Item($r,6) ($grp[$kG].Ef)
    if ($kG -like 'Pagamento do contrato*') { $ws7.Range("B$($r):F$($r)").Interior.Color = $C_DG }
    $r++
  }
  SetV $ws7.Cells.Item($r,2) ("TOTAL DA PLANILHA DO DIOGO"); SetV $ws7.Cells.Item($r,3) ($dgLin.Count); SetV $ws7.Cells.Item($r,4) ($dgTot)
  $ws7.Range("B$($r):F$($r)").Font.Bold = $true; $ws7.Range("B$($r):F$($r)").Interior.Color = $C_TOT
  $ws7.Range("B$($p7):F$($r)").Borders.LineStyle = 1; $ws7.Range("B$($p7):F$($r)").Borders.Color = $C_CINZA
  $ws7.Range("D$($p7):D$($r)").NumberFormatLocal = '"R$" #.##0,00'; $ws7.Range("C$($p7):C$($r)").HorizontalAlignment = -4108
  $ws7.Range("B$($p7):F$($r)").WrapText = $true; $ws7.Range("B$($p7):F$($r)").VerticalAlignment = -4108
  $r += 2

  Sec7 $r "3. CONTRATOS: VALOR FECHADO x PAGO (o pago é o incorrido)"; $r++
  Cab7 $r @("CONTRATO","VALOR FECHADO (R$)","DE ONDE VEM O VALOR","PAGO — planilha do Diogo (R$)","% PAGO","SALDO A PAGAR (R$)","INCORRIDO LANÇADO (R$)"); $r++
  $p7 = $r
  foreach ($cr in $ctResumo) {
    $inc = 0.0; foreach ($d in @($mdoDet | Where-Object { $_.Chave -eq $cr.Chave })) { $inc += $d.Inc }
    foreach ($o in @($mdoOrf | Where-Object { $_.Chave -eq $cr.Chave })) { $inc += [math]::Round($o.Val * $cr.Pct, 2) }
    SetV $ws7.Cells.Item($r,2) ($cr.Rotulo); SetV $ws7.Cells.Item($r,3) ($cr.Val); SetV $ws7.Cells.Item($r,4) ($cr.Fonte)
    SetV $ws7.Cells.Item($r,5) ($cr.Pago); SetV $ws7.Cells.Item($r,6) ($cr.Pct); SetV $ws7.Cells.Item($r,7) ($cr.Saldo); SetV $ws7.Cells.Item($r,8) ([math]::Round($inc,2))
    if ($cr.Desvio -gt 0) { $ws7.Range("B$($r):H$($r)").Interior.Color = BGR 255 199 206 }
    elseif ($cr.Motivo -ne '') { $ws7.Range("B$($r):H$($r)").Interior.Color = BGR 255 242 204 }
    $r++
  }
  SetV $ws7.Cells.Item($r,2) ("TOTAL"); SetV $ws7.Cells.Item($r,3) ($mdoTotC); SetV $ws7.Cells.Item($r,5) ($dgPagoTot)
  SetV $ws7.Cells.Item($r,6) ($(if ($mdoTotC -gt 0) { $dgPagoTot / $mdoTotC } else { 0 })); SetV $ws7.Cells.Item($r,7) ($mdoTotC - $dgPagoTot); SetV $ws7.Cells.Item($r,8) ($mdoTotI + $mdoNaoApropPago)
  $ws7.Range("B$($r):H$($r)").Font.Bold = $true; $ws7.Range("B$($r):H$($r)").Interior.Color = $C_TOT
  $ws7.Range("B$($p7):H$($r)").Borders.LineStyle = 1; $ws7.Range("B$($p7):H$($r)").Borders.Color = $C_CINZA
  foreach ($L in 'C','E','G','H') { $ws7.Range("$L$($p7):$L$($r)").NumberFormatLocal = '"R$" #.##0,00' }
  $ws7.Range("F$($p7):F$($r)").NumberFormatLocal = '0,0%'
  $ws7.Range("B$($p7):H$($r)").WrapText = $true; $ws7.Range("B$($p7):H$($r)").VerticalAlignment = -4108
  $r++
  Par7 $r "Como ler: o VALOR FECHADO é o compromisso total (quadro de fechamentos da planilha de controle, ou valor fixado aqui quando o quadro está desatualizado ou vazio). O PAGO é o que o Diogo já desembolsou. O percentual pago é aplicado à fatia de cada serviço (aba 3, coluna de contratos pagos) — isso é o incorrido. Linhas em amarelo têm observação na seção 5; em vermelho, o pago passou do combinado no quadro (desvio a apurar)."; $r += 2

  Sec7 $r "4. CONFERÊNCIA — COMO OS NÚMEROS FECHAM"; $r++
  $p7 = $r
  foreach ($c in @(
      @("Material pago pelo Guilherme — aba LANÇAMENTO (célula K4)", $k4),
      @("(+) Material, terceiros e indiretos pagos pelo Diogo (planilha do Diogo)", $dgMatTot),
      @("⇒ Material total distribuído entre os serviços (aba 3: material + rateio)", $matTot),
      @("(+) Contratos pagos pelo Diogo = incorrido dos contratos", $dgPagoTot),
      @("⇒ Custo da obra até a data (aba 1)", $custoAteData),
      @("Contratos fechados ainda a pagar (saldo)", ($mdoTotC - $dgPagoTot)),
      @("Custo projetado da obra (material extrapolado pelo físico + contratos fechados cheios)", $custoProj))) {
    $ws7.Range("B$($r):F$($r)").Merge(); $ws7.Range("G$($r):H$($r)").Merge()
    SetV $ws7.Range("B$r") ($c[0]); $ws7.Range("B$r").IndentLevel = 1
    SetV $ws7.Range("G$r") ($c[1]); $ws7.Range("G$r").NumberFormatLocal = '"R$" #.##0,00'; $ws7.Range("G$r").HorizontalAlignment = -4152
    if ($c[0] -like '⇒*') { $ws7.Range("B$($r):H$($r)").Font.Bold = $true; $ws7.Range("B$($r):H$($r)").Interior.Color = BGR 226 240 217 }
    $ws7.Range("B$($r):H$($r)").Borders.LineStyle = 1; $ws7.Range("B$($r):H$($r)").Borders.Color = $C_CINZA
    $r++
  }
  $r++

  Sec7 $r "5. ATENÇÕES"; $r++
  $at = @()
  $at += "A planilha do Diogo foi lida como está; nenhuma das duas planilhas de origem foi alterada. Os itens aparecem um a um na aba 5, bloco lilás, com o número do item do Diogo na coluna 'Linha orig.' ('DG n')."
  foreach ($cr in @($ctResumo | Where-Object { $_.Motivo -ne '' })) { $at += ("Contrato " + $cr.Rotulo + " (R$ " + ("{0:N2}" -f $cr.Val) + "): " + $cr.Motivo + ".") }
  if ($dgAcomp.Count -gt 0) { $at += ("Acompanhamento técnico: " + $dgAcomp.Count + " pagamentos (R$ " + ("{0:N2}" -f $dgAcompTot) + ") entram como custo indireto pela planilha do Diogo; na aba LANÇAMENTO as linhas correspondentes ficaram zeradas, como histórico.") }
  $preDG = @($dgLin | Where-Object { (SemanaDe $_.Data) -eq 0 })
  if ($preDG.Count -gt 0) { $at += ("Itens com data anterior ao início da obra, na coluna PRÉ-obra: " + (($preDG | ForEach-Object { $_.Desc + " (" + $_.Data.ToString("dd/MM/yyyy") + ", R$ " + ("{0:N2}" -f $_.Val) + ")" }) -join "; ") + ".") }
  $at += "Quando o Diogo atualizar a planilha, basta regerar: itens novos sem classificação fazem o gerador parar e pedir a disciplina (arquivo classificacao_DG_<obra>.tsv em _apoio)."
  foreach ($t in $at) { Par7 $r ("• " + $t); $ws7.Range("B$($r):H$($r)").Borders.LineStyle = 1; $ws7.Range("B$($r):H$($r)").Borders.Color = $C_CINZA2; $r++ }

  $ws7.Columns.Item(1).ColumnWidth = 2; $ws7.Columns.Item(2).ColumnWidth = 40
  $ws7.Columns.Item(3).ColumnWidth = 15; $ws7.Columns.Item(4).ColumnWidth = 30
  $ws7.Columns.Item(5).ColumnWidth = 30; $ws7.Columns.Item(6).ColumnWidth = 26
  $ws7.Columns.Item(7).ColumnWidth = 18; $ws7.Columns.Item(8).ColumnWidth = 18
  $abas += $ws7
}

foreach ($w in $abas) { $w.Activate(); $xl.ActiveWindow.DisplayGridlines = $false }
$ws1.Activate(); $ws1.Range("A1").Select() | Out-Null

if (Test-Path $saida) { Remove-Item $saida -Force }
$wb.SaveAs($saida, 51)
$wb.Close($false)
$xl.ScreenUpdating = $true
$xl.Quit()

"=== $TIT$rev ==="
"semanas no cronograma : $nSem   semana corrente: S$semHoje"
"semanas-servico total : $totSvcSem  (realizadas: " + (($svc | ForEach-Object { $_.SemR } | Measure-Object -Sum).Sum) + ")"
"fisico realizado      : " + ("{0:P1}" -f $pctRealHoje)
"fisico previsto ($rv) : " + ("{0:P1}" -f $pctPrevHoje)
"K4                    : " + ("{0:N2}" -f $k4)
"soma semanal          : " + ("{0:N2}" -f $somaSem)
"soma por servico      : " + ("{0:N2}" -f $somaTot)
"custo direto          : " + ("{0:N2}" -f ($somaTot-$indPool))
"indiretos             : " + ("{0:N2}" -f $indPool)
"fator de rateio       : " + ("{0:P1}" -f $fator)
if ($mdoPagoTot -gt 0) {
  "material (K4 - mdo)   : " + ("{0:N2}" -f $matTot)
  "mdo ja paga (lanc.)   : " + ("{0:N2}" -f $mdoPagoTot)
  "confere mat+rat+pago  : " + ("{0:N2}" -f ($somaTot + $mdoPagoTot)) + "   (K4 = " + ("{0:N2}" -f $k4) + ")"
}
if ($temMDO) {
  "mdo contratada        : " + ("{0:N2}" -f $mdoTotC)
  "mdo apropriada        : " + ("{0:N2}" -f ($mdoTotC - $mdoNaoAprop))
  "mdo NAO apropriada    : " + ("{0:N2}" -f $mdoNaoAprop)
  "mdo incorrida         : " + ("{0:N2}" -f $mdoTotI)
  "  por servico:"
  foreach ($s in $svc) {
    if ($mdoC[$s.N] -gt 0) {
      "    {0,2}. {1,-34} contratada {2,12}   incorrida {3,12}" -f $s.N, $s.Nome, ("{0:N2}" -f $mdoC[$s.N]), ("{0:N2}" -f $mdoI[$s.N])
    }
  }
}
if ($temDG) {
  "planilha Diogo total  : " + ("{0:N2}" -f $dgTot) + "   (material/terceiros/ind: " + ("{0:N2}" -f $dgMatTot) + "  contratos pagos: " + ("{0:N2}" -f $dgPagoTot) + ")"
  "material total        : " + ("{0:N2}" -f $matTot) + "   (K4 + Diogo)"
  "custo ate a data      : " + ("{0:N2}" -f $custoAteData)
  foreach ($cr in $ctResumo) { "  contrato {0,-42} fechado {1,12}  pago {2,12}  {3,7}  saldo {4,12}" -f $cr.Rotulo, ("{0:N2}" -f $cr.Val), ("{0:N2}" -f $cr.Pago), ("{0:P1}" -f $cr.Pct), ("{0:N2}" -f $cr.Saldo) }
}
"custo projetado       : " + ("{0:N2}" -f $custoProj)
