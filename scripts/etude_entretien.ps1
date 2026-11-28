# Chiffres de la page « Conseils » (docs/conseils.html) : à quel kilométrage les vendeurs annoncent
# une distribution ou un embrayage refaits, et quelle part des annonces signale un problème.
# Entrée : recherches/annonces-minimisees.csv (indicateurs 0/1 tirés des titres : distribution, embrayage, problème)
# Sortie : docs/data/entretien.json (chiffres agrégés seulement)
# Usage  : powershell -File scripts/etude_entretien.ps1
$ErrorActionPreference = 'Stop'
$racine = [IO.Path]::GetFullPath("$PSScriptRoot\..")

Add-Type -TypeDefinition @'
using System; using System.IO; using System.Linq; using System.Text; using System.Globalization; using System.Collections.Generic;
public static class Entretien {
  static readonly CultureInfo CI = CultureInfo.InvariantCulture;
  static double Q(List<double> v, double p) { v.Sort(); double i = p * (v.Count - 1); int a = (int)Math.Floor(i), b = Math.Min(a + 1, v.Count - 1); return v[a] + (i - a) * (v[b] - v[a]); }
  static string J(double x) { return Math.Round(x, 4).ToString(CI); }
  static string S(string s) { return "\"" + s.Replace("\"", "\\\"") + "\""; }
  static string Quartiles(List<double> v) { return v.Count == 0 ? "null" : "{\"n\":" + v.Count + ",\"q1\":" + J(Q(v, .25)) + ",\"mediane\":" + J(Q(v, .5)) + ",\"q3\":" + J(Q(v, .75)) + "}"; }
  public static string Calculer(string f) {
    var distri = new List<double>(); var embr = new List<double>(); var distriDiesel = new List<double>(); var distriEssence = new List<double>();
    var parModele = new Dictionary<string, List<double>>(); var nModele = new Dictionary<string, int>();
    int[] total = new int[16], pb = new int[16], dis = new int[16]; int n = 0;
    using (var r = new StreamReader(f, Encoding.UTF8)) {
      var tete = r.ReadLine().Split(';'); var ix = new Dictionary<string, int>(); for (int i = 0; i < tete.Length; i++) ix[tete[i]] = i;
      string l;
      while ((l = r.ReadLine()) != null) {
        var c = Champs(l); if (c.Count < tete.Length) continue;
        double km; if (!double.TryParse(c[ix["km"]], NumberStyles.Any, CI, out km) || km < 0 || km > 600000) continue;
        n++; string carb = c[ix["carburant"]], cle = c[ix["marque"]] + " " + c[ix["modele"]];
        bool d = c[ix["distribution"]] == "1", e = c[ix["embrayage"]] == "1", p = c[ix["probleme"]] == "1";
        int t = Math.Min(15, (int)(km / 20000)); total[t]++; if (p) pb[t]++; if (d) dis[t]++;
        if (!nModele.ContainsKey(cle)) nModele[cle] = 0; nModele[cle]++;
        if (d && km >= 10000) { distri.Add(km); if (carb == "Diesel") distriDiesel.Add(km); else if (carb == "Essence") distriEssence.Add(km);
          if (!parModele.ContainsKey(cle)) parModele[cle] = new List<double>(); parModele[cle].Add(km); }
        if (e && km >= 10000) embr.Add(km);
      }
    }
    var o = new StringBuilder("{\"annonces\":" + n + ",");
    o.Append("\"distribution\":" + Quartiles(distri) + ",\"distributionDiesel\":" + Quartiles(distriDiesel) + ",\"distributionEssence\":" + Quartiles(distriEssence) + ",\"embrayage\":" + Quartiles(embr) + ",");
    o.Append("\"parTranche\":[" + string.Join(",", Enumerable.Range(0, 16).Where(i => total[i] >= 500).Select(i => "[" + (i * 20000) + "," + total[i] + "," + J(pb[i] / (double)total[i]) + "," + J(dis[i] / (double)total[i]) + "]")) + "],");
    o.Append("\"modeles\":[" + string.Join(",", parModele.Where(kv => kv.Value.Count >= 25 && !kv.Key.EndsWith(" Autres")).OrderByDescending(kv => kv.Value.Count).Take(12)
      .Select(kv => "[" + S(kv.Key) + "," + kv.Value.Count + "," + J(Q(kv.Value, .25)) + "," + J(Q(kv.Value, .5)) + "," + J(Q(kv.Value, .75)) + "," + nModele[kv.Key] + "]")) + "]}");
    return o.ToString();
  }
  static List<string> Champs(string l) { var r = new List<string>(); var sb = new StringBuilder(); bool q = false;
    for (int i = 0; i < l.Length; i++) { char ch = l[i]; if (q) { if (ch == '"') { if (i + 1 < l.Length && l[i + 1] == '"') { sb.Append('"'); i++; } else q = false; } else sb.Append(ch); }
      else if (ch == '"') q = true; else if (ch == ';') { r.Add(sb.ToString()); sb.Clear(); } else sb.Append(ch); }
    r.Add(sb.ToString()); return r; }
}
'@
$json = [Entretien]::Calculer("$racine\recherches\annonces-minimisees.csv")
$dest = "$racine\docs\data\entretien.json"
[IO.File]::WriteAllText($dest, "{`"calcule`":`"$(Get-Date -Format 'dd/MM/yyyy')`",`"collecte`":`"du 23/10/2026 au 05/11/2026`",`"chiffres`":$json}", (New-Object Text.UTF8Encoding($false)))
"Écrit : $dest"
