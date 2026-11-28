"""Coût d'usage des modèles : consommation officielle (ADEME) et prix des carburants (DGCCRF).

Sources, sans clé d'API, Licence Ouverte 2.0 :
- ADEME, « Car Labelling » (https://data.ademe.fr/datasets/ademe-car-labelling) : consommation mixte
  officielle (WLTP, L/100 km) des versions de voitures neuves vendues en France (catalogue actuel).
- DGCCRF, « Prix des carburants en France - Flux instantané - v2 » (data.economie.gouv.fr) : prix affichés
  par environ 10 000 stations ; on garde la moyenne nationale par carburant.

Pour chaque modèle du site (docs/modele-prix.js) et chaque carburant, consommation médiane des versions
du catalogue ADEME portant ce nom de modèle. Les modèles qui ne sont plus vendus neufs n'y figurent pas :
le site l'indique au lieu d'inventer une consommation. Les voitures électriques ne sont pas chiffrées
(pas de prix public moyen de la recharge dans ces sources).

Écrit docs/data/couts.js (window.COUTS), lu par le site.
Utilisation : python scripts/extraction_couts.py
"""

import json
import re
import statistics
import unicodedata
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
SORTIE = RACINE / "docs" / "data" / "couts.js"
ADEME = "https://data.ademe.fr/data-fair/api/v1/datasets/ademe-car-labelling/lines"
CARBURANTS = "https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/prix-des-carburants-en-france-flux-instantane-v2/records"
# Énergie ADEME -> carburant des annonces ; carburant des annonces -> carburant à la pompe
ENERGIES = {"ESSENCE": "Essence", "GAZOLE": "Diesel", "ESS+ELEC HNR": "Hybride", "GAZ+ELEC HNR": "Hybride",
            "ELEC+ESSENC HR": "Hybride rechargeable", "ELEC+GAZOLE HR": "Hybride rechargeable"}
POMPE = {"Essence": "e10", "Diesel": "gazole", "Hybride": "e10", "Hybride rechargeable": "e10"}
MARQUES = {"mercedes benz": "mercedes", "land rover": "land rover", "ds": "ds", "alfa romeo": "alfa romeo"}


def sans_accents(texte):
    texte = unicodedata.normalize("NFD", texte or "")
    return "".join(c for c in texte if unicodedata.category(c) != "Mn").lower()


def norme(texte):
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9]+", " ", sans_accents(texte))).strip()


def lire_json(url):
    with urllib.request.urlopen(url, timeout=300) as reponse:
        return json.load(reponse)


def modeles_du_site():
    texte = (RACINE / "docs" / "modele-prix.js").read_text(encoding="utf-8")
    donnees = json.loads(texte.split("window.MODELE_PRIX = ", 1)[1].rstrip().rstrip(";"))
    par_marque = {}
    for cle in donnees["groupes"]:
        if "|" not in cle or cle.endswith("|*") or cle.endswith("|Autres"):
            continue
        marque, modele = cle.split("|", 1)
        par_marque.setdefault(norme(marque), []).append((norme(modele), cle))
    for liste in par_marque.values():
        liste.sort(key=lambda m: -len(m[0]))
    return par_marque


def rattacher(marque, modele, par_marque):
    """Modèle du site correspondant à une ligne ADEME : nom identique, sinon nom du site suivi d'une variante."""
    m = norme(marque)
    candidats = par_marque.get(MARQUES.get(m, m))
    if not candidats:
        return None
    nom = norme(modele)
    for n, cle in candidats:
        if nom == n:
            return cle
    for n, cle in candidats:  # « 208 GT » -> 208, mais pas « 2008 » -> 208 (séparateur exigé)
        if nom.startswith(n + " "):
            return cle
    return None


def main():
    par_marque = modeles_du_site()

    # Consommation ADEME
    champs = "Marque,Modèle,Energie,Conso_vitesse_mixte_Min,Conso_vitesse_mixte_Max"
    url = ADEME + "?" + urllib.parse.urlencode({"size": 10000, "select": champs})
    lignes = []
    while url:
        page = lire_json(url)
        lignes += page["results"]
        url = page.get("next")
    conso = {}
    for l in lignes:
        carb = ENERGIES.get(l.get("Energie"))
        bas, haut = l.get("Conso_vitesse_mixte_Min"), l.get("Conso_vitesse_mixte_Max")
        cle = rattacher(l.get("Marque"), l.get("Modèle"), par_marque)
        if not carb or not cle or not bas:
            continue
        conso.setdefault(cle, {}).setdefault(carb, []).append((bas + (haut or bas)) / 2)
    conso = {cle: {c: round(statistics.median(v), 1) for c, v in sorted(d.items())} for cle, d in sorted(conso.items())}

    # Prix moyens des carburants (toutes stations)
    params = {"select": "avg(gazole_prix) as gazole, avg(e10_prix) as e10, avg(sp95_prix) as sp95, avg(sp98_prix) as sp98, max(gazole_maj) as maj, count(*) as stations", "limit": 1}
    p = lire_json(CARBURANTS + "?" + urllib.parse.urlencode(params))["results"][0]

    sortie = {
        "sources": {
            "consommation": "ADEME, Car Labelling (catalogue des voitures neuves), consommation mixte WLTP",
            "carburants": "DGCCRF, prix des carburants en France, flux instantané v2 (moyenne des stations)",
        },
        "licence": "Licence Ouverte 2.0",
        "mise_a_jour": date.today().isoformat(),
        "versions_ademe": len(lignes),
        "prix": {k: round(p[k], 3) for k in ("gazole", "e10", "sp95", "sp98") if p.get(k)},
        "prix_releve": (p.get("maj") or "")[:10],
        "stations": p.get("stations"),
        "pompe": POMPE,
        "conso": conso,
    }
    texte = json.dumps(sortie, ensure_ascii=False, indent=1)
    SORTIE.write_text("/* Coût d'usage : consommation ADEME et prix des carburants (scripts/extraction_couts.py). */\nwindow.COUTS = " + texte + ";\n", encoding="utf-8")
    print(f"{len(lignes)} versions ADEME, {len(conso)} modèles avec consommation ; gazole {sortie['prix'].get('gazole')} €/L, E10 {sortie['prix'].get('e10')} €/L -> {SORTIE}")


if __name__ == "__main__":
    main()
