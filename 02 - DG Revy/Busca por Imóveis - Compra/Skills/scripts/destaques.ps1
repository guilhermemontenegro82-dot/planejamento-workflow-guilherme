# destaques.ps1 — imprime o texto da prestação de contas de uma rodada (contagens + menores R$/m²), pronto para colar.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File destaques.ps1 [-Rodada 2026-10-11] [-Quantos 5]
param([string]$Rodada = '', [int]$Quantos = 5, [string]$Raiz = '')
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
if (-not $Raiz) { $Raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
if (-not $Rodada) { $Rodada = Get-Date -Format 'yyyy-MM-dd' }
$inv = [Globalization.CultureInfo]::InvariantCulture
$dados = Join-Path $Raiz "_dados\$Rodada"
$baseRows = @(Import-Csv (Join-Path $Raiz '_dados\base.csv') -Delimiter ';' -Encoding UTF8)
$rr = Get-Content (Join-Path $dados 'resumo-rodada.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$rod = $null; if (Test-Path (Join-Path $dados 'rodada-resumo.json')) { $rod = Get-Content (Join-Path $dados 'rodada-resumo.json') -Raw -Encoding UTF8 | ConvertFrom-Json }
function N($s) { $v = 0.0; if ([double]::TryParse([string]$s, [Globalization.NumberStyles]::Float, $inv, [ref]$v)) { return $v }; return $null }
function Brl($v) { return ('R$ ' + ([double]$v).ToString('N0', (Get-Culture))) }

$ativos = @($baseRows | Where-Object { $_.status -eq 'ATIVO' })
$porBairro = ($ativos | Group-Object bairro | Sort-Object Count -Descending | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ' · '
$porFonte = ($rr.coletados.PSObject.Properties | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ' · '
$caiu = @($rr.listas.preco_alterado | Where-Object { $_ -match '(\d+) -> (\d+)' -and [double]$Matches[1] -gt [double]$Matches[2] }).Count

"✔ Planilha atualizada — rodada $Rodada"
(Join-Path $Raiz 'Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx')
""
"Coleta (dentro da área): $porFonte"
"Base: $($rr.total_base) anúncios, $($rr.total_ativo) ativos ($porBairro) · LIMITE $($rr.limite) · A CONFIRMAR $($rr.a_confirmar)"
"Novos: $($rr.novos)   Removidos: $($rr.removidos)   Preço alterado: $($rr.preco_alterado) ($caiu caíram)   Reativados: $($rr.reativados)   Fora dos critérios: $($rr.fora_criterios)   Não verificados: $($rr.nao_verificados)"
if ($rod -and $rod.avisos.Count) { "Avisos da rodada: " + ($rod.avisos -join ' | ') }
""
"Destaques novos (menores R$/m², um por grupo de duplicatas, só ATIVO em área SIM):"
$vistos = @{}; $k = 0
$cand = $ativos | Where-Object { $_.dentro_area -eq 'SIM' -and $_.primeira_captura -eq $Rodada -and (N $_.preco) -and (N $_.area_util) } | Sort-Object { (N $_.preco) / (N $_.area_util) }
if (@($cand).Count -eq 0) { $cand = $ativos | Where-Object { $_.dentro_area -eq 'SIM' -and (N $_.preco) -and (N $_.area_util) } | Sort-Object { (N $_.preco) / (N $_.area_util) }; "(sem novos nesta rodada: listando os menores R$/m² de toda a base)" }
foreach ($r in $cand) {
    $g = if ($r.duplicata_grupo) { $r.duplicata_grupo } else { $r.chave }
    if ($vistos.ContainsKey($g)) { continue }; $vistos[$g] = $true; $k++
    $m2 = [math]::Round((N $r.preco) / (N $r.area_util))
    $num = if ($r.numero) { $r.numero } else { 's/nº' }
    "$k) $($r.bairro), $($r.rua), $num — $($r.area_util) m², $(Brl $r.preco) ($(Brl $m2)/m²), $($r.quartos) q, cond $(if ($r.condominio_mes) { Brl $r.condominio_mes } else { '?' }) — $($r.fonte)$(if ($r.duplicata_grupo) { " [$($r.duplicata_grupo)]" })"
"   $($r.link)"
    if ($k -ge $Quantos) { break }
}
""
if ($rr.listas.removidos.Count) { "Removidos: " + (($rr.listas.removidos | Select-Object -First 10) -join '; ') + $(if ($rr.listas.removidos.Count -gt 10) { " … (+$($rr.listas.removidos.Count - 10))" }) }
if ($rr.listas.preco_alterado.Count) { "Preços alterados: " + (($rr.listas.preco_alterado | Select-Object -First 10) -join '; ') + $(if ($rr.listas.preco_alterado.Count -gt 10) { " … (+$($rr.listas.preco_alterado.Count - 10))" }) }
