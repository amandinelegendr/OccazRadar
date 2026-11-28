"""Indice INSEE des prix des voitures d'occasion, pour actualiser les cotes du site.

Source, sans clé d'API : service SDMX de l'Insee (https://www.insee.fr/fr/information/2862759),
série 011816549 « Indice des prix à la consommation - Base 2025 - Ensemble des ménages - France -
Nomenclature Coicop : 07.1.1.2 - Automobiles d'occasion », mensuelle, Licence Ouverte 2.0.

Les cotes du site sont calculées sur des annonces collectées du 23/10/2026 au 05/11/2026 :
le mois de référence est octobre 2026. Le coefficient d'actualisation vaut
(dernier indice publié) / (indice d'octobre 2026) ; le site multiplie les prix estimés par ce coefficient.

Écrit docs/data/indice_prix.js (window.INDICE_PRIX), lu par le site.
Utilisation : python scripts/extraction_indice_prix.py
"""

import json
import re
import urllib.request
from datetime import date
from pathlib import Path

IDBANK = "011816549"
URL = f"https://bdm.insee.fr/series/sdmx/data/SERIES_BDM/{IDBANK}?startPeriod=2026-01"
MOIS_REFERENCE = "2026-10"  # mois de la collecte des annonces
SORTIE = Path(__file__).resolve().parent.parent / "docs" / "data" / "indice_prix.js"


def main():
    with urllib.request.urlopen(URL, timeout=120) as reponse:
        xml = reponse.read().decode("utf-8")
    titre = re.search(r'TITLE_FR="([^"]+)"', xml).group(1)
    serie = sorted((m, float(v)) for m, v in re.findall(r'TIME_PERIOD="(\d{4}-\d\d)" OBS_VALUE="([\d.]+)"', xml))
    valeurs = dict(serie)
    if MOIS_REFERENCE not in valeurs:
        raise SystemExit(f"Indice de {MOIS_REFERENCE} absent de la série {IDBANK}")
    dernier_mois, dernier = serie[-1]
    sortie = {
        "source": "Insee, indice des prix à la consommation, série " + IDBANK,
        "titre": titre,
        "licence": "Licence Ouverte 2.0",
        "mise_a_jour": date.today().isoformat(),
        "reference": {"mois": MOIS_REFERENCE, "valeur": valeurs[MOIS_REFERENCE]},
        "dernier": {"mois": dernier_mois, "valeur": dernier},
        "coefficient": round(dernier / valeurs[MOIS_REFERENCE], 5),
        "serie": [{"mois": m, "valeur": v} for m, v in serie],
    }
    texte = json.dumps(sortie, ensure_ascii=False, indent=1)
    SORTIE.write_text("/* Indice Insee des prix des voitures d'occasion (scripts/extraction_indice_prix.py). */\nwindow.INDICE_PRIX = " + texte + ";\n", encoding="utf-8")
    print(f"{titre} : {dernier_mois} = {dernier} ; coefficient {sortie['coefficient']} -> {SORTIE}")


if __name__ == "__main__":
    main()
