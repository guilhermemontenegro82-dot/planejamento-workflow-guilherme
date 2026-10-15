# Chequer de planilha r1 — itens 1 a 5 e 13 (CSV, resumo, hashes)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$raiz = "D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra"
$dados = "$raiz\_dados\2026-10-15"
$rodada = "2026-10-15"
$out = "$dados\chequer-planilha-r1"

function LerCsv($p) { Import-Csv -Path $p -Delimiter ';' -Encoding UTF8 }

$base = @(LerCsv "$raiz\_dados\base.csv")
$ant  = @(LerCsv "$dados\base-anterior.csv")
$col  = @(LerCsv "$dados\coleta.csv")
$ver  = @(LerCsv "$dados\verificacao.csv")
$fora = @(LerCsv "$dados\fora-criterios.csv")
Add-Type -AssemblyName System.Web.Extensions
$ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$ser.MaxJsonLength = [int]::MaxValue
$res = $ser.DeserializeObject((Get-Content "$dados\resumo-rodada.json" -Raw -Encoding UTF8))

$bi = @{}; foreach ($r in $base) { $bi[$r.chave] = $r }
$ai = @{}; foreach ($r in $ant)  { $ai[$r.chave] = $r }
$ci = @{}; foreach ($r in $col)  { $ci[$r.chave] = $r }
$fi = @{}; foreach ($r in $fora) { $fi[$r.chave] = $r }
$vi = @{}; foreach ($r in $ver)  { $vi[$r.chave] = $r }

"base.csv: $($base.Count) linhas | base-anterior: $($ant.Count) | coleta: $($col.Count) | verificacao: $($ver.Count) | fora-criterios: $($fora.Count)"
"chaves únicas na base: $(@($bi.Keys).Count)"

# ---- Item 1: nenhuma chave da anterior sumiu
$perdidas = @($ai.Keys | Where-Object { -not $bi.ContainsKey($_) })
"ITEM1 perdidas: $($perdidas.Count)  $($perdidas -join ', ')"

# ---- Item 2: coleta (dentro_area != NAO) está na base ATIVO com ultima_verificacao = rodada
$colIn = @($col | Where-Object { $_.dentro_area -ne 'NAO' })
$colNao = @($col | Where-Object { $_.dentro_area -eq 'NAO' })
"coleta dentro_area != NAO: $($colIn.Count) | = NAO: $($colNao.Count)"
$f2 = @()
foreach ($r in $colIn) {
  $b = $bi[$r.chave]
  if ($null -eq $b) { $f2 += "$($r.chave): ausente da base"; continue }
  if ($b.status -ne 'ATIVO') { $f2 += "$($r.chave): status=$($b.status)"; continue }
  if ($b.ultima_verificacao -ne $rodada) { $f2 += "$($r.chave): ultima_verificacao=$($b.ultima_verificacao)" }
}
"ITEM2 falhas: $($f2.Count)"; $f2 | Select-Object -First 10
$ativos = @($base | Where-Object { $_.status -eq 'ATIVO' })
"base ATIVO: $($ativos.Count) (resumo total_ativo=$($res['total_ativo']))"
$ativosForaColeta = @($ativos | Where-Object { -not $ci.ContainsKey($_.chave) -or $ci[$_.chave].dentro_area -eq 'NAO' })
"ATIVO na base que não está na coleta (dentro): $($ativosForaColeta.Count)"
$ativosForaColeta | ForEach-Object { "  $($_.chave) ult_verif=$($_.ultima_verificacao) dentro_area=$($_.dentro_area) verif=$(if($vi.ContainsKey($_.chave)){$vi[$_.chave].status_site}else{'-'})" } | Select-Object -First 15
# distribuição de status
$base | Group-Object status | ForEach-Object { "  status $($_.Name): $($_.Count)" }
$base | Group-Object dentro_area | ForEach-Object { "  dentro_area $($_.Name): $($_.Count)" }

# ---- Item 3: novos
$novasChaves = @($bi.Keys | Where-Object { -not $ai.ContainsKey($_) })
$pc = @($base | Where-Object { $_.primeira_captura -eq $rodada })
$listaNovos = @($res['listas']['novos'])
"ITEM3 chaves não na anterior: $($novasChaves.Count) | primeira_captura=rodada: $($pc.Count) | resumo novos=$($res['novos']) | lista novos=$($listaNovos.Count)"
"  não-na-anterior: $($novasChaves -join ', ')"
"  primeira_captura=rodada: $(($pc | ForEach-Object { $_.chave }) -join ', ')"
$d3 = @(Compare-Object @($novasChaves) @($pc | ForEach-Object { $_.chave }))
"  diferença conjunto: $($d3.Count)"
$d3b = @(Compare-Object @($novasChaves) @($listaNovos))
"  diferença com lista do resumo: $($d3b.Count)"
foreach ($k in $novasChaves) { $b = $bi[$k]; "  NOVO $k status=$($b.status) pc=$($b.primeira_captura) uv=$($b.ultima_verificacao) dentro=$($b.dentro_area)" }

# ---- Item 4: removidos
$f4 = @()
$remHoje = @($base | Where-Object { $_.removido_em -eq $rodada })
"ITEM4 removido_em=rodada: $($remHoje.Count) | resumo removidos=$($res['removidos']) | lista=$(@($res['listas']['removidos']).Count)"
foreach ($r in $ver) {
  $b = $bi[$r.chave]
  if ($null -eq $b) { $f4 += "$($r.chave) verificada mas ausente da base"; continue }
  if ($r.status_site -in @('INATIVO','NAO_ENCONTRADO')) {
    if ($b.status -ne 'REMOVIDO') { $f4 += "$($r.chave) $($r.status_site) mas status=$($b.status)" }
    elseif ($b.removido_em -ne $rodada -and $ai[$r.chave].status -ne 'REMOVIDO') { $f4 += "$($r.chave) removido_em=$($b.removido_em)" }
  } elseif ($r.status_site -eq 'ERRO') {
    if ($b.removido_em -eq $rodada) { $f4 += "$($r.chave) ERRO mas removida hoje" }
  }
}
$ver | Group-Object status_site | ForEach-Object { "  verificacao status_site $($_.Name): $($_.Count)" }
# removidos hoje sem evidência
foreach ($b in $remHoje) {
  $v = $vi[$b.chave]
  if ($null -eq $v -or $v.status_site -notin @('INATIVO','NAO_ENCONTRADO')) { $f4 += "$($b.chave) removida hoje sem evidência em verificacao.csv (verif=$(if($v){$v.status_site}else{'nenhuma'}))" }
}
# lista do resumo x base
$listaRem = @($res['listas']['removidos'] | ForEach-Object { ($_ -split ' ')[0] })
$d4 = @(Compare-Object @($listaRem) @($remHoje | ForEach-Object { $_.chave }))
"  diferença lista resumo x removido_em=rodada: $($d4.Count)"
# fora-criterios
$foraNaBaseAnt = @($fora | Where-Object { $ai.ContainsKey($_.chave) })
"  fora-criterios na base anterior: $($foraNaBaseAnt.Count)"
$fc4 = 0
foreach ($r in $foraNaBaseAnt) {
  $b = $bi[$r.chave]
  if ($b.removido_em -eq $rodada) { $f4 += "$($r.chave) em fora-criterios mas removida hoje" }
  if ($b.status -eq 'ATIVO') { $f4 += "$($r.chave) em fora-criterios mas ainda ATIVO" }
  if ($b.status -eq 'FORA DOS CRITÉRIOS') {
    $fc4++
    if ($b.ultima_verificacao -ne $rodada) { $f4 += "$($r.chave) FORA mas ultima_verificacao=$($b.ultima_verificacao)" }
  } elseif ($b.status -ne 'REMOVIDO') { $f4 += "$($r.chave) fora-criterios com status=$($b.status)" }
}
$foraRemAntes = @($foraNaBaseAnt | Where-Object { $bi[$_.chave].status -eq 'REMOVIDO' })
"  fora-criterios: FORA DOS CRITÉRIOS=$fc4 | já REMOVIDO antes=$($foraRemAntes.Count)"
# coleta dentro_area=NAO que estava na base
$naoNaBase = @($colNao | Where-Object { $ai.ContainsKey($_.chave) })
"  coleta dentro_area=NAO que estava na base anterior: $($naoNaBase.Count)"
$naoNaBase | Group-Object { $bi[$_.chave].status } | ForEach-Object { "    status atual $($_.Name): $($_.Count)" }
foreach ($r in $naoNaBase) { $b = $bi[$r.chave]; if ($b.status -eq 'ATIVO') { $f4 += "$($r.chave) dentro_area=NAO mas ATIVO" }; if ($b.status -eq 'FORA DOS CRITÉRIOS' -and $b.ultima_verificacao -ne $rodada) { $f4 += "$($r.chave) NAO/FORA ult_verif=$($b.ultima_verificacao)" } }
# verificadas ATIVO fora da coleta
$verAtivo = @($ver | Where-Object { $_.status_site -eq 'ATIVO' })
"  verificadas ATIVO: $($verAtivo.Count)"
# contagem fora_criterios do resumo: chaves FORA que mudaram hoje (estavam na anterior com outro status, ou ult_verif = rodada)
$foraHoje = @($base | Where-Object { $_.status -eq 'FORA DOS CRITÉRIOS' -and $_.ultima_verificacao -eq $rodada })
$foraNovasHoje = @($foraHoje | Where-Object { $ai.ContainsKey($_.chave) -and $ai[$_.chave].status -ne 'FORA DOS CRITÉRIOS' })
$foraTotal = @($base | Where-Object { $_.status -eq 'FORA DOS CRITÉRIOS' })
"  FORA DOS CRITÉRIOS total=$($foraTotal.Count) | com ult_verif=rodada: $($foraHoje.Count) | passaram a FORA hoje: $($foraNovasHoje.Count) | resumo fora_criterios=$($res['fora_criterios'])"
$foraNovasHoje | Group-Object { $ai[$_.chave].status } | ForEach-Object { "    vinham de $($_.Name): $($_.Count)" }
# esperado: fora-criterios.csv na base (não REMOVIDO antes) + coleta NAO na base (não REMOVIDO antes) + verificadas ATIVO
$esp = @(@($foraNaBaseAnt | ForEach-Object { $_.chave }) + @($naoNaBase | ForEach-Object { $_.chave }) + @($verAtivo | ForEach-Object { $_.chave }) | Select-Object -Unique)
$espNaoRem = @($esp | Where-Object { $ai[$_].status -ne 'REMOVIDO' })
"  esperado (união) = $($esp.Count) | excluindo já REMOVIDO = $($espNaoRem.Count)"
$espAtivoAnt = @($esp | Where-Object { $ai[$_].status -eq 'ATIVO' })
"  esperado vindos de ATIVO = $($espAtivoAnt.Count)"
# FORA dos critérios hoje sem evidência
$semEv = @($foraNovasHoje | Where-Object { -not $fi.ContainsKey($_.chave) -and -not ($ci.ContainsKey($_.chave) -and $ci[$_.chave].dentro_area -eq 'NAO') -and -not ($vi.ContainsKey($_.chave) -and $vi[$_.chave].status_site -eq 'ATIVO') })
"  passaram a FORA hoje sem evidência: $($semEv.Count)"
$semEv | Select-Object -First 5 | ForEach-Object { "    $($_.chave) ant=$($ai[$_.chave].status)" }
# lista fora_criterios do resumo
$listaFora = @($res['listas']['fora_criterios'])
"  lista fora_criterios no resumo: $($listaFora.Count)"
# motivos
$foraNovasHoje | ForEach-Object { if ($fi.ContainsKey($_.chave)) { $fi[$_.chave].motivo -replace '\d+',"N" } elseif ($ci.ContainsKey($_.chave)) { "area: " + ($ci[$_.chave].motivo_area -replace '\d+','N') } else { 'verif ATIVO' } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 12 | ForEach-Object { "    motivo [$($_.Name)]: $($_.Count)" }
"ITEM4 falhas: $($f4.Count)"; $f4 | Select-Object -First 15

# ---- Item 5: preço alterado
$listaPreco = @($res['listas']['preco_alterado'])
"ITEM5 lista preco_alterado: $($listaPreco.Count)"
$pa = @($base | Where-Object { $_.preco_alterado_em -eq $rodada })
"  preco_alterado_em=rodada na base: $($pa.Count)"
foreach ($k in $listaPreco) {
  $kk = ($k -split ' ')[0]
  $b = $bi[$kk]; $a = $ai[$kk]
  "  $k => base preco=$($b.preco) preco_anterior=$($b.preco_anterior) alterado_em=$($b.preco_alterado_em) hist=[$($b.historico_precos)] | anterior preco=$($a.preco) hist=[$($a.historico_precos)] | coleta preco=$(if($ci[$kk]){$ci[$kk].preco}elseif($fi[$kk]){'fora:'+$fi[$kk].preco}else{'-'})"
}
foreach ($b in $pa) { if ($listaPreco -notcontains $b.chave -and -not ($listaPreco | Where-Object { $_ -like "$($b.chave)*" })) { "  preco_alterado_em=rodada fora da lista: $($b.chave)" } }

# ---- Item 13: hashes e contagens do certificado
$h = (Get-FileHash "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx" -Algorithm SHA256).Hash
$hb = (Get-FileHash "$raiz\_dados\base.csv" -Algorithm SHA256).Hash
$ha = (Get-FileHash "$dados\base-anterior.csv" -Algorithm SHA256).Hash
$sz = (Get-Item "$raiz\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx").Length
"ITEM13 xlsx sha256=$h bytes=$sz | base sha256=$hb linhas=$($base.Count) | anterior sha256=$ha linhas=$($ant.Count) | verificacao=$($ver.Count) | manuais-backup linhas=$(@(LerCsv "$raiz\Planilha de Apartamentos Pesquisados\manuais-backup-2026-10-15.csv").Count)"
