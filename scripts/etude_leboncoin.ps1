# Calculs de l'étude (page docs/etude.html) à partir des annonces leboncoin collectées et des données ouvertes du dépôt.
# Entrée : recherches/outil-affaire/donnees-utiles.csv (annonces nettoyées, privé, non publié)
#          docs/data/immatriculations_regions.json (SDES, données ouvertes)
# Sortie : docs/data/etude.json (chiffres agrégés seulement, aucune annonce individuelle)
# Usage  : powershell -File scripts/etude_leboncoin.ps1
$ErrorActionPreference = 'Stop'
$racine = [IO.Path]::GetFullPath("$PSScriptRoot\..")
$csv = "$racine\recherches\outil-affaire\donnees-utiles.csv"

Add-Type -TypeDefinition @'
using System; using System.IO; using System.Linq; using System.Text; using System.Globalization; using System.Collections.Generic;

public static class Etude {
  static readonly CultureInfo CI = CultureInfo.InvariantCulture;
  public const int AREF = 2026;
  static double Med(List<double> v) { if (v.Count == 0) return double.NaN; v.Sort(); int n = v.Count; return n % 2 == 1 ? v[n / 2] : (v[n / 2 - 1] + v[n / 2]) / 2; }
  static double Q(List<double> v, double p) { v.Sort(); double i = p * (v.Count - 1); int a = (int)Math.Floor(i); int b = Math.Min(a + 1, v.Count - 1); return v[a] + (i - a) * (v[b] - v[a]); }
  static string J(double x) { return double.IsNaN(x) ? "null" : Math.Round(x, 4).ToString(CI); }
  static string S(string s) { return "\"" + s.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\""; }

  // Loi normale : p-value bilatérale (approximation d'Abramowitz et Stegun 7.1.26)
  static double PNorm(double z) { z = Math.Abs(z) / Math.Sqrt(2); double t = 1 / (1 + 0.3275911 * z);
    double e = t * (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429)))) * Math.Exp(-z * z); return e; }

  public static string Calculer(string fichier) {
    var prix = new List<double>(); var marque = new List<string>(); var modele = new List<string>(); var annee = new List<int>(); var km = new List<double>();
    var carbu = new List<string>(); var auto = new List<bool>(); var pw = new List<double>(); var pro = new List<bool>();
    using (var r = new StreamReader(fichier, Encoding.UTF8)) {
      r.ReadLine(); string l;
      while ((l = r.ReadLine()) != null) {
        var c = l.Split(';'); if (c.Length < 10) continue;
        prix.Add(double.Parse(c[1], CI)); marque.Add(c[2]); modele.Add(c[3]); annee.Add(int.Parse(c[4], CI)); km.Add(double.Parse(c[5], CI));
        carbu.Add(c[6]); auto.Add(c[7] == "Automatique"); pw.Add(c[8].Length > 0 ? double.Parse(c[8], CI) : 0); pro.Add(c[9] == "Pro");
      }
    }
    int N = prix.Count; var o = new StringBuilder("{");
    o.Append("\"n\":" + N + ",");

    // 1. Répartition des prix (tranches de 1 000 €) et repères
    var tous = new List<double>(prix);
    int[] h = new int[51]; foreach (var p in prix) h[Math.Min(50, (int)(p / 1000))]++;
    o.Append("\"prix\":{\"mediane\":" + J(Med(new List<double>(prix))) + ",\"q1\":" + J(Q(tous, .25)) + ",\"q3\":" + J(Q(tous, .75)) +
      ",\"sous10k\":" + J(prix.Count(p => p <= 10000) / (double)N) + ",\"sous13k\":" + J(prix.Count(p => p <= 13000) / (double)N) + ",\"sous15k\":" + J(prix.Count(p => p <= 15000) / (double)N) +
      ",\"tranches\":[" + string.Join(",", h) + "]},");

    // 2. Prix médian par âge (0 à 25 ans) et perte de valeur annuelle (régression du log du prix médian, de 3 à 15 ans)
    var parAge = new Dictionary<int, List<double>>(); var kmAge = new Dictionary<int, List<double>>();
    for (int i = 0; i < N; i++) { int a = Math.Max(0, AREF - annee[i]); if (a > 25) continue;
      if (!parAge.ContainsKey(a)) { parAge[a] = new List<double>(); kmAge[a] = new List<double>(); } parAge[a].Add(prix[i]); kmAge[a].Add(km[i]); }
    var ages = parAge.Keys.OrderBy(a => a).ToList();
    o.Append("\"ages\":[" + string.Join(",", ages.Select(a => "[" + a + "," + J(Med(parAge[a])) + "," + parAge[a].Count + "," + J(Med(kmAge[a])) + "]")) + "],");
    { double sx = 0, sy = 0, sxx = 0, sxy = 0; int n = 0; foreach (var a in ages) { if (a < 3 || a > 15) continue; double y = Math.Log(Med(parAge[a])); sx += a; sy += y; sxx += a * a; sxy += a * y; n++; }
      double pente = (n * sxy - sx * sy) / (n * sxx - sx * sx); o.Append("\"perteAn\":" + J(1 - Math.Exp(pente)) + ","); }

    // 3. À âge égal (8 à 12 ans) : prix médian par tranche de 20 000 km
    var parKm = new SortedDictionary<int, List<double>>();
    for (int i = 0; i < N; i++) { int a = AREF - annee[i]; if (a < 8 || a > 12 || km[i] >= 300000) continue; int t = (int)(km[i] / 20000);
      if (!parKm.ContainsKey(t)) parKm[t] = new List<double>(); parKm[t].Add(prix[i]); }
    o.Append("\"km812\":[" + string.Join(",", parKm.Where(kv => kv.Value.Count >= 100).Select(kv => "[" + (kv.Key * 20000) + "," + J(Med(kv.Value)) + "," + kv.Value.Count + "]")) + "],");

    // 4. Dispersion pour une même voiture : groupes modèle × année × tranche de 20 000 km (au moins 30 annonces)
    var cellules = new Dictionary<string, List<double>>();
    for (int i = 0; i < N; i++) { if (modele[i] == "Autres") continue; string k = marque[i] + "|" + modele[i] + "|" + annee[i] + "|" + (int)(km[i] / 20000);
      if (!cellules.ContainsKey(k)) cellules[k] = new List<double>(); cellules[k].Add(prix[i]); }
    var ecarts = new List<double>(); var eco = new List<double>(); var ecoEur = new List<double>(); int nCell = 0, nAnn = 0;
    foreach (var v in cellules.Values) { if (v.Count < 30) continue; double q1 = Q(v, .25), me = Med(v); ecarts.Add(Q(v, .75) / q1 - 1);
      eco.Add(1 - q1 / me); ecoEur.Add(me - q1); nCell++; nAnn += v.Count; }
    // Économie d'une bonne affaire : écart entre le prix médian du groupe et le seuil du quart le moins cher
    o.Append("\"dispersion\":{\"ecartMedian\":" + J(Med(ecarts)) + ",\"economie\":" + J(Med(eco)) + ",\"economieEur\":" + J(Med(ecoEur)) + ",\"groupes\":" + nCell + ",\"annonces\":" + nAnn + "},");

    // 5. Test : à voiture égale, un vendeur pro est-il plus cher ? Une boîte automatique ?
    // Régression du log du prix avec effets fixes modèle (transformation « within ») :
    // âge, km, km², log(puissance), boîte auto, vendeur pro, carburant (Diesel en référence). Annonces avec puissance connue, modèles nommés.
    string[] carbs = { "Essence", "Hybride", "Hybride rechargeable", "Électrique", "GPL / GNV" };
    int P = 6 + carbs.Length; var rows = new List<int>();
    for (int i = 0; i < N; i++) if (pw[i] >= 30 && modele[i] != "Autres") rows.Add(i);
    Func<int, double[]> X = i => { var x = new double[P]; double k = km[i] / 10000; x[0] = Math.Max(0, AREF - annee[i]); x[1] = k; x[2] = k * k / 10; x[3] = Math.Log(pw[i]);
      x[4] = auto[i] ? 1 : 0; x[5] = pro[i] ? 1 : 0; for (int j = 0; j < carbs.Length; j++) x[6 + j] = carbu[i] == carbs[j] ? 1 : 0; return x; };
    var moyX = new Dictionary<string, double[]>(); var moyY = new Dictionary<string, double>(); var cnt = new Dictionary<string, int>();
    foreach (var i in rows) { string g = marque[i] + "|" + modele[i]; var x = X(i);
      if (!cnt.ContainsKey(g)) { cnt[g] = 0; moyX[g] = new double[P]; moyY[g] = 0; } cnt[g]++; moyY[g] += Math.Log(prix[i]); for (int j = 0; j < P; j++) moyX[g][j] += x[j]; }
    foreach (var g in cnt.Keys.ToList()) { moyY[g] /= cnt[g]; for (int j = 0; j < P; j++) moyX[g][j] /= cnt[g]; }
    var XtX = new double[P, P]; var Xty = new double[P];
    foreach (var i in rows) { string g = marque[i] + "|" + modele[i]; var x = X(i); double y = Math.Log(prix[i]) - moyY[g]; for (int a = 0; a < P; a++) { x[a] -= moyX[g][a]; }
      for (int a = 0; a < P; a++) { Xty[a] += x[a] * y; for (int b = 0; b < P; b++) XtX[a, b] += x[a] * x[b]; } }
    var inv = Inverse(XtX); var beta = new double[P]; for (int a = 0; a < P; a++) for (int b = 0; b < P; b++) beta[a] += inv[a, b] * Xty[b];
    double ssr = 0, sst = 0; foreach (var i in rows) { string g = marque[i] + "|" + modele[i]; var x = X(i); double y = Math.Log(prix[i]) - moyY[g], f = 0;
      for (int a = 0; a < P; a++) f += (x[a] - moyX[g][a]) * beta[a]; ssr += (y - f) * (y - f); sst += y * y; }
    int ddl = rows.Count - P - cnt.Count; double s2 = ssr / ddl;
    Func<int, string> coef = a => { double se = Math.Sqrt(s2 * inv[a, a]), z = beta[a] / se;
      return "{\"effet\":" + J(Math.Exp(beta[a]) - 1) + ",\"bas\":" + J(Math.Exp(beta[a] - 1.96 * se) - 1) + ",\"haut\":" + J(Math.Exp(beta[a] + 1.96 * se) - 1) + ",\"z\":" + J(z) + ",\"p\":" + PNorm(z).ToString("E2", CI) + "}"; };
    o.Append("\"test\":{\"annonces\":" + rows.Count + ",\"modeles\":" + cnt.Count + ",\"r2Intra\":" + J(1 - ssr / sst) + ",\"pro\":" + coef(5) + ",\"auto\":" + coef(4) +
      ",\"an\":" + coef(0) + ",\"km10k\":" + coef(1) + ",\"essence\":" + coef(6) + "},");
    // Poids de chaque caractéristique : écart-type de sa contribution au log du prix, au sein d'un même modèle (coefficient standardisé)
    { var grp = new Dictionary<string, int[]> { { "age", new[] { 0 } }, { "kilometrage", new[] { 1, 2 } }, { "puissance", new[] { 3 } }, { "boite", new[] { 4 } }, { "vendeur", new[] { 5 } }, { "carburant", Enumerable.Range(6, carbs.Length).ToArray() } };
      var c1 = grp.Keys.ToDictionary(k => k, k => 0.0); var c2 = grp.Keys.ToDictionary(k => k, k => 0.0);
      foreach (var i in rows) { string g = marque[i] + "|" + modele[i]; var x = X(i);
        foreach (var kv in grp) { double c = 0; foreach (var a in kv.Value) c += (x[a] - moyX[g][a]) * beta[a]; c1[kv.Key] += c; c2[kv.Key] += c * c; } }
      o.Append("\"poids\":{" + string.Join(",", grp.Keys.Select(k => { double m = c1[k] / rows.Count; return S(k) + ":" + J(Math.Sqrt(c2[k] / rows.Count - m * m)); })) + "},"); }
    // Taille d'effet du vendeur pro : écart des moyennes de résidus pro / particulier, rapporté à l'écart-type des résidus (d de Cohen)
    { double sp = 0, sq = 0, spp = 0, sqq = 0; int np = 0, nq = 0;
      foreach (var i in rows) { string g = marque[i] + "|" + modele[i]; var x = X(i); double y = Math.Log(prix[i]) - moyY[g], f = 0;
        for (int a = 0; a < P; a++) if (a != 5) f += (x[a] - moyX[g][a]) * beta[a]; double e = y - f; if (pro[i]) { sp += e; spp += e * e; np++; } else { sq += e; sqq += e * e; nq++; } }
      double mp = sp / np, mq = sq / nq, vp = spp / np - mp * mp, vq = sqq / nq - mq * mq, sd = Math.Sqrt(((np - 1) * vp + (nq - 1) * vq) / (np + nq - 2));
      o.Append("\"cohenPro\":" + J((mp - mq) / sd) + ",\"nPro\":" + np + ",\"nPart\":" + nq + ","); }

    // 6. Offre : vendeurs, carburants, modèles les plus proposés
    o.Append("\"partPro\":" + J(pro.Count(x => x) / (double)N) + ",\"partAuto\":" + J(auto.Count(x => x) / (double)N) + ",");
    o.Append("\"carburants\":{" + string.Join(",", carbu.GroupBy(x => x).OrderByDescending(g => g.Count()).Select(g => S(g.Key) + ":" + g.Count())) + "},");
    o.Append("\"topModeles\":[" + string.Join(",", Enumerable.Range(0, N).Where(i => modele[i] != "Autres").GroupBy(i => marque[i] + " " + modele[i]).OrderByDescending(g => g.Count()).Take(10)
      .Select(g => "[" + S(g.Key) + "," + g.Count() + "," + J(Med(g.Select(i => prix[i]).ToList())) + "]")) + "],");
    o.Append("\"ageMedian\":" + J(Med(annee.Select(a => (double)Math.Max(0, AREF - a)).ToList())) + ",\"kmMedian\":" + J(Med(new List<double>(km))));
    return o.Append("}").ToString();
  }

  static double[,] Inverse(double[,] m) {
    int n = m.GetLength(0); var a = new double[n, 2 * n];
    for (int i = 0; i < n; i++) { for (int j = 0; j < n; j++) a[i, j] = m[i, j]; a[i, n + i] = 1; }
    for (int c = 0; c < n; c++) { int p = c; for (int i = c + 1; i < n; i++) if (Math.Abs(a[i, c]) > Math.Abs(a[p, c])) p = i;
      for (int j = 0; j < 2 * n; j++) { var t = a[c, j]; a[c, j] = a[p, j]; a[p, j] = t; }
      double d = a[c, c]; for (int j = 0; j < 2 * n; j++) a[c, j] /= d;
      for (int i = 0; i < n; i++) if (i != c) { double f = a[i, c]; for (int j = 0; j < 2 * n; j++) a[i, j] -= f * a[c, j]; } }
    var r = new double[n, n]; for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) r[i, j] = a[i, n + j]; return r;
  }
}
'@

$lbc = [Etude]::Calculer($csv)

# Données ouvertes : immatriculations de voitures d'occasion en France (SDES), total et carburants, dernière année
$sdes = Get-Content -Raw -Encoding UTF8 "$racine\docs\data\immatriculations_regions.json" | ConvertFrom-Json
$an = ($sdes.annees | Measure-Object -Maximum).Maximum
$tot = 0; $carb = @{}
foreach ($r in $sdes.regions) { $o = $r.occasions."$an"; $tot += $o.total; foreach ($p in $o.carburants.PSObject.Properties) { $carb[$p.Name] = [int]$carb[$p.Name] + $p.Value } }
$carbJson = ($carb.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { ($_.Name | ConvertTo-Json) + ':' + $_.Value }) -join ','
$ouvert = "{`"annee`":$an,`"occasions`":$tot,`"carburants`":{$carbJson},`"source`":$($sdes.source | ConvertTo-Json),`"jeu`":$($sdes.jeu_de_donnees | ConvertTo-Json),`"millesime`":$($sdes.millesime | ConvertTo-Json)}"

$json = "{`"calcule`":`"$(Get-Date -Format 'dd/MM/yyyy')`",`"collecte`":`"du 23/10/2026 au 05/11/2026`",`"leboncoin`":$lbc,`"sdes`":$ouvert}"
$dest = "$racine\docs\data\etude.json"
[IO.File]::WriteAllText($dest, $json, (New-Object Text.UTF8Encoding($false)))
"Écrit : $dest ($([math]::Round((Get-Item $dest).Length / 1KB)) Ko)"
