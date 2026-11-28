"""Rappels officiels de voitures (RappelConso, DGCCRF), rattachés aux modèles du site.

Source, sans clé d'API : jeu « RappelConso V2 - Rappels de produits » sur data.economie.gouv.fr
(https://data.economie.gouv.fr/explore/dataset/rappelconso-v2-gtin-espaces/), Licence Ouverte 2.0,
mis à jour chaque jour. On garde la sous-catégorie « automobiles, motos, scooters ».

Pour chaque rappel : marque, modèles concernés (texte libre de la fiche), années de fabrication
(tirées des dates indiquées dans la fiche), motif, risque, lien vers la fiche officielle.
Les identifiants de véhicules (numéros VIN) présents dans les fiches ne sont pas recopiés.

Le rattachement aux modèles du site (docs/modele-prix.js) se fait par la marque, puis par le nom
du modèle cherché dans le texte de la fiche (les noms plus longs d'abord : « C3 Aircross » avant « C3 »).

Écrit docs/data/rappels.js (window.RAPPELS), lu par le site.
Utilisation : python scripts/extraction_rappels.py
"""

import json
import re
import unicodedata
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
SORTIE = RACINE / "docs" / "data" / "rappels.js"
JEU = "https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/rappelconso-v2-gtin-espaces"
CHAMPS = ["numero_fiche", "date_publication", "marque_produit", "modeles_ou_references", "identification_produits",
          "motif_rappel", "risques_encourus", "lien_vers_la_fiche_rappel"]
# Marques écrites autrement dans RappelConso que dans les annonces
MARQUES = {"mercedes benz": "mercedes", "mercedes-benz": "mercedes", "vw": "volkswagen", "ds automobiles": "ds",
           "land-rover": "land rover", "alfa-romeo": "alfa romeo", "mini cooper": "mini"}


def sans_accents(texte):
    texte = unicodedata.normalize("NFD", texte or "")
    return "".join(c for c in texte if unicodedata.category(c) != "Mn").lower()


def norme(texte):
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9]+", " ", sans_accents(texte))).strip()


def modeles_du_site():
    """Clés « Marque|Modèle » du modèle de prix, regroupées par marque normalisée."""
    texte = (RACINE / "docs" / "modele-prix.js").read_text(encoding="utf-8")
    donnees = json.loads(texte.split("window.MODELE_PRIX = ", 1)[1].rstrip().rstrip(";"))
    par_marque = {}
    for cle in donnees["groupes"]:
        if "|" not in cle or cle.endswith("|*"):
            continue
        marque, modele = cle.split("|", 1)
        if modele == "Autres":
            continue
        par_marque.setdefault(norme(marque), []).append((norme(modele.replace("Serie", "Série")), cle))
    for liste in par_marque.values():
        liste.sort(key=lambda m: -len(m[0]))  # noms longs d'abord
    return par_marque


def annees_fabrication(identification):
    """Années min et max des dates (jj.mm.aaaa, jj/mm/aaaa ou aaaa-mm-jj) citées dans la fiche."""
    texte = " ".join(identification or [])
    annees = [int(a) for a in re.findall(r"\b\d{1,2}[./-]\d{1,2}[./-]((?:19|20)\d\d)\b", texte)]
    annees += [int(a) for a in re.findall(r"\b((?:19|20)\d\d)-\d\d-\d\d\b", texte)]
    annees = [a for a in annees if 1980 <= a <= date.today().year + 1]
    return [min(annees), max(annees)] if annees else None


def rattacher(rappel, par_marque):
    marque = norme(rappel["marque_produit"])
    marque = MARQUES.get(marque, marque)
    candidats = par_marque.get(marque)
    if not candidats:
        return []
    texte = " " + norme(rappel["modeles_ou_references"]) + " "
    cles = []
    for nom, cle in candidats:
        motif = " " + nom + " "
        if motif in texte:
            cles.append(cle)
            texte = texte.replace(motif, " # ")  # le nom trouvé n'est plus disponible pour un nom plus court
    return cles


def main():
    params = {"where": 'sous_categorie_produit="automobiles, motos, scooters"', "select": ",".join(CHAMPS)}
    url = f"{JEU}/exports/json?" + urllib.parse.urlencode(params)
    with urllib.request.urlopen(url, timeout=300) as reponse:
        fiches = json.load(reponse)

    par_marque = modeles_du_site()
    rappels, par_modele = [], {}
    for f in sorted(fiches, key=lambda f: f["date_publication"] or "", reverse=True):
        cles = rattacher(f, par_marque)
        if not cles:
            continue
        rappels.append({
            "fiche": f["numero_fiche"],
            "date": (f["date_publication"] or "")[:10],
            "modeles": (f["modeles_ou_references"] or "").strip()[:160],
            "fabrication": annees_fabrication(f["identification_produits"]),
            "motif": (f["motif_rappel"] or "").strip()[:400],
            "risque": (f["risques_encourus"] or "").strip()[:120],
            "lien": f["lien_vers_la_fiche_rappel"],
        })
        for cle in cles:
            par_modele.setdefault(cle, []).append(len(rappels) - 1)

    sortie = {
        "source": "RappelConso (DGCCRF), jeu « RappelConso V2 - Rappels de produits », sous-catégorie « automobiles, motos, scooters »",
        "jeu_de_donnees": "https://data.economie.gouv.fr/explore/dataset/rappelconso-v2-gtin-espaces/",
        "licence": "Licence Ouverte 2.0",
        "mise_a_jour": date.today().isoformat(),
        "fiches_lues": len(fiches),
        "rappels": rappels,
        "par_modele": dict(sorted(par_modele.items())),
    }
    texte = json.dumps(sortie, ensure_ascii=False, indent=1)
    SORTIE.write_text("/* Rappels officiels de voitures rattachés aux modèles du site (scripts/extraction_rappels.py). */\nwindow.RAPPELS = " + texte + ";\n", encoding="utf-8")
    print(f"{len(fiches)} fiches lues, {len(rappels)} rattachées à {len(par_modele)} modèles -> {SORTIE}")


if __name__ == "__main__":
    main()
