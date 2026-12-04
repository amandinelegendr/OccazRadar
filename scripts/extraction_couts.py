"""Coût d'usage des modèles : consommation officielle (ADEME) et prix des carburants (DGCCRF).

Sources, sans clé d'API, Licence Ouverte 2.0 :
- ADEME, « Car Labelling » (https://data.ademe.fr/datasets/ademe-car-labelling) : consommation mixte
  officielle (WLTP, L/100 km) des versions de voitures neuves vendues en France (catalogue actuel).
- DGCCRF, « Prix des carburants en France - Flux instantané - v2 » (data.economie.gouv.fr) : prix affichés
  par environ 10 000 stations ; on garde la moyenne nationale par carburant.

Pour chaque modèle du site (docs/modele-prix.js) et chaque carburant, consommation médiane des versions
du catalogue ADEME portant ce nom de modèle. Les modèles qui ne sont plus vendus neufs n'y figurent pas :
le site l'indique au lieu d'inventer une consommation.
- CRE, historique des tarifs réglementés de vente d'électricité (data.gouv.fr) : prix TTC du kWh, option Base,
  6 kVA, en vigueur. Les voitures électriques sont chiffrées avec ce prix et leur consommation électrique
  officielle (ADEME, Wh/km, convertie en kWh/100 km) : une recharge à domicile au tarif réglementé.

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
POMPE = {"Essence": "e10", "Diesel": "gazole", "Hybride": "e10", "Hybride rechargeable": "e10", "Électrique": "kwh"}
ELECTRICITE = "https://www.cre.fr/fileadmin/Documents/Open_data/Marches_de_detail/Option_Base.csv"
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
    champs = "Marque,Modèle,Energie,Conso_vitesse_mixte_Min,Conso_vitesse_mixte_Max,Conso_elec_Min,Conso_elec_Max"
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
        if l.get("Energie") == "ELECTRIC":
            # consommation électrique officielle en Wh/km -> kWh/100 km
            carb, bas, haut = "Électrique", l.get("Conso_elec_Min") or l.get("Conso_elec_Max"), l.get("Conso_elec_Max")
            bas, haut = bas and bas / 10, haut and haut / 10
        cle = rattacher(l.get("Marque"), l.get("Modèle"), par_marque)
        if not carb or not cle or not bas:
            continue
        conso.setdefault(cle, {}).setdefault(carb, []).append((bas + (haut or bas)) / 2)
    conso = {cle: {c: round(statistics.median(v), 1) for c, v in sorted(d.items())} for cle, d in sorted(conso.items())}

    # Prix moyens des carburants (toutes stations)
    params = {"select": "avg(gazole_prix) as gazole, avg(e10_prix) as e10, avg(sp95_prix) as sp95, avg(sp98_prix) as sp98, max(gazole_maj) as maj, count(*) as stations", "limit": 1}
    p = lire_json(CARBURANTS + "?" + urllib.parse.urlencode(params))["results"][0]

    # Prix TTC du kWh au tarif réglementé (option Base, 6 kVA) en vigueur : la ligne la plus récente.
    # Le site de la CRE refuse l'identifiant par défaut de Python : on se présente sous le nom du projet.
    # En cas d'échec, on garde le prix précédent plutôt que d'arrêter toute la mise à jour.
    try:
        requete = urllib.request.Request(ELECTRICITE, headers={"User-Agent": "OccazRadar/1.0 (projet universitaire)"})
        with urllib.request.urlopen(requete, timeout=120) as reponse:
            csv = reponse.read().decode("utf-8-sig").splitlines()
        tete = csv[0].split(";")
        tarifs = [dict(zip(tete, l.split(";"))) for l in csv[1:] if l.strip()]
        jour = lambda t: tuple(reversed(t["DATE_DEBUT"].split("/")))
        kwh = max((t for t in tarifs if t["P_SOUSCRITE"] == "6"), key=jour)
        prix_kwh, kwh_depuis = float(kwh["PART_VARIABLE_TTC"].replace(",", ".")), kwh["DATE_DEBUT"]
    except Exception as erreur:
        print(f"Tarif de l'électricité indisponible ({erreur}) : prix précédent conservé")
        try:
            avant = json.loads(SORTIE.read_text(encoding="utf-8").split("window.COUTS = ", 1)[1].rstrip().rstrip(";"))
            prix_kwh, kwh_depuis = avant["prix"].get("kwh"), avant.get("kwh_depuis")
        except Exception:
            prix_kwh, kwh_depuis = None, None

    sortie = {
        "sources": {
            "consommation": "ADEME, Car Labelling (catalogue des voitures neuves), consommation mixte WLTP",
            "carburants": "DGCCRF, prix des carburants en France, flux instantané v2 (moyenne des stations)",
            "electricite": f"CRE, tarif réglementé de vente d'électricité, option Base 6 kVA, prix TTC du kWh en vigueur depuis le {kwh_depuis}",
        },
        "licence": "Licence Ouverte 2.0",
        "mise_a_jour": date.today().isoformat(),
        "versions_ademe": len(lignes),
        "prix": {**{k: round(p[k], 3) for k in ("gazole", "e10", "sp95", "sp98") if p.get(k)}, **({"kwh": prix_kwh} if prix_kwh else {})},
        "kwh_depuis": kwh_depuis,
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
