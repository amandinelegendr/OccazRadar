# Données personnelles et cadre juridique du projet

Fiche de traitement au sens du RGPD (article 30, tenu à titre volontaire) pour l'étude du marché de la voiture d'occasion publiée sur ce dépôt. Elle décrit ce qui est collecté, ce qui est gardé, ce qui est publié, et les limites juridiques connues.

| | |
| --- | --- |
| **Responsable** | Le groupe du projet Smart Data Marketing (M2 MAE, IAE Clermont Auvergne). Axel Gruet, Flavien Gaget, Jules Sharma, Amandine Legendre. Contact : amandine.legendre@etu.uca.fr |
| **Finalité** | Étude statistique du marché de la voiture d'occasion (prix, âge, kilométrage, type de vendeur), dans le cadre d'un projet universitaire non commercial |
| **Base légale** | Intérêt légitime (article 6.1.f) pour une finalité statistique (article 89), sans décision prise à l'égard des personnes |
| **Personnes concernées** | Vendeurs particuliers et professionnels ayant publié une annonce de voiture sur leboncoin entre le 23/10/2026 et le 05/11/2026 |

## Ce qui a été collecté, ce qui est gardé

La collecte (pages de résultats de la rubrique Voitures de leboncoin) a ramené des champs inutiles à l'étude, dont certains sont des données personnelles : pseudonyme ou prénom du vendeur, ville, code postal, coordonnées, adresse de l'annonce, photos, et pour quelques annonces une description.

Ces fichiers bruts sont **minimisés** par `scripts/minimiser_annonces.ps1` (article 5.1.c). Le fichier gardé, `recherches/annonces-minimisees.csv`, ne contient que :

- prix, marque, modèle, année, kilométrage, carburant, boîte, puissance, type de carrosserie ;
- type de vendeur (particulier ou professionnel), jamais son nom ;
- département (pas de ville ni de coordonnées) et date de publication (jour) ;
- trois indicateurs 0/1 tirés du titre : problème signalé, distribution évoquée, embrayage évoqué (le titre lui-même n'est pas gardé) ;
- un numéro d'ordre à la place de l'identifiant leboncoin, qui permettrait de retrouver l'annonce.

Avec ces champs, un vendeur n'est plus identifiable par des moyens raisonnables (considérant 26 du RGPD).

## Ce qui est publié

Le dépôt et le site ne publient **que des chiffres agrégés** : médianes, coefficients du modèle de prix (`docs/modele-prix.js`), résultats de l'étude (`docs/data/etude.json`). Aucune annonce individuelle, aucun identifiant d'annonce. Le dossier `recherches/` est exclu du dépôt par `.gitignore`.

## Ce qui a été supprimé pour respecter le RGPD (28/11/2026)

| Supprimé | Contenait | Pourquoi |
| --- | --- | --- |
| `docs/affaires.js` (site) | 391 identifiants d'annonces leboncoin, avec prix et kilométrage, sous forme de liens vers les « meilleures annonces » | Chaque identifiant mène à une annonce, donc à un vendeur identifiable : donnée personnelle publiée sans nécessité |
| Le même fichier **dans tout l'historique git** (historique réécrit puis republié) | Les mêmes identifiants, dans les anciennes versions du dépôt | Qu'il ne reste aucune donnée personnelle sur GitHub, même dans les anciens commits |
| `verification/` (dépôt) | La liste des groupes d'annonces à vérifier (sans identifiant) | Ne servait plus qu'aux « meilleures annonces » retirées |
| Annonces brutes sur le poste du groupe : lots de collecte (610 Mo), export CSV complet (150 Mo), sauvegardes, page leboncoin enregistrée | Pseudonyme ou prénom des vendeurs, ville, code postal, coordonnées, adresse de l'annonce, photos, titres, quelques descriptions | Minimisation (article 5.1.c) et limitation de la conservation (article 5.1.e) : ces champs ne servent pas à l'étude ; la version minimisée les remplace |
| Fichiers dérivés sur le poste : liste des annonces une par une pour le nuage de points, annonces candidates aux « meilleures annonces », copies de travail de la collecte | Identifiants d'annonces, et pour les copies de travail les mêmes champs que les annonces brutes | Mêmes raisons |

Ce qui reste : le fichier minimisé décrit plus haut (aucune donnée permettant de retrouver un vendeur) et les chiffres agrégés publiés. Le site, l'étude et les calculs fonctionnent à l'identique.

Conséquences assumées : plus de lien vers des annonces précises (le site renvoie vers des recherches leboncoin pré-remplies), plus d'analyse au niveau de la ville, et une éventuelle nouvelle collecte repartirait de zéro.

## Conservation, sécurité, information

- **Conservation** : fichiers bruts supprimés le 28/11/2026 ; fichier minimisé conservé jusqu'à la fin de l'évaluation du module, puis supprimé (*date à fixer par le groupe*).
- **Sécurité** : fichier minimisé stocké sur un poste du groupe, hors du dépôt public.
- **Information des personnes** : informer individuellement les quelque 490 000 vendeurs demanderait un effort disproportionné au regard d'une étude statistique dont les résultats sont agrégés (article 14.5.b) ; cette fiche, publique, tient lieu d'information.
- **Visiteurs du site** : pas de mesure d'audience ni de cookie ; les coups de cœur restent dans le navigateur du visiteur (stockage local). Les photos sont chargées depuis Wikimedia Commons, qui reçoit donc l'adresse IP du visiteur.

## Autres règles

- **Droit des bases de données (Code de la propriété intellectuelle, articles L.342-1 et suivants)** : leboncoin est producteur de sa base d'annonces, et ses conditions d'utilisation interdisent l'extraction automatisée. L'extraction d'environ 490 000 annonces en est une partie substantielle. Le projet est universitaire, non commercial, et ne republie aucune annonce ; ce risque est signalé dans l'étude (section « Ce que la donnée ne dit pas ») et doit être discuté avec l'enseignant.
- **Data Act (règlement 2023/2854)** : non concerné ; il vise les données des objets connectés et les services de cloud.
- **AI Act (règlement 2024/1689)** : le modèle de prix est une régression statistique (risque minimal au plus, aucune obligation spécifique). Le code et des textes ont été écrits avec un agent d'IA (Claude Code) ; les chiffres sont recalculés par les scripts du dépôt et relus par le groupe, qui en garde la responsabilité éditoriale.
- **Photos** : fichiers de Wikimedia Commons, sous licences libres (surtout CC BY-SA 4.0) ; l'auteur et la licence de chaque photo sont affichés sous la photo, avec un lien vers sa page Commons. Les générations des modèles (pour choisir une photo de la bonne génération) viennent de Wikidata (CC0) et de l'introduction des articles Wikipédia.
- **Données ouvertes** : SDES et INSEE, Licence Ouverte 2.0 (voir `README.md`).
