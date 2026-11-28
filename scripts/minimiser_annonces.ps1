# Minimisation des annonces leboncoin (RGPD, article 5.1.c) : ne garde que les champs utiles à l'étude.
# Entrée : recherches/leboncoin-voitures/annonces-toutes.csv (+ annonces-en-attente.csv s'il existe), fichiers bruts privés
# Sortie : recherches/annonces-minimisees.csv, sans donnée permettant de retrouver un vendeur :
#   - retirés : identifiant et adresse de l'annonce, titre, description, nom du vendeur, ville, code postal, coordonnées, photos
#   - l'identifiant leboncoin est remplacé par un numéro d'ordre (dédoublonnage fait avant)
#   - le titre est réduit à trois indicateurs 0/1 : problème signalé, distribution refaite ou évoquée, embrayage évoqué
# Usage : powershell -File scripts/minimiser_annonces.ps1
$ErrorActionPreference = 'Stop'
$racine = [IO.Path]::GetFullPath("$PSScriptRoot\..")
$entrees = @("$racine\recherches\leboncoin-voitures\annonces-toutes.csv", "$racine\recherches\leboncoin-voitures\annonces-en-attente.csv") | Where-Object { Test-Path $_ }
$sortie = "$racine\recherches\annonces-minimisees.csv"

Add-Type -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Collections.Generic; using System.Text.RegularExpressions;
public static class Minimiser {
  // Même définition que le filtre de construire.ps1 : annonces signalant un problème (accident, panne, pour pièces…)
  static readonly Regex Probleme = new Regex("accident|sinistr|dans l.?[ée]tat|pour pi[eè]ces|et pi[eè]ces|\\blot de\\b|[ée]change|[ée]pave|\\bhs\\b|en panne|panne moteur|ne d[ée]marre|non roulant|moteur (cass|mort|bloqu)|joint de culasse|bo[iî]te (cass|hs)|export|marchand|professionnel uniquement|grêl|sans ct|sans contr[ôo]le", RegexOptions.IgnoreCase);
  static readonly Regex Distribution = new Regex("distri", RegexOptions.IgnoreCase), Embrayage = new Regex("embrayage", RegexOptions.IgnoreCase);
  static string Q(string s) { return s.IndexOfAny(new[] { ';', '"', '\n', '\r' }) < 0 ? s : "\"" + s.Replace("\"", "\"\"").Replace("\r", " ").Replace("\n", " ") + "\""; }

  public static string Ecrire(string[] fichiers, string sortie) {
    var vus = new HashSet<string>(); int lues = 0, gardees = 0;
    using (var w = new StreamWriter(sortie, false, new UTF8Encoding(false))) {
      w.WriteLine("id;titre;date;prix;marque;modele;annee;km;carburant;boite;puissance_din;vendeur;type;departement;probleme;distribution;embrayage");
      foreach (var f in fichiers)
        using (var fs = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
        using (var r = new StreamReader(fs, Encoding.UTF8)) {
          var tete = Lire(r); if (tete == null) continue; var ix = new Dictionary<string, int>();
          for (int i = 0; i < tete.Count; i++) ix[tete[i].Trim('﻿')] = i;
          List<string> c;
          while ((c = Lire(r)) != null) {
            if (c.Count < tete.Count) continue; lues++;
            if (!vus.Add(c[ix["id"]])) continue;                       // dédoublonnage sur l'identifiant, qui n'est pas recopié
            string titre = c[ix["titre"]], date = c[ix["date"]];
            gardees++;
            w.WriteLine(string.Join(";", gardees, "", date.Length >= 10 ? date.Substring(0, 10) : "", c[ix["prix"]], Q(c[ix["marque"]]), Q(c[ix["modele"]]), c[ix["annee"]], c[ix["km"]],
              Q(c[ix["carburant"]]), Q(c[ix["boite"]]), Q(c[ix["puissance_din"]]), c[ix["vendeur"]] == "Pro" ? "Pro" : "Particulier", Q(c[ix["type"]]), Q(c[ix["dep"]]),
              Probleme.IsMatch(titre) ? 1 : 0, Distribution.IsMatch(titre) ? 1 : 0, Embrayage.IsMatch(titre) ? 1 : 0));
          }
        }
    }
    return "lues " + lues + " ; gardées (sans doublon) " + gardees;
  }

  // Lecture d'une ligne CSV (séparateur ;, champs entre guillemets pouvant contenir des retours à la ligne)
  static List<string> Lire(StreamReader r) {
    var champs = new List<string>(); var cur = new StringBuilder(); bool q = false; int c; bool vide = true;
    while ((c = r.Read()) != -1) {
      vide = false; char ch = (char)c;
      if (q) { if (ch == '"') { if (r.Peek() == '"') { cur.Append('"'); r.Read(); } else q = false; } else cur.Append(ch); }
      else if (ch == '"') q = true;
      else if (ch == ';') { champs.Add(cur.ToString()); cur.Clear(); }
      else if (ch == '\n') { champs.Add(cur.ToString().TrimEnd('\r')); return champs; }
      else cur.Append(ch);
    }
    if (vide) return null; champs.Add(cur.ToString().TrimEnd('\r')); return champs;
  }
}
'@

[Minimiser]::Ecrire([string[]]$entrees, $sortie)
"Écrit : $sortie ($([math]::Round((Get-Item $sortie).Length / 1MB, 1)) Mo)"
