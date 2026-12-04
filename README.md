# Occaz'Radar

Aider toute personne qui achète une voiture d'occasion, en particulier une première voiture, à choisir le bon modèle, à savoir si le prix d'une annonce est juste et à ne pas se faire avoir. Projet Smart Data Marketing, M2 MAE, IAE Clermont Auvergne : Axel Gruet, Flavien Gaget, Jules Sharma, Amandine Legendre (contact : amandine.legendre@etu.uca.fr).

Site : https://amandinelegendr.github.io/OccazRadar/ (GitHub Pages, branche `main`, dossier `docs/`).

**Étude (rendu du module)** : https://amandinelegendr.github.io/OccazRadar/etude.html. Elle est publiée par GitHub Pages mais n'apparaît pas dans la navigation du site, réservée à ce qui sert aux acheteurs.

## Pages

| Page | Rôle |
| --- | --- |
| `docs/etude.html` | **L'étude** (rendu, hors navigation) : marché, données, question, résultats, test statistique, recommandation, limites, étude à payer |
| `docs/index.html` | Trouver ma voiture : 3 questions, propositions, coût d'usage des coups de cœur |
| `docs/verifier.html` | Vérifier le prix d'une annonce : cote, verdict, rappels constructeur |
| `docs/chiffres.html` | Ce que disent les chiffres : résultats, conseils et limites de l'étude, sans ce qui ne sert qu'au rendu |
| `docs/conseils.html` | Les bons réflexes avant d'acheter : carnet, factures, distribution, questions à poser |
| `docs/aide.html`, `sources.html`, `confidentialite.html`, `mentions-legales.html` | Aide, sources et dates, confidentialité, mentions légales |

## Sources

| Donnée | Producteur | Licence | Mise à jour |
| --- | --- | --- | --- |
| Annonces de voitures d'occasion | [leboncoin](https://www.leboncoin.fr/c/voitures), collectées par le groupe du 23/10/2026 au 05/11/2026 (environ 490 000 annonces) | Site privé : annonces hors du dépôt, minimisées, seuls des agrégats sont publiés | Collecte unique |
| Immatriculations de voitures | [SDES](https://www.statistiques.developpement-durable.gouv.fr/catalogue?page=dataset&datasetId=682c30aad455a8571c7d00fe), répertoire statistique des véhicules routiers | Licence Ouverte 2.0 | Chaque semaine |
| Population, revenu médian, ménages motorisés | Insee, [API Melodi](https://catalogue-donnees.insee.fr/fr/catalogue/recherche) (millésime 2023) | Licence Ouverte 2.0 | Chaque semaine |
| Indice des prix des voitures d'occasion | Insee, série [011816549](https://www.insee.fr/fr/statistiques/serie/011816549) | Licence Ouverte 2.0 | Chaque jour |
| Rappels de voitures | [RappelConso](https://data.economie.gouv.fr/explore/dataset/rappelconso-v2-gtin-espaces/) (DGCCRF) | Licence Ouverte 2.0 | Chaque jour |
| Consommation officielle | [ADEME Car Labelling](https://data.ademe.fr/datasets/ademe-car-labelling) | Licence Ouverte 2.0 | Chaque jour |
| Prix des carburants | [DGCCRF, flux instantané v2](https://data.economie.gouv.fr/explore/dataset/prix-des-carburants-en-france-flux-instantane-v2/) | Licence Ouverte 2.0 | Chaque jour |
| Générations des modèles | [Wikidata](https://www.wikidata.org) et Wikipédia, relevées le 28/11/2026 | CC0 (Wikidata) | Relevé unique |
| Photos des modèles | [Wikimedia Commons](https://commons.wikimedia.org), relevées en novembre 2026 | Licences libres, auteur et licence sous chaque photo | Relevé unique |

## Code

| Script | Fait | Écrit |
| --- | --- | --- |
| `scripts/minimiser_annonces.ps1` | Retire des annonces collectées tout ce qui permet de retrouver un vendeur | `recherches/annonces-minimisees.csv` (privé) |
| `scripts/construire_modele_prix.ps1` | Modèle de prix (cote par modèle, année, kilométrage), précision mesurée sur 20 % d'annonces mises de côté | `docs/modele-prix.js` |
| `scripts/etude_leboncoin.ps1` | Chiffres et test statistique de l'étude | `docs/data/etude.json` |
| `scripts/etude_entretien.ps1` | Chiffres de la page Conseils | `docs/data/entretien.json` |
| `scripts/ecrire_photos.ps1` | Photos par modèle et année | `docs/photos.js` |
| `scripts/extraction_immatriculations.py`, `extraction_insee.py`, `verifier_donnees.py` | Données SDES et Insee, contrôles de cohérence | `docs/data/*` |
| `scripts/extraction_rappels.py`, `extraction_indice_prix.py`, `extraction_couts.py` | Rappels, indice des prix, consommation et carburants | `docs/data/*.js` |

Ordre pour les annonces : `minimiser_annonces.ps1`, puis `construire_modele_prix.ps1`, puis `etude_leboncoin.ps1` et `etude_entretien.ps1` (`powershell -File scripts/<nom>.ps1`). Les données publiques sont mises à jour par deux tâches GitHub Actions (`.github/workflows/`) : chaque semaine (SDES, Insee) et chaque jour (rappels, indice, carburants) ; elles ne créent un commit que si les données ont changé. Aucune clé d'API n'est nécessaire.

Code repris : contours des régions et départements de [france-geojson](https://github.com/gregoiredavid/france-geojson). Le code a été écrit avec un agent d'IA (Claude Code) ; chaque chiffre publié est recalculé par ces scripts.

## Données personnelles

Voir [`DONNEES-PERSONNELLES.md`](DONNEES-PERSONNELLES.md) : ce qui est gardé, ce qui a été supprimé et pourquoi, droit des bases de données, AI Act, Data Act.

**Référencement :** le temps de l'évaluation, toutes les pages portent `<meta name="robots" content="noindex">` : les moteurs de recherche ne les référencent pas, le site reste accessible par son lien. Motif : les annonces leboncoin relèvent du droit des bases de données ; l'exception d'enseignement et de recherche (CPI, art. L.342-3) suppose un public d'étudiants et d'enseignants, pas un site trouvable par tous. Après l’évaluation, retirer cette ligne de chaque page de `docs/`, puis déclarer `docs/sitemap.xml` (…/OccazRadar/sitemap.xml) dans Google Search Console : le site étant un sous-dossier de github.io, il ne peut pas l’annoncer dans un robots.txt.
