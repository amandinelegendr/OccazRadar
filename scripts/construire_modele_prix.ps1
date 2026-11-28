# Construit le modèle de prix du site (docs/modele-prix.js) à partir des annonces minimisées :
#  1. recherches/outil-affaire/donnees-utiles.csv : les 10 champs utiles, nettoyés (privé, lu par scripts/etude_leboncoin.ps1)
#  2. docs/modele-prix.js : un modèle de prix par modèle de voiture (repli par marque, puis global) ; coefficients seulement
#  3. affiche la précision du modèle mesurée sur des annonces mises de côté
# Entrée : recherches/annonces-minimisees.csv, produit par scripts/minimiser_annonces.ps1 (aucune donnée personnelle).
# Le calcul est écrit en C# (compilé à la volée) pour traiter des centaines de milliers de lignes en quelques secondes.
param(
  [string[]] $Sources = @('..\recherches\annonces-minimisees.csv'),
  # Prix jusqu'auquel la collecte est complète (au-delà, annonces seulement échantillonnées) ; 0 = collecte complète
  [int] $PlafondCollecte = 13000,
  [string] $Periode = 'du 23/10/2026 au 05/11/2026'
)
$ErrorActionPreference = 'Stop'
$ici = $PSScriptRoot
$prive = [IO.Path]::GetFullPath("$ici\..\recherches\outil-affaire")
$docs = [IO.Path]::GetFullPath("$ici\..\docs")
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

public class Annonce {
  public long Id; public double Prix; public string Marque, Modele, Carburant, Boite, Vendeur, Type, Titre, Date;
  public int Annee; public double Km; public double Puissance; // 0 = inconnue
}

public static class Affaire {
  static readonly CultureInfo CI = CultureInfo.InvariantCulture;
  public static int AnneeRef = DateTime.Now.Year;
  // Carburants regroupés ; Diesel sert de référence
  public static readonly string[] Carbus = { "Essence", "Hybride", "Hybride rechargeable", "Électrique", "GPL / GNV", "Autre" };
  public const int P = 6 + 6; // constante, âge, km, log(puissance), boîte auto, vendeur pro + 6 carburants
  public const double Lambda = 1.0; // régularisation (ridge) : stabilise les petits modèles

  // ---------- lecture du CSV (champs entre guillemets, séparateur ;) ----------
  static List<string> Champs(string l) {
    var r = new List<string>(); var sb = new StringBuilder(); bool q = false;
    for (int i = 0; i < l.Length; i++) {
      char c = l[i];
      if (q) { if (c == '"') { if (i + 1 < l.Length && l[i + 1] == '"') { sb.Append('"'); i++; } else q = false; } else sb.Append(c); }
      else if (c == '"') q = true;
      else if (c == ';') { r.Add(sb.ToString()); sb.Clear(); }
      else sb.Append(c);
    }
    r.Add(sb.ToString()); return r;
  }
  public static string Carbu(string s) {
    s = (s ?? "").ToLowerInvariant();
    if (s.Contains("diesel")) return "Diesel";
    if (s.Contains("rechargeable")) return "Hybride rechargeable";
    if (s.Contains("hybride")) return "Hybride";
    if (s.Contains("lectrique")) return "Électrique";
    if (s.Contains("essence")) return "Essence";
    if (s.Contains("gpl") || s.Contains("gnv") || s.Contains("gaz")) return "GPL / GNV";
    return "Autre";
  }
  // Type de carrosserie (champ « type » de leboncoin, saisi par le vendeur) regroupé en catégories simples
  public static string TypeCarrosserie(string s) {
    s = (s ?? "").ToLowerInvariant();
    if (s.Contains("citadine")) return "Citadine";
    if (s.Contains("suv") || s.Contains("4x4") || s.Contains("crossover") || s.Contains("pick")) return "SUV / 4x4";
    if (s.Contains("break")) return "Break";
    if (s.Contains("monospace") || s.Contains("minibus") || s.Contains("van")) return "Monospace";
    if (s.Contains("société") || s.Contains("commerciale") || s.Contains("utilitaire")) return "Utilitaire";
    if (s.Contains("coupé") || s.Contains("cabriolet")) return "Coupé / cabriolet";
    if (s.Contains("berline")) return "Berline";
    return "";
  }
  static double Nombre(string s) { var d = new string((s ?? "").Where(char.IsDigit).ToArray()); return d.Length == 0 || d.Length > 9 ? 0 : double.Parse(d, CI); }

  public static int[] Stats = new int[4]; // lues, gardées, rejetées, doublons
  public static List<Annonce> Lire(string[] fichiers) {
    var res = new List<Annonce>(); var vus = new HashSet<long>();
    foreach (var f in fichiers) {
      if (!File.Exists(f)) continue;
      using (var fs = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
      using (var r = new StreamReader(fs, Encoding.UTF8)) {
        var tete = Champs(r.ReadLine()); var ix = new Dictionary<string, int>();
        for (int i = 0; i < tete.Count; i++) ix[tete[i]] = i;
        string l;
        while ((l = r.ReadLine()) != null) {
          if (l.Length == 0) continue;
          Stats[0]++;
          var c = Champs(l); if (c.Count < tete.Count) { Stats[2]++; continue; }
          long id; if (!long.TryParse(c[ix["id"]], out id)) { Stats[2]++; continue; }
          if (!vus.Add(id)) { Stats[3]++; continue; }
          var a = new Annonce {
            Id = id, Titre = c[ix["titre"]], Date = ix.ContainsKey("date") ? c[ix["date"]] : "", Prix = Nombre(c[ix["prix"]]), Marque = c[ix["marque"]].Trim(), Modele = c[ix["modele"]].Trim(),
            Annee = (int)Nombre(c[ix["annee"]]), Km = Nombre(c[ix["km"]]), Carburant = Carbu(c[ix["carburant"]]),
            Boite = c[ix["boite"]].StartsWith("Auto", StringComparison.OrdinalIgnoreCase) ? "Automatique" : (c[ix["boite"]].Length > 0 ? "Manuelle" : ""),
            Puissance = Nombre(c[ix["puissance_din"]]), Vendeur = c[ix["vendeur"]] == "Pro" ? "Pro" : "Particulier", Type = TypeCarrosserie(ix.ContainsKey("type") ? c[ix["type"]] : "")
          };
          // Nettoyage : prix symboliques, valeurs impossibles, champs indispensables manquants
          if (a.Prix < 300 || a.Prix > 400000 || a.Annee < 1950 || a.Annee > AnneeRef + 1 || a.Km > 800000 || a.Marque.Length == 0 || a.Boite.Length == 0) { Stats[2]++; continue; }
          if (a.Puissance < 30 || a.Puissance > 1000) a.Puissance = 0;
          res.Add(a); Stats[1]++;
        }
      }
    }
    return res;
  }

  public static void EcrireCsv(List<Annonce> L, string f) {
    using (var w = new StreamWriter(f, false, new UTF8Encoding(true))) {
      w.WriteLine("id;prix;marque;modele;annee;km;carburant;boite;puissance_din;vendeur");
      foreach (var a in L) w.WriteLine(string.Join(";", a.Id, a.Prix.ToString(CI), a.Marque, a.Modele, a.Annee, a.Km.ToString(CI), a.Carburant, a.Boite, a.Puissance > 0 ? a.Puissance.ToString(CI) : "", a.Vendeur));
    }
  }

  // ---------- modèle de prix ----------
  public class Modele { public int N; public double[] B; public double Sigma, PMed; public double[] BK; public double SigmaK; public double KmMed, AgeMed;
    // Cote : forme de la courbe prix / km (par paliers) commune aux années du modèle, corrections (puissance, boîte,
    // vendeur, carburant), puis niveau propre à chaque année : année -> [n, niveau, sigma, kmMin, kmMax]
    public double[] Forme; public double SigmaCote; public double[] Tendance; // niveau ≈ Tendance[0] + Tendance[1]·âge
    public SortedDictionary<int, double[]> Annees = new SortedDictionary<int, double[]>();
    // Écart propre à chaque carburant pour une année (en log, rapproché de 0 s'il y a peu d'annonces) : année -> carburant -> [n, écart]
    public SortedDictionary<int, Dictionary<string, double[]>> CarbuAnnee = new SortedDictionary<int, Dictionary<string, double[]>>();
    // Prix médians observés par année et tranche de 20 000 km (au moins 5 annonces) : année -> [[tranche, médiane, n], …]
    public SortedDictionary<int, List<double[]>> Points = new SortedDictionary<int, List<double[]>>(); public int AgeMin, AgeMax; public double KmMin, KmMax; public Dictionary<string, int> Carbus = new Dictionary<string, int>(); public double PartAuto; public Dictionary<string, int> Types = new Dictionary<string, int>(); }

  static double Med(List<double> v) { if (v.Count == 0) return 0; v.Sort(); int m = v.Count / 2; return v.Count % 2 == 1 ? v[m] : (v[m - 1] + v[m]) / 2; }
  static double Quant(List<double> v, double q) { v.Sort(); return v[(int)Math.Min(v.Count - 1, Math.Floor(q * v.Count))]; }

  public static double[] X(Annonce a, double pMed) {
    var x = new double[P];
    x[0] = 1; x[1] = Math.Max(0, AnneeRef - a.Annee); x[2] = a.Km / 10000.0; x[3] = Math.Log(a.Puissance > 0 ? a.Puissance : pMed);
    x[4] = a.Boite == "Automatique" ? 1 : 0; x[5] = a.Vendeur == "Pro" ? 1 : 0;
    int k = Array.IndexOf(Carbus, a.Carburant); if (k >= 0) x[6 + k] = 1;
    return x;
  }

  static double[] Resoudre(double[,] A, double[] y) {
    int p = y.Length; var M = new double[p, p + 1];
    for (int i = 0; i < p; i++) { for (int j = 0; j < p; j++) M[i, j] = A[i, j]; M[i, p] = y[i]; }
    for (int c = 0; c < p; c++) {
      int m = c; for (int r = c + 1; r < p; r++) if (Math.Abs(M[r, c]) > Math.Abs(M[m, c])) m = r;
      if (Math.Abs(M[m, c]) < 1e-12) return null;
      for (int j = 0; j <= p; j++) { var t = M[c, j]; M[c, j] = M[m, j]; M[m, j] = t; }
      for (int r = 0; r < p; r++) if (r != c) { var f = M[r, c] / M[c, c]; for (int j = c; j <= p; j++) M[r, j] -= f * M[c, j]; }
    }
    var b = new double[p]; for (int i = 0; i < p; i++) b[i] = M[i, p] / M[i, i]; return b;
  }

  static double[] Ajuster(List<Annonce> L, double pMed, Func<Annonce, bool> garder) {
    var A = new double[P, P]; var y = new double[P]; int n = 0;
    // Moyennes pour centrer les variables : la régularisation pénalise alors les écarts aux moyennes, pas le niveau
    foreach (var a in L) { if (!garder(a)) continue; var x = X(a, pMed); double ly = Math.Log(a.Prix); n++;
      for (int i = 0; i < P; i++) { y[i] += x[i] * ly; for (int j = 0; j < P; j++) A[i, j] += x[i] * x[j]; } }
    if (n < 10) return null;
    for (int i = 1; i < P; i++) A[i, i] += Lambda;
    return Resoudre(A, y);
  }
  public static double Predire(double[] b, Annonce a, double pMed) { var x = X(a, pMed); double s = 0; for (int i = 0; i < P; i++) s += b[i] * x[i]; return s; }

  // Ajuste un groupe : 1er passage, retrait des annonces aberrantes (> 2,5 écarts-types), 2e passage
  public static Modele Groupe(List<Annonce> L, bool cellules = false) {
    var pm = Med(L.Where(a => a.Puissance > 0).Select(a => a.Puissance).ToList()); if (pm == 0) pm = 110;
    var b = Ajuster(L, pm, a => true); if (b == null) return null;
    var res = L.Select(a => Math.Log(a.Prix) - Predire(b, a, pm)).ToList();
    var s = Math.Sqrt(res.Sum(e => e * e) / Math.Max(1, L.Count - P));
    var bons = new HashSet<Annonce>(); for (int i = 0; i < L.Count; i++) if (Math.Abs(res[i]) <= 2.5 * s) bons.Add(L[i]);
    var b2 = Ajuster(L, pm, a => bons.Contains(a)); if (b2 == null) return null;
    var r2 = bons.Select(a => Math.Log(a.Prix) - Predire(b2, a, pm)).ToList();
    var ages = bons.Select(a => (double)Math.Max(0, AnneeRef - a.Annee)).ToList(); var kms = bons.Select(a => a.Km).ToList();
    var m = new Modele { N = L.Count, B = b2, Sigma = Math.Sqrt(r2.Sum(e => e * e) / Math.Max(1, bons.Count - P)), PMed = pm,
      AgeMin = (int)Quant(ages, 0.02), AgeMax = (int)Quant(ages, 0.98), KmMin = Quant(kms, 0.02), KmMax = Quant(kms, 0.98),
      PartAuto = L.Count(a => a.Boite == "Automatique") / (double)L.Count };
    foreach (var g in L.GroupBy(a => a.Carburant)) m.Carbus[g.Key] = g.Count();
    foreach (var g in L.Where(a => a.Type.Length > 0).GroupBy(a => a.Type)) m.Types[g.Key] = g.Count();
    m.KmMed = Med(kms.ToList()); m.AgeMed = Med(ages.ToList()); // valeurs typiques quand l'utilisateur ne les précise pas
    // Modèle simplifié « kilométrage seul » : log(prix) = c0 + c1·km + c2·km² (km en dizaines de milliers)
    m.BK = AjusterKm(bons); if (m.BK == null) return null;
    var rk = bons.Select(a => Math.Log(a.Prix) - PredireKm(m.BK, a.Km)).ToList();
    m.SigmaK = Math.Sqrt(rk.Sum(e => e * e) / Math.Max(1, bons.Count - 3));
    if (cellules) Cote(bons.ToList(), m);
    return m;
  }

  // ---------- cote par année ----------
  // Pour un modèle : log(prix) = niveau(année) + f(km) + corrections, où f est une courbe par paliers
  // (cassures à 50, 100, 150, 200 et 250 000 km) commune aux années du modèle. La forme et les corrections sont
  // estimées « à l'intérieur de chaque année » (effets fixes), puis chaque année reçoit son niveau, rapproché de la
  // tendance du modèle selon l'âge quand elle a peu d'annonces.
  public const int MinAnnee = 20; const double LambdaPalier = 30, KNiveau = 5, LambdaForme = 150, KCarbu = 10;
  static readonly double[] Noeuds = { 5, 10, 15, 20, 25 }; // en dizaines de milliers de km
  public const int Q = 6 + 9;                                 // 6 termes de forme + 9 corrections (variables 3..11)
  static double[] Zc(Annonce a, double pMed) {
    var z = new double[Q]; double k = a.Km / 10000.0; z[0] = k;
    for (int i = 0; i < Noeuds.Length; i++) z[1 + i] = Math.Max(0, k - Noeuds[i]);
    var x = X(a, pMed); for (int j = 3; j < P; j++) z[6 + j - 3] = x[j];
    return z;
  }
  static void Cote(List<Annonce> bons, Modele m) {
    var parAnnee = bons.GroupBy(a => a.Annee).ToDictionary(g => g.Key, g => g.ToList());
    var A = new double[Q, Q]; var y = new double[Q]; int n = 0;
    foreach (var g in parAnnee.Values) {
      if (g.Count < 2) continue;
      var zs = g.Select(a => Zc(a, m.PMed)).ToList(); var ly = g.Select(a => Math.Log(a.Prix)).ToList();
      var zm = new double[Q]; for (int i = 0; i < Q; i++) zm[i] = zs.Average(z => z[i]); var lm = ly.Average();
      for (int r = 0; r < g.Count; r++) { n++; var dz = new double[Q]; for (int i = 0; i < Q; i++) dz[i] = zs[r][i] - zm[i]; var dl = ly[r] - lm;
        for (int i = 0; i < Q; i++) { y[i] += dz[i] * dl; for (int j = 0; j < Q; j++) A[i, j] += dz[i] * dz[j]; } }
    }
    if (n < 15) return;
    for (int i = 0; i < Q; i++) A[i, i] += (i >= 1 && i <= 5) ? LambdaPalier : 1.0; // paliers lissés, corrections légèrement régularisées
    var c = Resoudre(A, y); if (c == null) return;
    // Forme propre à chaque année : les 6 termes de la courbe sont réestimés sur l'année, tirés vers la forme du
    // modèle (d'autant plus que l'année a peu d'annonces) ; les corrections restent celles du modèle.
    var formes = new Dictionary<int, double[]>();
    foreach (var kv in parAnnee) {
      var f = new double[6]; Array.Copy(c, f, 6);
      if (kv.Value.Count >= 30) {
        var zs = kv.Value.Select(a => Zc(a, m.PMed)).ToList();
        var r = kv.Value.Select((a, ix) => { double s = Math.Log(a.Prix); for (int i = 6; i < Q; i++) s -= c[i] * zs[ix][i]; return s; }).ToList();
        var zm = new double[6]; for (int i = 0; i < 6; i++) zm[i] = zs.Average(z => z[i]); var rm = r.Average();
        var B6 = new double[6, 6]; var v6 = new double[6];
        for (int ix = 0; ix < r.Count; ix++) for (int i = 0; i < 6; i++) { var di = zs[ix][i] - zm[i]; v6[i] += di * (r[ix] - rm); for (int j = 0; j < 6; j++) B6[i, j] += di * (zs[ix][j] - zm[j]); }
        for (int i = 0; i < 6; i++) { B6[i, i] += LambdaForme; v6[i] += LambdaForme * c[i]; }
        var d = Resoudre(B6, v6); if (d != null) f = d;
      }
      formes[kv.Key] = f;
    }
    Func<int, Annonce, double> ajuste = (an, a) => { var z = Zc(a, m.PMed); var f = formes[an]; double s = 0; for (int i = 0; i < 6; i++) s += f[i] * z[i]; for (int i = 6; i < Q; i++) s += c[i] * z[i]; return s; };
    // Niveau brut de chaque année, dispersion, plage de km
    var brut = new Dictionary<int, double[]>(); var tous = new List<double>();
    foreach (var kv in parAnnee) {
      var res = kv.Value.Select(a => Math.Log(a.Prix) - ajuste(kv.Key, a)).ToList();
      var niv = res.Average(); var sd = res.Count > 1 ? Math.Sqrt(res.Sum(e => (e - niv) * (e - niv)) / (res.Count - 1)) : 0;
      foreach (var e in res) tous.Add(e - niv);
      brut[kv.Key] = new double[] { kv.Value.Count, niv, sd };
    }
    var sigM = Math.Sqrt(tous.Sum(e => e * e) / Math.Max(1, tous.Count - Q - brut.Count));
    // Tendance des niveaux selon l'âge (moindres carrés pondérés par le nombre d'annonces)
    double sw = 0, sa = 0, sl = 0, saa = 0, sal = 0;
    foreach (var kv in brut) { double w = kv.Value[0], ag = Math.Max(0, AnneeRef - kv.Key), l = kv.Value[1]; sw += w; sa += w * ag; sl += w * l; saa += w * ag * ag; sal += w * ag * l; }
    double pente = (sw * saa - sa * sa) > 1e-9 ? (sw * sal - sa * sl) / (sw * saa - sa * sa) : m.B[1];
    m.Tendance = new[] { (sl - pente * sa) / sw, pente };
    foreach (var kv in brut) {
      double nY = kv.Value[0], tend = m.Tendance[0] + m.Tendance[1] * Math.Max(0, AnneeRef - kv.Key);
      double niv = (nY * kv.Value[1] + KNiveau * tend) / (nY + KNiveau);
      double sig = Math.Sqrt((nY * kv.Value[2] * kv.Value[2] + 10 * sigM * sigM) / (nY + 10));
      var kms = parAnnee[kv.Key].Select(a => a.Km).ToList();
      // Composition moyenne de l'année (corrections 6..14 : puissance, boîte, vendeur, carburants) pour le cas « tous »
      var moy = new double[Q - 6]; foreach (var a in parAnnee[kv.Key]) { var z = Zc(a, m.PMed); for (int i = 6; i < Q; i++) moy[i - 6] += z[i] / nY; }
      m.Annees[kv.Key] = new[] { nY, niv, sig, nY >= 5 ? Quant(kms, 0.02) : m.KmMin, nY >= 5 ? Quant(kms, 0.98) : m.KmMax }.Concat(formes[kv.Key]).Concat(moy).Concat(new[] { Med(kms.ToList()) }).ToArray(); // [20] = km médian de l'année
      // Écart par carburant pour cette année, au-delà de l'écart moyen du modèle
      var dc = new Dictionary<string, double[]>();
      foreach (var gc in parAnnee[kv.Key].GroupBy(a => a.Carburant)) {
        var u = gc.Average(a => Math.Log(a.Prix) - ajuste(kv.Key, a) - niv); int nc = gc.Count();
        if (nc >= 5) dc[gc.Key] = new[] { nc, nc * u / (nc + KCarbu) };
      }
      if (dc.Count > 0) m.CarbuAnnee[kv.Key] = dc;
      var pts = new List<double[]>();
      foreach (var t in parAnnee[kv.Key].GroupBy(a => Math.Min(13, (int)(a.Km / 20000))).OrderBy(t => t.Key))
        if (t.Count() >= 5) pts.Add(new double[] { t.Key, Med(t.Select(a => a.Prix).ToList()), t.Count() });
      if (pts.Count > 0) m.Points[kv.Key] = pts;
    }
    m.Forme = c; m.SigmaCote = sigM;
  }
  public static double PredireCote(Modele m, Annonce a, out double sigma) {
    if (m.Forme == null) { sigma = m.Sigma; return Predire(m.B, a, m.PMed); }
    double[] c; double niv;
    var f = m.Forme;
    if (m.Annees.TryGetValue(a.Annee, out c)) { niv = c[1]; sigma = c[2]; f = c.Skip(5).Take(6).Concat(m.Forme.Skip(6)).ToArray(); }
    else { niv = m.Tendance[0] + m.Tendance[1] * Math.Max(0, AnneeRef - a.Annee); sigma = m.SigmaCote; }
    var z = Zc(a, m.PMed); double s = niv; for (int i = 0; i < Q; i++) s += f[i] * z[i];
    Dictionary<string, double[]> dc; double[] u;
    if (m.CarbuAnnee.TryGetValue(a.Annee, out dc) && dc.TryGetValue(a.Carburant, out u)) s += u[1];
    return s;
  }
  static double[] XK(double km) { var k = km / 10000.0; return new[] { 1, k, k * k / 10 }; }
  public static double PredireKm(double[] b, double km) { var x = XK(km); return b[0] * x[0] + b[1] * x[1] + b[2] * x[2]; }
  static double[] AjusterKm(IEnumerable<Annonce> L) {
    var A = new double[3, 3]; var y = new double[3]; int n = 0;
    foreach (var a in L) { var x = XK(a.Km); var ly = Math.Log(a.Prix); n++; for (int i = 0; i < 3; i++) { y[i] += x[i] * ly; for (int j = 0; j < 3; j++) A[i, j] += x[i] * x[j]; } }
    if (n < 10) return null;
    for (int i = 1; i < 3; i++) A[i, i] += 0.1;
    return Resoudre(A, y);
  }

  public const int MinModele = 30, MinMarque = 50;
  public static Dictionary<string, Modele> Tout(List<Annonce> L) {
    var r = new Dictionary<string, Modele>();
    var g = Groupe(L); if (g != null) r["*"] = g;
    foreach (var m in L.GroupBy(a => a.Marque)) if (m.Count() >= MinMarque) { var x = Groupe(m.ToList()); if (x != null) r[m.Key + "|*"] = x; }
    foreach (var m in L.Where(a => a.Modele.Length > 0 && a.Modele != "Autres").GroupBy(a => a.Marque + "|" + a.Modele)) if (m.Count() >= MinModele) { var x = Groupe(m.ToList(), true); if (x != null) r[m.Key] = x; }
    return r;
  }
  public static Modele Choisir(Dictionary<string, Modele> M, Annonce a) {
    Modele m;
    if (M.TryGetValue(a.Marque + "|" + a.Modele, out m)) return m;
    if (M.TryGetValue(a.Marque + "|*", out m)) return m;
    return M["*"];
  }

  // ---------- meilleures annonces par modèle, année et carburant ----------
  // Annonce en « bonne affaire » : prix entre le 5e et le 25e centile de la cote de voitures équivalentes
  // (pas les prix anormalement bas, souvent suspects), titre sans mention de problème. Les 3 plus en dessous de la cote.
  static readonly System.Text.RegularExpressions.Regex Probleme = new System.Text.RegularExpressions.Regex(
    "accident|sinistr|dans l.?[ée]tat|pour pi[eè]ces|et pi[eè]ces|\\blot de\\b|[ée]change|[ée]pave|\\bhs\\b|en panne|panne moteur|ne d[ée]marre|non roulant|moteur (cass|mort|bloqu)|joint de culasse|bo[iî]te (cass|hs)|export|marchand|professionnel uniquement|grêl|sans ct|sans contr[ôo]le",
    System.Text.RegularExpressions.RegexOptions.IgnoreCase);
  public static string MeilleuresAffaires(List<Annonce> L, Dictionary<string, Modele> M, int minModele, int nMax) {
    var sb = new StringBuilder("{"); bool premier = true;
    foreach (var gm in L.Where(a => a.Modele != "Autres").GroupBy(a => a.Marque + "|" + a.Modele).OrderBy(g => g.Key, StringComparer.Ordinal)) {
      Modele m; if (!M.TryGetValue(gm.Key, out m) || m.Forme == null || m.N < minModele) continue;
      var parAnnee = new SortedDictionary<int, Dictionary<string, List<string>>>();
      foreach (var a in gm) {
        double[] c; if (!m.Annees.TryGetValue(a.Annee, out c) || c[0] < 40) continue;
        if (Probleme.IsMatch(a.Titre ?? "")) continue;
        double s; var e = Math.Log(a.Prix) - PredireCote(m, a, out s);
        if (e > -0.674 * s || e < -1.645 * s) continue;                        // seulement la zone « bonne affaire »
        Dictionary<string, List<string>> d; if (!parAnnee.TryGetValue(a.Annee, out d)) parAnnee[a.Annee] = d = new Dictionary<string, List<string>>();
        List<string> l; if (!d.TryGetValue(a.Carburant, out l)) d[a.Carburant] = l = new List<string>();
        l.Add(string.Format(CI, "{0:0.0000}|[{1},{2},{3},{4}]", e, a.Id, a.Prix, a.Km, Math.Round((Math.Exp(e) - 1) * 100)));
      }
      if (parAnnee.Count == 0) continue;
      if (!premier) sb.Append(","); premier = false;
      sb.Append("\n").Append(J(gm.Key)).Append(":{").Append(string.Join(",", parAnnee.Select(y => "\"" + y.Key + "\":{" + string.Join(",", y.Value.Select(f =>
        J(f.Key) + ":[" + string.Join(",", f.Value.OrderBy(x => double.Parse(x.Substring(0, x.IndexOf('|')), CI)).Take(nMax).Select(x => x.Substring(x.IndexOf('|') + 1))) + "]")) + "}"))).Append("}");
    }
    return sb.Append("\n}").ToString();
  }

  // Précision : modèles ajustés sur 80 % des annonces, testés sur les 20 % restantes (choisies par l'identifiant)
  public static string Evaluer(List<Annonce> L) {
    var app = L.Where(a => a.Id % 5 != 0).ToList(); var test = L.Where(a => a.Id % 5 == 0).ToList();
    var M = Tout(app); var ecarts = new List<double>(); var ecartsK = new List<double>(); var ecartsC = new List<double>();
    int dans = 0, dansK = 0, dansC = 0, total = 0, parCote = 0; double se = 0, seK = 0, seC = 0, st = 0, moy = test.Average(a => Math.Log(a.Prix));
    foreach (var a in test) { var m = Choisir(M, a); var lp = Predire(m.B, a, m.PMed); var e = Math.Log(a.Prix) - lp; var lk = PredireKm(m.BK, a.Km); var ek = Math.Log(a.Prix) - lk;
      double sc; var lc = PredireCote(m, a, out sc); var ec = Math.Log(a.Prix) - lc; if (m.Annees.ContainsKey(a.Annee) && m.Annees[a.Annee][0] >= MinAnnee) parCote++;
      ecarts.Add(Math.Abs(Math.Exp(lp) - a.Prix) / a.Prix); ecartsK.Add(Math.Abs(Math.Exp(lk) - a.Prix) / a.Prix); ecartsC.Add(Math.Abs(Math.Exp(lc) - a.Prix) / a.Prix); total++;
      if (Math.Abs(e) <= m.Sigma) dans++; if (Math.Abs(ek) <= m.SigmaK) dansK++; if (Math.Abs(ec) <= sc) dansC++;
      se += e * e; seK += ek * ek; seC += ec * ec; st += Math.Pow(Math.Log(a.Prix) - moy, 2); }
    return string.Format(CI, "{{\"test\": {0}, \"erreurMediane\": {1:0.000}, \"r2\": {2:0.000}, \"dansFourchette\": {3:0.000}, \"km\": {{\"erreurMediane\": {4:0.000}, \"r2\": {5:0.000}, \"dansFourchette\": {6:0.000}}}, \"cote\": {{\"erreurMediane\": {7:0.000}, \"r2\": {8:0.000}, \"dansFourchette\": {9:0.000}, \"couverture\": {10:0.000}}}}}",
      total, Med(ecarts), 1 - se / st, dans / (double)total, Med(ecartsK), 1 - seK / st, dansK / (double)total, Med(ecartsC), 1 - seC / st, dansC / (double)total, parCote / (double)total);
  }

  // Kilométrage annuel typique : médiane de km / âge pour les voitures de 3 à 20 ans
  public static double KmParAn(List<Annonce> L) {
    return Med(L.Where(a => AnneeRef - a.Annee >= 3 && AnneeRef - a.Annee <= 20).Select(a => a.Km / (AnneeRef - a.Annee)).ToList());
  }

  // ---------- nuage de points (usage local uniquement : contient les annonces une par une, sans identifiant) ----------
  public static void EcrirePoints(List<Annonce> L, string f) {
    var modeles = L.Select(a => a.Marque + "|" + a.Modele).Distinct().OrderBy(s => s, StringComparer.Ordinal).ToList();
    var ix = new Dictionary<string, int>(); for (int i = 0; i < modeles.Count; i++) ix[modeles[i]] = i;
    var carbus = new List<string> { "Diesel" }; carbus.AddRange(Carbus);
    var sb = new StringBuilder("/* Annonces une par une (modèle, année, km, prix, carburant, boîte, vendeur) pour le nuage de points. Usage local : ne pas publier. */\nwindow.ANNONCES_POINTS = {");
    sb.Append("\"modeles\": [").Append(string.Join(",", modeles.Select(J))).Append("],\n");
    Action<string, Func<Annonce, string>> col = (nom, v) => sb.Append("\"").Append(nom).Append("\": [").Append(string.Join(",", L.Select(v))).Append("],\n");
    col("mm", a => ix[a.Marque + "|" + a.Modele].ToString());
    col("an", a => a.Annee.ToString());
    col("km", a => ((long)Math.Round(a.Km)).ToString());
    col("px", a => ((long)Math.Round(a.Prix)).ToString());
    col("cb", a => carbus.IndexOf(a.Carburant).ToString());
    col("bt", a => a.Boite == "Automatique" ? "1" : "0");
    col("vd", a => a.Vendeur == "Pro" ? "1" : "0");
    sb.Append("\"n\": ").Append(L.Count).Append("};");
    File.WriteAllText(f, sb.ToString(), new UTF8Encoding(false));
  }

  // ---------- export JSON ----------
  static string J(string s) { return "\"" + s.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\""; }
  static string D(double v) { return v.ToString("0.#####", CI); }
  public static string Json(Dictionary<string, Modele> M, int nTotal, string eval) {
    var sb = new StringBuilder();
    sb.Append("{\"anneeRef\": ").Append(AnneeRef).Append(", \"n\": ").Append(nTotal).Append(", \"evaluation\": ").Append(eval);
    sb.Append(", \"carburants\": [\"Diesel\"").Append(string.Concat(Carbus.Select(c => ", " + J(c)))).Append("], \"groupes\": {");
    bool first = true;
    foreach (var kv in M.OrderBy(k => k.Key, StringComparer.Ordinal)) {
      var m = kv.Value; if (!first) sb.Append(","); first = false;
      sb.Append("\n").Append(J(kv.Key)).Append(": {\"n\": ").Append(m.N).Append(", \"b\": [").Append(string.Join(",", m.B.Select(D))).Append("]")
        .Append(", \"sigma\": ").Append(D(m.Sigma)).Append(", \"pMed\": ").Append(D(m.PMed)).Append(", \"kmMed\": ").Append(D(m.KmMed)).Append(", \"ageMed\": ").Append(D(m.AgeMed))
        .Append(", \"bk\": [").Append(string.Join(",", m.BK.Select(D))).Append("], \"sigmaK\": ").Append(D(m.SigmaK))
        .Append(", \"age\": [").Append(m.AgeMin).Append(",").Append(m.AgeMax).Append("], \"km\": [").Append(D(m.KmMin)).Append(",").Append(D(m.KmMax)).Append("]")
        .Append(m.Forme == null ? "" : ", \"forme\": [" + string.Join(",", m.Forme.Select(D)) + "], \"sigmaCote\": " + D(m.SigmaCote) + ", \"tendance\": [" + string.Join(",", m.Tendance.Select(D)) + "]")
        .Append(", \"annees\": {").Append(string.Join(",", m.Annees.Select(c => "\"" + c.Key + "\":[" + string.Join(",", c.Value.Select(v => v.ToString("0.####", CI))) + "]"))).Append("}")
        .Append(", \"carbuAnnee\": {").Append(string.Join(",", m.CarbuAnnee.Select(c => "\"" + c.Key + "\":{" + string.Join(",", c.Value.Select(v => J(v.Key) + ":[" + v.Value[0] + "," + D(v.Value[1]) + "]")) + "}"))).Append("}")
        .Append(", \"points\": {").Append(string.Join(",", m.Points.Select(c => "\"" + c.Key + "\":[" + string.Join(",", c.Value.Select(t => "[" + t[0] + "," + t[1].ToString("0", CI) + "," + t[2] + "]")) + "]"))).Append("}")
        .Append(", \"types\": {").Append(string.Join(",", m.Types.OrderByDescending(c => c.Value).Select(c => J(c.Key) + ":" + c.Value))).Append("}")
        .Append(", \"auto\": ").Append(D(m.PartAuto)).Append(", \"carbus\": {").Append(string.Join(",", m.Carbus.OrderByDescending(c => c.Value).Select(c => J(c.Key) + ":" + c.Value))).Append("}}");
    }
    return sb.Append("\n}}").ToString();
  }
}
'@

$sources = $Sources | ForEach-Object { [IO.Path]::GetFullPath((Join-Path $ici $_)) }
$t = [Diagnostics.Stopwatch]::StartNew()
$L = [Affaire]::Lire([string[]]$sources)
$s = [Affaire]::Stats
"Lignes lues : $($s[0]) · gardées : $($s[1]) · rejetées (prix symbolique, valeurs impossibles…) : $($s[2]) · doublons : $($s[3])"
[Affaire]::EcrireCsv($L, "$prive\donnees-utiles.csv")
"donnees-utiles.csv écrit ($([math]::Round((Get-Item "$prive\donnees-utiles.csv").Length / 1MB, 1)) Mo, privé)"

$eval = [Affaire]::Evaluer($L)
"Précision (sur 20 % d'annonces mises de côté) : $eval"
$M = [Affaire]::Tout($L)
"Groupes ajustés : $($M.Count) (modèles, marques et un modèle global)"
$json = [Affaire]::Json($M, $L.Count, $eval)
$json = $json.Substring(0, 1) + "`"plafondCollecte`": $PlafondCollecte, `"kmParAn`": $([math]::Round([Affaire]::KmParAn($L))), `"periode`": `"$Periode`", " + $json.Substring(1)
[IO.File]::WriteAllText("$docs\modele-prix.js", "/* Modèle de prix des voitures d'occasion (coefficients uniquement, aucune annonce). Généré le $(Get-Date -Format 'dd/MM/yyyy HH:mm') par scripts/construire_modele_prix.ps1. */`nwindow.MODELE_PRIX = $json;", (New-Object Text.UTF8Encoding($false)))
"docs/modele-prix.js écrit ($([math]::Round((Get-Item "$docs\modele-prix.js").Length / 1KB)) Ko) en $([math]::Round($t.Elapsed.TotalSeconds)) s"