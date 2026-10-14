$p="$PSScriptRoot\..\CERTIFICADO-PLANILHA.certificado.md"
$t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
$a=$t.IndexOf('C (ÁREA DE INTERESSE) amarelo'); $b=$t.IndexOf('REMOVIDO com A e B em cinza')
$t=$t.Substring(0,$a)+'C (ÁREA DE INTERESSE) amarelo 10284031 (255,235,156) em 86 de 86 linhas LIMITE/A CONFIRMAR (qualquer status; = "LIMITE/A CONFIRMAR 86" do gerar-planilha.log), 0 amarelos faltando ou indevidos contra a base; '+$t.Substring($b)
$a=$t.IndexOf('- Texto da evidência do item 8'); $b=$t.IndexOf('- As 5 linhas sorteadas')
$t=$t.Substring(0,$a)+$t.Substring($b)
[IO.File]::WriteAllText($p,$t,(New-Object Text.UTF8Encoding($true)))
