# rodar-rodada.ps1 — roda uma rodada inteira da Busca por Imóveis sem precisar de decisão do modelo:
#   coleta (3 fontes em paralelo) → consolidação → certificado de coleta → disponibilidade dos antigos →
#   base → planilha → certificado de planilha → rodada-resumo.json
# Os chequers (agentes) rodam depois, lendo os certificados. Feito para que a skill possa ser executada
# por um modelo mais barato: o modelo só dispara este script, chama os chequers e presta contas.
#
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File rodar-rodada.ps1 [-Rodada 2026-10-11] [-SemColeta] [-SemPlanilha]
#   -SemColeta    reaproveita os bruto-*.csv já existentes na pasta da rodada (refaz só do consolidar em diante)
#   -SemPlanilha  para antes de gerar o xlsx (útil se a planilha estiver aberta no Excel)
# Códigos de saída: 0 = tudo feito | 2 = feito com fonte indisponível/parcial (ver rodada.log) | 3 = planilha não gerada (arquivo travado) | 1 = erro que interrompeu
param(
    [string]$Rodada = '',
    [switch]$SemColeta,
    [switch]$SemPlanilha,
    [string]$Raiz = ''
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
if (-not $Raiz) { $Raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
if (-not $Rodada) { $Rodada = Get-Date -Format 'yyyy-MM-dd' }
$scripts = Join-Path $Raiz 'Skills\scripts'
$dados = Join-Path $Raiz "_dados\$Rodada"
$basePath = Join-Path $Raiz '_dados\base.csv'
$xlsx = Join-Path $Raiz 'Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx'
New-Item -ItemType Directory -Force -Path $dados | Out-Null
$logPath = Join-Path $dados 'rodada.log'
$relogio = [System.Diagnostics.Stopwatch]::StartNew()
$enc = New-Object System.Text.UTF8Encoding($true)
$resumoRodada = [ordered]@{ rodada = $Rodada; inicio = (Get-Date).ToString('yyyy-MM-dd HH:mm'); etapas = [ordered]@{}; fontes = [ordered]@{}; avisos = @(); exit = 0 }
function Log([string]$msg) { $t = (Get-Date).ToString('HH:mm:ss'); $linha = "$t  $msg"; Write-Host $linha; Add-Content -Path $logPath -Value $linha -Encoding UTF8 }
function Etapa([string]$nome, [string]$estado, [string]$detalhe = '') { $resumoRodada.etapas[$nome] = @{ estado = $estado; detalhe = $detalhe; min = [math]::Round($relogio.Elapsed.TotalMinutes, 1) }; Log "[$nome] $estado $detalhe" }
function Rodar([string]$script, [string[]]$argumentos, [string]$console) {   # nunca chamar o parametro de args: e variavel automatica e chega vazia
    # roda um script filho e devolve o exit code; saída vai para o console-*.txt da rodada
    $lista = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f (Join-Path $scripts $script))) + $argumentos
    $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $lista -PassThru -NoNewWindow -Wait -RedirectStandardOutput $console
    return $proc.ExitCode
}
function HashCurto([string]$p) { if (Test-Path $p) { return (Get-FileHash $p -Algorithm SHA256).Hash.Substring(0, 12) } ; return 'ausente' }
function Linhas([string]$p) { if (Test-Path $p) { return (@(Import-Csv -Path $p -Delimiter ';' -Encoding UTF8)).Count } ; return 0 }

"=== rodar-rodada.ps1 — rodada $Rodada — $(Get-Date -Format 'dd/MM/yyyy HH:mm') ===" | Set-Content -Path $logPath -Encoding UTF8
Log "raiz: $Raiz"

# ---------------------------------------------------------------- 0. pré-voo
$faltando = @()
foreach ($f in @('Sites e critérios para Busca\criterios.json', 'Listagem das ruas\ruas.csv', 'Áreas de interesse\poligonos\ipanema.geojson', 'Áreas de interesse\poligonos\leblon.geojson')) { if (-not (Test-Path (Join-Path $Raiz $f))) { $faltando += $f } }
foreach ($s in @('coletar-vivareal.ps1', 'coletar-quintoandar.ps1', 'coletar-chavesnamao.ps1', 'consolidar.ps1', 'verificacoes.ps1', 'verificar-vivareal.ps1', 'verificar-quintoandar.ps1', 'verificar-chavesnamao.ps1', 'atualizar-base.ps1', 'gerar-planilha.ps1', 'area.ps1')) { if (-not (Test-Path (Join-Path $scripts $s))) { $faltando += "Skills\scripts\$s" } }
if ($faltando.Count -gt 0) { Etapa '0-pre-voo' 'FALHOU' ("faltam: " + ($faltando -join ', ')); $resumoRodada.exit = 1; ($resumoRodada | ConvertTo-Json -Depth 5) | Set-Content (Join-Path $dados 'rodada-resumo.json') -Encoding UTF8; exit 1 }
Etapa '0-pre-voo' 'OK' "pasta $dados"

# ---------------------------------------------------------------- 1. coleta (3 fontes em paralelo)
$fontes = @(
    @{ nome = 'VIVAREAL';    script = 'coletar-vivareal.ps1';    bruto = 'bruto-vivareal.csv';    log = 'coletar-vivareal.log' },
    @{ nome = 'QUINTOANDAR'; script = 'coletar-quintoandar.ps1'; bruto = 'bruto-quintoandar.csv'; log = 'coletar-quintoandar.log' },
    @{ nome = 'CHAVESNAMAO'; script = 'coletar-chavesnamao.ps1'; bruto = 'bruto-chavesnamao.csv'; log = 'coletar-chavesnamao.log' }
)
$fontesOk = @{}
if ($SemColeta) {
    foreach ($f in $fontes) { $existe = Test-Path (Join-Path $dados $f.bruto); $fontesOk[$f.nome] = $existe; $resumoRodada.fontes[$f.nome] = @{ exit = $(if ($existe) { 'reaproveitado' } else { 'ausente' }); linhas = (Linhas (Join-Path $dados $f.bruto)) } }
    Etapa '1-coleta' 'PULADA' '-SemColeta: brutos existentes reaproveitados'
} else {
    $procs = @()
    foreach ($f in $fontes) {
        $console = Join-Path $dados ("console-" + $f.nome.ToLowerInvariant() + ".txt")
        $lista = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f (Join-Path $scripts $f.script)), '-Saida', ('"{0}"' -f $dados))
        $pr = Start-Process -FilePath 'powershell.exe' -ArgumentList $lista -PassThru -NoNewWindow -RedirectStandardOutput $console
        $null = $pr.Handle   # sem ler o Handle antes de o processo acabar, ExitCode vem vazio (armadilha do Start-Process -PassThru)
        $procs += @{ fonte = $f; proc = $pr }
        Log "coleta $($f.nome) iniciada (pid $($procs[-1].proc.Id))"
    }
    foreach ($p in $procs) {
        $p.proc.WaitForExit()
        $code = $p.proc.ExitCode; $f = $p.fonte
        $n = Linhas (Join-Path $dados $f.bruto)
        if ($null -eq $code) {   # fallback: deduz do fim do log do coletor
            $lg = Join-Path $dados $f.log; $fim = if (Test-Path $lg) { (Get-Content $lg -Encoding UTF8 | Select-Object -Last 3) -join " " } else { "" }
            $code = if ($fim -match "exit 0|COMPLETO") { 0 } elseif ($n -gt 0) { 2 } else { 1 }
            Log "coleta $($f.nome): ExitCode vazio; deduzido $code pelo log"
        }
        $fontesOk[$f.nome] = ($code -eq 0 -or ($code -eq 2 -and $n -gt 0))
        $resumoRodada.fontes[$f.nome] = @{ exit = $code; linhas = $n }
        Log "coleta $($f.nome): exit $code, $n linhas"
        if ($code -ne 0) { $resumoRodada.avisos += "coleta $($f.nome) terminou com exit $code ($n linhas)"; if (-not $fontesOk[$f.nome]) { $resumoRodada.avisos += "FONTE INDISPONÍVEL: $($f.nome)" } }
    }
    $todasOk = ($fontesOk.Values | Where-Object { -not $_ }).Count -eq 0
    Etapa '1-coleta' $(if ($todasOk) { 'OK' } else { 'PARCIAL' }) (($fontes | ForEach-Object { "$($_.nome)=$($resumoRodada.fontes[$_.nome].exit)/$($resumoRodada.fontes[$_.nome].linhas)" }) -join ' ')
    if (-not $todasOk) { $resumoRodada.exit = 2 }
}
if (($fontesOk.Values | Where-Object { $_ }).Count -eq 0) { Etapa '1-coleta' 'FALHOU' 'nenhuma fonte coletou'; $resumoRodada.exit = 1; ($resumoRodada | ConvertTo-Json -Depth 5) | Set-Content (Join-Path $dados 'rodada-resumo.json') -Encoding UTF8; exit 1 }

# ---------------------------------------------------------------- 2. consolidar
$code = Rodar 'consolidar.ps1' @('-Pasta', ('"{0}"' -f $dados)) (Join-Path $dados 'console-consolidar.txt')
if ($code -ne 0) { Etapa '2-consolidar' 'FALHOU' "exit $code"; $resumoRodada.exit = 1; ($resumoRodada | ConvertTo-Json -Depth 5) | Set-Content (Join-Path $dados 'rodada-resumo.json') -Encoding UTF8; exit 1 }
$cons = Get-Content (Join-Path $dados 'consolidar-resumo.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Etapa '2-consolidar' 'OK' "aceitos $($cons.total_aceitos) | SIM $($cons.area.SIM) LIMITE $($cons.area.LIMITE) A CONFIRMAR $($cons.area.'A CONFIRMAR') NAO $($cons.area.NAO) | planilha $($cons.para_planilha)"

# ---------------------------------------------------------------- 3. certificado de coleta
$linhasCert = @("CERTIFICADO DE COLETA — rodada $Rodada", "Emitido por: rodar-rodada.ps1 em $(Get-Date -Format 'dd/MM/yyyy HH:mm')", '', 'Fontes (exit do coletor | linhas no bruto | resumo do log):')
foreach ($f in $fontes) {
    $lg = Join-Path $dados $f.log
    $ultimas = if (Test-Path $lg) { (Get-Content $lg -Encoding UTF8 | Select-Object -Last 4) -join ' / ' } else { 'sem log' }
    $linhasCert += "- $($f.nome): exit $($resumoRodada.fontes[$f.nome].exit) | $($resumoRodada.fontes[$f.nome].linhas) linhas | $ultimas"
}
$indisp = @($fontesOk.Keys | Where-Object { -not $fontesOk[$_] })
$linhasCert += "Fontes indisponíveis: $(if ($indisp.Count) { $indisp -join ', ' } else { 'nenhuma' })"
$linhasCert += ''
$linhasCert += "Consolidação: aceitos $($cons.total_aceitos) (" + (($cons.fontes.PSObject.Properties | ForEach-Object { "$($_.Name) brutos $($_.Value.brutos) / fora dos critérios $($_.Value.fora_criterios) / aceitos $($_.Value.aceitos)" }) -join '; ') + ")"
$linhasCert += "Área: SIM $($cons.area.SIM) | LIMITE $($cons.area.LIMITE) | A CONFIRMAR $($cons.area.'A CONFIRMAR') | NAO $($cons.area.NAO) | vão para a planilha: $($cons.para_planilha) | grupos de duplicata: $($cons.grupos_duplicata)"
$linhasCert += "Arquivos: coleta.csv ($(Linhas (Join-Path $dados 'coleta.csv')) linhas, SHA256 $(HashCurto (Join-Path $dados 'coleta.csv'))), bruto-*.csv, coletar-*.log, consolidar.log, consolidar-resumo.json, json\<fonte>\"
$linhasCert += "Premissas em vigor: ver CLAUDE.md (seção 'Premissas e decisões') e Skills\CONTRATO-DADOS.md (regras de área v2; IPTU pelo valor; VivaReal sem dedup da API; duplicatas D/P)."
[System.IO.File]::WriteAllLines((Join-Path $dados 'CERTIFICADO-COLETA.md'), $linhasCert, $enc)
Etapa '3-certificado-coleta' 'OK' 'CERTIFICADO-COLETA.md'

# ---------------------------------------------------------------- 4. disponibilidade dos antigos
$verifFeita = $false
if (Test-Path $basePath) {
    $code = Rodar 'verificacoes.ps1' @('-Modo', 'listar', '-Pasta', ('"{0}"' -f $dados)) (Join-Path $dados 'console-verificacoes-listar.txt')
    $vprocs = @()
    foreach ($f in $fontes) {
        $arq = Join-Path $dados ("a-verificar-" + $f.nome.ToLowerInvariant() + ".csv")
        if (-not (Test-Path $arq)) { continue }
        if (-not $fontesOk[$f.nome]) { Log "verificação $($f.nome) PULADA: fonte indisponível hoje (anúncios ficam como estavam)"; $resumoRodada.avisos += "verificação $($f.nome) pulada (fonte indisponível)"; continue }
        $vs = 'verificar-' + $f.nome.ToLowerInvariant() + '.ps1'
        $console = Join-Path $dados ("console-verificar-" + $f.nome.ToLowerInvariant() + ".txt")
        $lista = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f (Join-Path $scripts $vs)), '-Chaves', ('"{0}"' -f $arq), '-Saida', ('"{0}"' -f $dados))
        $vp0 = Start-Process -FilePath 'powershell.exe' -ArgumentList $lista -PassThru -NoNewWindow -RedirectStandardOutput $console
        $null = $vp0.Handle
        $vprocs += @{ fonte = $f.nome; proc = $vp0 }
        Log "verificação $($f.nome) iniciada ($(Linhas $arq) chaves)"
    }
    foreach ($vp in $vprocs) { $vp.proc.WaitForExit(); Log "verificação $($vp.fonte): exit $($vp.proc.ExitCode)"; if ($vp.proc.ExitCode -ne 0) { $resumoRodada.avisos += "verificação $($vp.fonte) exit $($vp.proc.ExitCode) (linhas ERRO ficam como estavam)" } }
    $code = Rodar 'verificacoes.ps1' @('-Modo', 'juntar', '-Pasta', ('"{0}"' -f $dados)) (Join-Path $dados 'console-verificacoes-juntar.txt')
    $verifFeita = $true
    Etapa '4-disponibilidade' 'OK' "$(Linhas (Join-Path $dados 'verificacao.csv')) chaves verificadas"
} else { Etapa '4-disponibilidade' 'PULADA' 'primeira rodada (não existe base.csv)' }

# ---------------------------------------------------------------- 5. base
$code = Rodar 'atualizar-base.ps1' @('-Pasta', ('"{0}"' -f $dados), '-Rodada', $Rodada) (Join-Path $dados 'console-atualizar-base.txt')
if ($code -ne 0) { Etapa '5-base' 'FALHOU' "exit $code"; $resumoRodada.exit = 1; ($resumoRodada | ConvertTo-Json -Depth 5) | Set-Content (Join-Path $dados 'rodada-resumo.json') -Encoding UTF8; exit 1 }
$rr = Get-Content (Join-Path $dados 'resumo-rodada.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Etapa '5-base' 'OK' "base $($rr.total_base) linhas, $($rr.total_ativo) ativas | novos $($rr.novos) | removidos $($rr.removidos) | preço alterado $($rr.preco_alterado) | reativados $($rr.reativados) | fora dos critérios $($rr.fora_criterios) | não verificados $($rr.nao_verificados)"

# ---------------------------------------------------------------- 6. planilha
$planilhaOk = $false
if ($SemPlanilha) { Etapa '6-planilha' 'PULADA' '-SemPlanilha' }
else {
    $travada = $false
    if (Test-Path $xlsx) { try { $fs = [System.IO.File]::Open($xlsx, 'Open', 'ReadWrite', 'None'); $fs.Close() } catch { $travada = $true } }
    if ($travada) { Etapa '6-planilha' 'FALHOU' 'planilha aberta em outro programa (feche o Excel e rode de novo com -SemColeta)'; $resumoRodada.exit = 3 }
    else {
        $png = Join-Path $dados 'png'
        $code = Rodar 'gerar-planilha.ps1' @('-Base', ('"{0}"' -f $basePath), '-Saida', ('"{0}"' -f $xlsx), '-Rodada', $Rodada, '-ResumoRodada', ('"{0}"' -f (Join-Path $dados 'resumo-rodada.json')), '-Png', ('"{0}"' -f $png)) (Join-Path $dados 'console-gerar-planilha.txt')
        if ($code -eq 0 -and (Test-Path $xlsx)) { $planilhaOk = $true; Etapa '6-planilha' 'OK' $xlsx } else { Etapa '6-planilha' 'FALHOU' "exit $code"; $resumoRodada.exit = 1 }
    }
}

# ---------------------------------------------------------------- 7. certificado de planilha
if ($planilhaOk) {
    $manuais = @(Get-ChildItem (Split-Path $xlsx -Parent) -Filter 'manuais-backup-*.csv' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1)
    $c2 = @("CERTIFICADO DE PLANILHA — rodada $Rodada", "Emitido por: rodar-rodada.ps1 em $(Get-Date -Format 'dd/MM/yyyy HH:mm')", '',
        "Planilha: $xlsx (SHA256 $(HashCurto $xlsx), $((Get-Item $xlsx).Length) bytes)",
        "Base: $basePath ($(Linhas $basePath) linhas, SHA256 $(HashCurto $basePath))",
        "Base anterior: $(if (Test-Path (Join-Path $dados 'base-anterior.csv')) { "base-anterior.csv ($(Linhas (Join-Path $dados 'base-anterior.csv')) linhas, SHA256 $(HashCurto (Join-Path $dados 'base-anterior.csv')))" } else { 'não existe (primeira rodada)' })",
        "verificacao.csv: $(if (Test-Path (Join-Path $dados 'verificacao.csv')) { "$(Linhas (Join-Path $dados 'verificacao.csv')) linhas" } else { 'não existe (nada a verificar)' })",
        "Colunas manuais: $(if ($manuais.Count) { "backup em $($manuais[0].Name) ($(Linhas $manuais[0].FullName) linhas)" } else { 'sem backup nesta rodada (planilha não existia ou sem valores manuais)' })",
        "Abas: IMÓVEIS, RESUMO, HISTÓRICO RODADAS, CRITÉRIOS. PNGs de conferência em $(Join-Path $dados 'png')",
        "resumo-rodada.json: novos $($rr.novos) | reativados $($rr.reativados) | removidos $($rr.removidos) | preço alterado $($rr.preco_alterado) | fora dos critérios $($rr.fora_criterios) | não verificados $($rr.nao_verificados) | total_base $($rr.total_base) | total_ativo $($rr.total_ativo) | LIMITE $($rr.limite) | A CONFIRMAR $($rr.a_confirmar)",
        "Coletados na área por fonte: $(($rr.coletados.PSObject.Properties | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ' | ')",
        "Premissas: ver CERTIFICADO-COLETA.md e CLAUDE.md.")
    [System.IO.File]::WriteAllLines((Join-Path $dados 'CERTIFICADO-PLANILHA.md'), $c2, $enc)
    Etapa '7-certificado-planilha' 'OK' 'CERTIFICADO-PLANILHA.md'
} else { Etapa '7-certificado-planilha' 'PULADA' 'planilha não gerada' }

# ---------------------------------------------------------------- fim
$resumoRodada.fim = (Get-Date).ToString('yyyy-MM-dd HH:mm'); $resumoRodada.minutos = [math]::Round($relogio.Elapsed.TotalMinutes, 1)
$resumoRodada.resumo_base = $rr
$resumoRodada.certificados = @{ coleta = (Join-Path $dados 'CERTIFICADO-COLETA.md'); planilha = $(if ($planilhaOk) { (Join-Path $dados 'CERTIFICADO-PLANILHA.md') } else { '' }) }
($resumoRodada | ConvertTo-Json -Depth 6) | Set-Content (Join-Path $dados 'rodada-resumo.json') -Encoding UTF8
Log "=== fim: exit $($resumoRodada.exit) em $($resumoRodada.minutos) min — rodada-resumo.json gravado ==="
exit $resumoRodada.exit
