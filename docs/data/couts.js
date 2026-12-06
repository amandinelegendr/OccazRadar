/* Coût d'usage : consommation ADEME et prix des carburants (scripts/extraction_couts.py). */
window.COUTS = {
 "sources": {
  "consommation": "ADEME, Car Labelling (catalogue des voitures neuves), consommation mixte WLTP",
  "carburants": "DGCCRF, prix des carburants en France, flux instantané v2 (moyenne des stations)",
  "electricite": "CRE, tarif réglementé de vente d'électricité, option Base 6 kVA, prix TTC du kWh en vigueur depuis le 01/08/2026"
 },
 "licence": "Licence Ouverte 2.0",
 "mise_a_jour": "2026-12-06",
 "versions_ademe": 3604,
 "prix": {
  "gazole": 2.047,
  "e10": 1.919,
  "sp95": 1.987,
  "sp98": 2.023,
  "kwh": 0.2001
 },
 "kwh_depuis": "01/08/2026",
 "prix_releve": "2026-12-06",
 "stations": 9835,
 "pompe": {
  "Essence": "e10",
  "Diesel": "gazole",
  "Hybride": "e10",
  "Hybride rechargeable": "e10",
  "Électrique": "kwh"
 },
 "conso": {
  "Alfa Romeo|Giulia": {
   "Diesel": 5.1,
   "Essence": 7.3
  },
  "Alfa Romeo|Stelvio": {
   "Diesel": 6.0,
   "Essence": 8.8
  },
  "Alpine|A110": {
   "Essence": 6.9
  },
  "Audi|A3": {
   "Diesel": 5.1,
   "Hybride": 6.0,
   "Hybride rechargeable": 1.4
  },
  "Audi|E-Tron": {
   "Électrique": 21.7
  },
  "Audi|Q3": {
   "Essence": 6.4
  },
  "Citroen|Berlingo": {
   "Diesel": 5.4,
   "Électrique": 20.7
  },
  "Citroen|C3": {
   "Diesel": 4.4,
   "Essence": 5.6
  },
  "Citroen|C3 Aircross": {
   "Diesel": 5.1
  },
  "Citroen|C4": {
   "Diesel": 4.4,
   "Électrique": 15.5
  },
  "Citroen|C5": {
   "Essence": 6.9,
   "Hybride rechargeable": 1.5
  },
  "Dacia|Lodgy": {
   "Diesel": 4.9
  },
  "Dacia|Sandero": {
   "Essence": 5.7
  },
  "Fiat|500": {
   "Hybride": 5.0,
   "Électrique": 14.4
  },
  "Fiat|Panda": {
   "Hybride": 5.0
  },
  "Ford|Ecosport": {
   "Essence": 6.3
  },
  "Ford|Fiesta": {
   "Essence": 6.4,
   "Hybride": 5.5
  },
  "Ford|Focus": {
   "Hybride": 5.5
  },
  "Ford|Galaxy": {
   "Hybride": 6.5
  },
  "Ford|Kuga": {
   "Hybride": 5.9,
   "Hybride rechargeable": 1.1
  },
  "Ford|S-max": {
   "Hybride": 6.5
  },
  "Ford|Tourneo": {
   "Diesel": 5.1,
   "Essence": 6.8
  },
  "Honda|Civic": {
   "Hybride": 5.0
  },
  "Honda|Cr-v": {
   "Hybride": 6.8
  },
  "Honda|Jazz": {
   "Hybride": 4.7
  },
  "Hyundai|Santa Fe": {
   "Hybride": 6.7
  },
  "Hyundai|Tucson": {
   "Hybride": 5.7
  },
  "Jeep|Renegade": {
   "Hybride": 6.0,
   "Hybride rechargeable": 2.0
  },
  "Kia|Niro": {
   "Hybride": 4.7,
   "Hybride rechargeable": 0.9,
   "Électrique": 15.9
  },
  "Kia|Picanto": {
   "Essence": 5.3
  },
  "Kia|Rio": {
   "Essence": 5.5,
   "Hybride": 5.3
  },
  "Kia|Sorento": {
   "Hybride": 6.6
  },
  "Kia|Soul": {
   "Électrique": 15.7
  },
  "Kia|Sportage": {
   "Hybride": 5.7
  },
  "Kia|Stonic": {
   "Essence": 5.6,
   "Hybride": 5.4
  },
  "Kia|XCeed": {
   "Essence": 6.2,
   "Hybride": 5.1
  },
  "Land Rover|Defender": {
   "Hybride rechargeable": 2.8
  },
  "Lexus|Nx": {
   "Hybride": 7.3
  },
  "Lexus|Rx": {
   "Hybride": 7.8
  },
  "Maserati|Ghibli": {
   "Hybride": 9.0
  },
  "Mini|Countryman": {
   "Diesel": 5.3,
   "Essence": 6.7
  },
  "Mini|Mini": {
   "Essence": 5.9,
   "Électrique": 16.6
  },
  "Nissan|Juke": {
   "Essence": 6.0
  },
  "Nissan|Leaf": {
   "Électrique": 15.1
  },
  "Nissan|Micra": {
   "Essence": 5.5
  },
  "Nissan|Qashqai": {
   "Hybride": 6.5
  },
  "Opel|Corsa": {
   "Essence": 5.3,
   "Électrique": 15.9
  },
  "Opel|Crossland X": {
   "Diesel": 4.6,
   "Essence": 6.0
  },
  "Opel|Mokka": {
   "Essence": 5.7,
   "Électrique": 15.6
  },
  "Peugeot|2008": {
   "Diesel": 4.8,
   "Essence": 6.2,
   "Électrique": 15.6
  },
  "Peugeot|208": {
   "Diesel": 4.1,
   "Essence": 5.3,
   "Électrique": 15.6
  },
  "Peugeot|3008": {
   "Hybride rechargeable": 1.5
  },
  "Peugeot|308": {
   "Diesel": 4.7,
   "Essence": 5.8
  },
  "Peugeot|508": {
   "Essence": 6.1,
   "Hybride rechargeable": 1.2
  },
  "Peugeot|Rifter": {
   "Diesel": 5.4,
   "Essence": 6.8,
   "Électrique": 20.7
  },
  "Peugeot|Traveller": {
   "Électrique": 27.1
  },
  "Porsche|911": {
   "Essence": 11.0
  },
  "Porsche|Macan": {
   "Essence": 11.1
  },
  "Porsche|Panamera": {
   "Hybride rechargeable": 2.3
  },
  "Porsche|Taycan": {
   "Électrique": 23.5
  },
  "Renault|Arkana": {
   "Hybride": 5.4
  },
  "Renault|Captur": {
   "Essence": 5.9,
   "Hybride": 6.1,
   "Hybride rechargeable": 1.4
  },
  "Renault|Clio": {
   "Diesel": 4.4,
   "Essence": 5.7,
   "Hybride": 4.5
  },
  "Renault|Espace": {
   "Diesel": 6.3
  },
  "Renault|Kangoo": {
   "Diesel": 5.8,
   "Essence": 7.2
  },
  "Renault|Koleos": {
   "Essence": 6.8
  },
  "Renault|Megane": {
   "Diesel": 4.8,
   "Essence": 6.1,
   "Hybride rechargeable": 1.4,
   "Électrique": 15.9
  },
  "Renault|Scenic": {
   "Essence": 6.6
  },
  "Renault|Talisman": {
   "Diesel": 5.8,
   "Essence": 6.3
  },
  "Renault|Twingo": {
   "Essence": 5.2,
   "Électrique": 15.3
  },
  "Renault|Zoe": {
   "Électrique": 17.4
  },
  "Skoda|Kamiq": {
   "Essence": 6.1
  },
  "Skoda|Karoq": {
   "Diesel": 5.0,
   "Essence": 6.0
  },
  "Skoda|Kodiaq": {
   "Diesel": 5.8,
   "Essence": 9.2
  },
  "Skoda|Octavia": {
   "Diesel": 4.7,
   "Essence": 5.5,
   "Hybride": 5.4
  },
  "Skoda|Scala": {
   "Essence": 5.9
  },
  "Suzuki|Sx4": {
   "Hybride": 5.9
  },
  "Suzuki|Vitara": {
   "Hybride": 6.4
  },
  "Tesla|Model 3": {
   "Électrique": 14.4
  },
  "Toyota|C-hr": {
   "Hybride": 5.1
  },
  "Toyota|Yaris": {
   "Essence": 5.7,
   "Hybride": 4.8
  },
  "Volkswagen|Caddy": {
   "Diesel": 5.3,
   "Essence": 6.9
  },
  "Volkswagen|T-roc": {
   "Diesel": 5.3,
   "Essence": 6.4
  },
  "Volkswagen|Touran": {
   "Diesel": 5.5,
   "Essence": 6.8
  },
  "Volvo|Xc60": {
   "Hybride": 6.3
  },
  "Volvo|Xc90": {
   "Hybride": 7.1
  }
 }
};
