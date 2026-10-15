---
name: busca-imoveis-atualizar
description: "Atualiza a planilha de apartamentos à venda em Ipanema e Leblon (DG Revy, compra para investimento): busca VivaReal/Zap, QuintoAndar e Chaves na Mão com os critérios do Guilherme (R$ 500 mil a 1,1 milhão, 35 a 70 m², dentro das áreas marcadas no mapa), acrescenta os anúncios novos, confere se os antigos continuam no ar e marca os removidos, com chequers independentes. Use sempre que o Guilherme pedir para 'atualizar a planilha de imóveis', 'rodar a busca de apartamentos', 'buscar imóveis', 'procurar apartamentos em Ipanema/Leblon', 'ver se tem imóvel novo', 'conferir se os imóveis ainda estão disponíveis' ou qualquer pedido de atualização da pesquisa de compra de imóveis."
---

# Busca por Imóveis (Compra) — Atualizar a planilha

Anuncie-se: `▶ busca-imoveis-atualizar — rodada <AAAA-MM-DD> iniciada`.
Raiz: `D:\12- Claude - works\02 - DG Revy\Busca por Imóveis - Compra` (abaixo, `<raiz>`). Português do Brasil, respostas curtas, resultado primeiro. Não leia os scripts inteiros: eles já estão prontos e testados; seu trabalho é disparar, esperar, conferir e prestar contas.

## Onde esta skill roda
- **Claude Code no PC do Guilherme (Windows, PowerShell e Excel instalados): modo completo**, abaixo. Qualquer modelo serve: os scripts fazem o trabalho pesado.
- **Cowork (sem PowerShell no PC): não há como rodar a busca.** Diga em uma linha que a atualização roda no Claude Code (basta dizer lá "atualizar a planilha de imóveis"), ofereça o que dá para fazer aqui (ler a planilha e responder perguntas: skill `busca-imoveis-consultar`) e pare. Nunca tente buscar os sites pelo navegador.

## Regras invioláveis
1. Tudo dentro de `<raiz>`. Nada no OneDrive, nunca. Nada no diretório temporário da sessão.
2. A planilha modelo do Guilherme (`Planilha de Apartamentos Pesquisados\Planilha modelo para preenchimento.xlsx`) é intocável.
3. Nenhuma linha da base é apagada (`_dados\base.csv` é a fonte da verdade). Imóvel que sumiu vira `REMOVIDO` com data; preço que mudou guarda o anterior. As colunas manuais `AVALIAÇÃO (SÓCIOS)` e `OBSERVAÇÕES` são dele e sobrevivem à regeneração.
4. Só os scripts falam com os sites. Sem navegador, sem instalar nada, sem reescrever script no meio da rodada.
5. A rodada só é entregue com os dois chequers `APROVADO`. Reprovou: corrija, refaça e reconfira (até 2 rodadas); persistindo, entregue com o veredito em aberto e explique.
6. Nunca declarar cobertura que não houve. Fonte que falhou é dita como falhou (o script já cuida de não marcar os anúncios dela como removidos).
7. Zero perguntas de permissão. Pergunta de conceito só se a resposta mudar o trabalho.

## Etapa 1 — Rodar a rodada inteira (um comando)
Diga em 2 linhas o que vai acontecer (uns 20 minutos; ele pode continuar trabalhando) e rode **em segundo plano** (ferramenta PowerShell, `run_in_background: true`):
```
powershell -NoProfile -ExecutionPolicy Bypass -File "<raiz>\Skills\scripts\rodar-rodada.ps1"
```
O script faz tudo: coleta nas 3 fontes em paralelo → consolidação (critérios, área, duplicatas) → `CERTIFICADO-COLETA.md` → disponibilidade dos anúncios antigos → base → planilha (com PNGs de conferência) → `CERTIFICADO-PLANILHA.md` → `rodada-resumo.json`, tudo em `<raiz>\_dados\<hoje>\`.
Espere a notificação de término (não fique consultando). Depois leia `<raiz>\_dados\<hoje>\rodada-resumo.json` e as últimas 15 linhas de `rodada.log`. Código de saída:
- `0`: tudo feito. Siga para a etapa 2.
- `2`: feito, mas alguma fonte ficou indisponível ou parcial (`avisos` no JSON). Siga para a etapa 2 e cite isso na prestação de contas.
- `3`: planilha não gerada porque está aberta no Excel. Peça para fechar, espere a resposta e rode `rodar-rodada.ps1 -SemColeta` (refaz só da consolidação em diante, sem buscar de novo).
- `1`: parou. Leia `rodada.log` e o `console-<etapa>.txt` correspondente; se for coisa óbvia (pasta, arquivo), corrija e rode de novo (`-SemColeta` se a coleta tiver terminado); senão entregue o erro ao Guilherme com o trecho do log.

## Etapa 2 — Chequers (em paralelo, contexto isolado)
Lance os dois ao mesmo tempo com a ferramenta `Agent` (`subagent_type: general-purpose`, `run_in_background: true`), com estes prompts, trocando `<hoje>` e `n` (rodada do chequer, começa em 1):

Chequer da coleta:
> Você é o agente descrito em `<raiz>\Skills\agentes\agente-chequer-coleta.md`. Leia esse arquivo inteiro e execute o papel dele à risca. Parâmetros: raiz `<raiz>`; pasta da rodada `<raiz>\_dados\<hoje>`; certificado `<raiz>\_dados\<hoje>\CERTIFICADO-COLETA.md`; rodada do chequer n. HTTP só pelo curl.exe do Windows. Não altere nada além do seu certificado e da sua pasta de trabalho. Responda com o veredito, as falhas (até 5 linhas) e o caminho do certificado.

Chequer da planilha:
> Você é o agente descrito em `<raiz>\Skills\agentes\agente-chequer-planilha.md`. Leia esse arquivo inteiro e execute o papel dele à risca. Parâmetros: raiz `<raiz>`; pasta da rodada `<raiz>\_dados\<hoje>`; certificado `<raiz>\_dados\<hoje>\CERTIFICADO-PLANILHA.md`; planilha `<raiz>\Planilha de Apartamentos Pesquisados\Apartamentos Pesquisados - Ipanema e Leblon.xlsx`; base `<raiz>\_dados\base.csv`; rodada do chequer n. Abra a planilha só para leitura via Excel COM e feche sem salvar. Não altere nada além do seu certificado e da sua pasta de trabalho. Responda com o veredito, as falhas (até 5 linhas) e o caminho do certificado.

Espere os dois. Os certificados ficam em `<raiz>\_dados\<hoje>\CERTIFICADO-COLETA.certificado.md` e `CERTIFICADO-PLANILHA.certificado.md` (`VEREDITO: APROVADO | REPROVADO`).
Se um reprovar: leia as falhas. Falha de dado/formatação da planilha ou da base → rode `rodar-rodada.ps1 -SemColeta` e chame o chequer de novo (n+1). Falha de cobertura de uma fonte → rode `rodar-rodada.ps1` completo. Falha que exija mudar script ou regra → pare e leve ao Guilherme com o trecho do certificado (não reescreva regra de negócio por conta própria).

## Etapa 3 — Fechamento
1. Git, da raiz do workspace `D:\12- Claude - works`:
```
git add -- ".gitignore" "02 - DG Revy/Busca por Imóveis - Compra"
git commit -m "Busca Imóveis: rodada <hoje> — <n> novos, <n> removidos, <n> preços alterados"
git push
```
(o `.gitignore` já deixa de fora xlsx, JSONs de página e CSVs brutos).
2. Texto da prestação de contas: rode e cole a saída, completando os vereditos dos chequers:
```
powershell -NoProfile -ExecutionPolicy Bypass -File "<raiz>\Skills\scripts\destaques.ps1" -Rodada <hoje>
```
Acrescente ao fim:
```
Chequers: coleta APROVADO (rodada n) · planilha APROVADO (rodada n)
Etapas: rodada ✔ (exit 0/2/3) · chequers ✔ · commit ✔
Pendências: <avisos do rodada-resumo.json, fonte indisponível, A CONFIRMAR em excesso, ou "nenhuma">
```
Toda etapa aparece como feita, pulada (com motivo) ou falhou. Nunca omitir.

## Se ele pedir para mudar um critério
Preço, área, tipos ou condomínio mínimo (`condominio_min`, R$/mês; 0 desliga): editar `<raiz>\Sites e critérios para Busca\criterios.json`. Ruas: `<raiz>\Listagem das ruas\ruas.csv` (coluna `situacao`: `incluída` | `excluída`). Mapa (polígonos): pedir ao Claude Code com o modelo forte, porque exige refazer `Áreas de interesse\poligonos\*.geojson`. Registrar a mudança em `<raiz>\CLAUDE.md` (seção "Premissas e decisões", com data) e rodar a atualização normalmente.

## Se precisar rodar por partes (só quando o rodar-rodada.ps1 não resolver)
Todos em `<raiz>\Skills\scripts\`, nesta ordem, com `<dados>` = `<raiz>\_dados\<hoje>`:
`coletar-vivareal.ps1 -Saida <dados>` · `coletar-quintoandar.ps1 -Saida <dados>` · `coletar-chavesnamao.ps1 -Saida <dados>` (podem rodar em paralelo) → `consolidar.ps1 -Pasta <dados>` → `verificacoes.ps1 -Modo listar -Pasta <dados>` → `verificar-<fonte>.ps1 -Chaves <dados>\a-verificar-<fonte>.csv -Saida <dados>` (só fontes que coletaram) → `verificacoes.ps1 -Modo juntar -Pasta <dados>` → `atualizar-base.ps1 -Pasta <dados> -Rodada <hoje>` → `gerar-planilha.ps1 -Base <raiz>\_dados\base.csv -Saida "<xlsx>" -Rodada <hoje> -ResumoRodada <dados>\resumo-rodada.json -Png <dados>\png`. Os certificados têm o formato dos gerados pelo `rodar-rodada.ps1` (contagens + hash SHA256 curto dos arquivos).

## Log de mudanças
- 11/10/2026 — v1: escrita a partir dos documentos e decisões do Guilherme (motor no Claude Code; polígono + ruas; removidos ficam na linha; uma linha por anúncio com duplicata).
- 11/10/2026 — v2: rodada inteira num comando (`rodar-rodada.ps1`) para rodar com modelo mais barato; chequers em paralelo; `destaques.ps1` para a prestação de contas; decisões dele após a 1ª rodada (N. S. de Copacabana e Francisco Sá fora; coberturas e flats entram; IPTU anual ÷ 12).
