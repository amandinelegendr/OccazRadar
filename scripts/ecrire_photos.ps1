# Écrit docs/photos.js à partir de l'export navigateur des photos Wikimedia Commons
# (JSON [{type,text}] dont le texte est { "Marque|Modèle": [[année, "a/ab", "Fichier.jpg", "auteur", "licence"], …] }).
# Les photos sont choisies sur Wikimedia Commons (fichiers nommés par l'année du modèle) ; l'auteur et la licence
# viennent de l'API Commons (extmetadata Artist, LicenseShortName) et sont affichés sous chaque photo.
param([Parameter(Mandatory)] [string] $Resultat)
$ErrorActionPreference = 'Stop'
$t = (Get-Content -Raw -Encoding UTF8 $Resultat | ConvertFrom-Json)[0].text
$o = $t.Substring(0, $t.LastIndexOf('"') + 1) | ConvertFrom-Json | ConvertFrom-Json
$lignes = @($o.PSObject.Properties | ForEach-Object {
  '  ' + ($_.Name | ConvertTo-Json) + ': [' + (($_.Value | ForEach-Object { '[' + $_[0] + ',' + (($_[1..($_.Count - 1)] | ForEach-Object { $_ | ConvertTo-Json }) -join ',') + ']' }) -join ',') + ']'
})
$js = "/* Photos des modèles par année (Wikimedia Commons, fichiers nommés par l'année du modèle), relevées le $(Get-Date -Format 'dd/MM/yyyy') : [année, dossier, fichier, auteur, licence]. */`nwindow.PHOTOS = {`n" + ($lignes -join ",`n") + "`n};`n"
$dest = [IO.Path]::GetFullPath("$PSScriptRoot\..\docs\photos.js")
[IO.File]::WriteAllText($dest, $js, (New-Object Text.UTF8Encoding($false)))
"$($lignes.Count) modèles · $([math]::Round((Get-Item $dest).Length / 1KB)) Ko → $dest"
