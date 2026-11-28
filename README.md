# Ventes de voitures par région

Site : répartition par région, département et grande ville des immatriculations de voitures particulières (neuves et d'occasion) sur les deux dernières années disponibles, avec une carte de France interactive (clic sur une région pour zoomer sur ses départements et grandes villes).

## Organisation

| Dossier | Contenu |
| --- | --- |
| `scripts/extraction_immatriculations.py` | Télécharge les données du SDES (API DiDo) et les agrège par région (code officiel géographique INSEE) |
| `docs/data/immatriculations_regions.json` | Données agrégées, lues par le site |
| `scripts/extraction_insee.py` | Récupère les données de référence Insee par région (API Melodi) |
| `docs/data/insee_regions.json` | Population, revenu médian et taux de ménages motorisés par région |
| `docs/data/insee_territoires.json` | Mêmes indicateurs par département et pour les grandes villes retenues |
| `docs/data/immatriculations_territoires.json` | Immatriculations par département et grande ville |
| `docs/data/departements.geojson` | Contours des départements métropolitains ([france-geojson](https://github.com/gregoiredavid/france-geojson)) |
| `scripts/verifier_donnees.py` | Contrôles de cohérence lancés par l'Action (somme des départements = région, etc.) |
| `docs/data/regions.geojson` | Contours des régions métropolitaines ([france-geojson](https://github.com/gregoiredavid/france-geojson), données IGN/INSEE) |
| `docs/index.html` | Site publié par GitHub Pages |
| `.github/workflows/mise-a-jour-donnees.yml` | Action hebdomadaire qui relance l'extraction et commit les nouvelles données |

## Sources

- **Immatriculations** : SDES, *Répertoire statistique des véhicules routiers*, jeu « Immatriculations de véhicules routiers » (mise à jour annuelle, données par commune).
- **Découpage régional** : INSEE, code officiel géographique.
- **Population** : Insee, populations de référence 2023 (population municipale). Mayotte n'ayant pas de population légale publiée, on utilise l'estimation de population Insee au 1er janvier 2023.
- **Revenu médian** : Insee, Filosofi 2023, niveau de vie médian (revenu disponible médian par unité de consommation). Non publié pour la Guadeloupe, la Martinique, la Guyane et Mayotte.
- **Ménages motorisés** : Insee, recensement de la population 2023, part des ménages ayant au moins une voiture. Non publié pour Mayotte.
- **Grandes villes** : API Découpage administratif ([geo.api.gouv.fr](https://geo.api.gouv.fr)). Dans chaque région de métropole, les 4 communes les plus peuplées, une par département au plus. Les chiffres portent sur la commune elle-même, pas sur toute l'agglomération.

L'INSEE ne publie les immatriculations qu'au niveau national (base BDM) ; le détail régional provient du SDES, service statistique ministériel.

## Lancer l'extraction à la main

```bash
python scripts/extraction_insee.py
python scripts/extraction_immatriculations.py
python scripts/verifier_donnees.py
```

Aucune dépendance ni clé d'API n'est nécessaire. Si une future source en demande une, elle sera stockée dans *Settings → Secrets and variables → Actions* et lue par le script via une variable d'environnement, jamais écrite dans le code.

## Publication

*Settings → Pages* : source « Deploy from a branch », branche `main`, dossier `/docs`.

## Étude du marché de l'occasion (`docs/etude.html`) et outils (`docs/index.html`, `docs/verifier.html`)

| Fichier | Contenu |
| --- | --- |
| `scripts/minimiser_annonces.ps1` | Retire les données personnelles des annonces collectées (nom du vendeur, ville, coordonnées, identifiant, titre, photos) et écrit `recherches/annonces-minimisees.csv` (privé) |
| `scripts/construire_modele_prix.ps1` | Calcule le modèle de prix (cote par modèle, année, kilométrage) et écrit `docs/modele-prix.js` (coefficients seulement) |
| `scripts/etude_leboncoin.ps1` | Calcule les chiffres de l'étude (PowerShell + C#) et écrit `docs/data/etude.json` (chiffres agrégés seulement) |
| `scripts/etude_entretien.ps1` | Chiffres de la page Conseils (`docs/data/entretien.json`) : kilométrage des annonces qui parlent de distribution ou d'embrayage, part des annonces signalant un problème |
| `scripts/ecrire_photos.ps1` | Écrit `docs/photos.js` : photos Wikimedia Commons par modèle et année, avec auteur et licence |
| `docs/generations.js` | Générations de chaque modèle (années de production, photo) d'après Wikidata (CC0) et Wikipédia, relevées le 28/11/2026 : la photo affichée est toujours de la bonne génération |
| `DONNEES-PERSONNELLES.md` | Fiche RGPD, droit des bases de données, AI Act, Data Act |

Ordre de calcul : `minimiser_annonces.ps1`, puis `construire_modele_prix.ps1`, puis `etude_leboncoin.ps1` (`powershell -File scripts/<nom>.ps1`).

- **Annonces leboncoin** : [rubrique Voitures](https://www.leboncoin.fr/c/voitures), collectées du 23/10/2026 au 05/11/2026 (489 753 annonces après nettoyage). Ce ne sont pas des données ouvertes : les annonces restent hors du dépôt (dossier `recherches/`, exclu par `.gitignore`), sous forme minimisée, et seuls des chiffres agrégés sont publiés. Voir `DONNEES-PERSONNELLES.md`.
- **Photos** : [Wikimedia Commons](https://commons.wikimedia.org), relevées le 05-06/11/2026 (crédits le 28/11/2026), licences libres indiquées sous chaque photo.

## Mise à jour quotidienne (`.github/workflows/mise-a-jour-quotidienne.yml`, chaque jour à 5 h 30 UTC)

| Script | Source (Licence Ouverte 2.0) | Fichier écrit | Usage sur le site |
| --- | --- | --- | --- |
| `scripts/extraction_rappels.py` | [RappelConso](https://data.economie.gouv.fr/explore/dataset/rappelconso-v2-gtin-espaces/) (DGCCRF), rappels « automobiles, motos, scooters » | `docs/data/rappels.js` | Rappels officiels du modèle et de l'année, page Vérifier (les numéros VIN ne sont pas recopiés) |
| `scripts/extraction_indice_prix.py` | Insee, indice des prix à la consommation, série [011816549](https://www.insee.fr/fr/statistiques/serie/011816549) (automobiles d'occasion) | `docs/data/indice_prix.js` | Cotes actualisées : prix × (dernier indice / indice d'octobre 2026, mois de la collecte) |
| `scripts/extraction_couts.py` | [ADEME Car Labelling](https://data.ademe.fr/datasets/ademe-car-labelling) (consommation officielle) ; DGCCRF, [prix des carburants, flux instantané v2](https://data.economie.gouv.fr/explore/dataset/prix-des-carburants-en-france-flux-instantane-v2/) | `docs/data/couts.js` | Coût d'usage des coups de cœur (carburant + perte de valeur sur 3 ans) |

La tâche ne crée un commit que si les données ont changé. Les annonces leboncoin, elles, ne sont pas recollectées (voir `DONNEES-PERSONNELLES.md`).