// Icônes SVG (trait, couleur du texte) à la place des emojis : chaque <span class="emo"> (ou .em) dont le texte est un emoji connu
// reçoit l'icône correspondante, y compris dans le contenu ajouté plus tard par les scripts de la page.
(() => {
  const P = {
    citadine: '<path d="M5 17H3.5a.5.5 0 0 1-.5-.5V13l2-4.6a1 1 0 0 1 .9-.6H13a1 1 0 0 1 .8.4l3.4 4.3 2.9.7a1 1 0 0 1 .9 1v2.3a.5.5 0 0 1-.5.5H19M9 17h6M3 12.5h14.5M10.5 7.8v4.7"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    berline: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5v-2.6a1 1 0 0 1 .7-1l1.8-.5 2.8-3.4a1 1 0 0 1 .8-.4h7.1a1 1 0 0 1 .8.4l2.9 3.4 2.4.5a1 1 0 0 1 .7 1v2.6a.5.5 0 0 1-.5.5H19M9 17h6M4.5 12.4h14M12 9v3.4"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    suv: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5V12l1.6-5.3a1 1 0 0 1 1-.7H15a1 1 0 0 1 .8.4l3 4.6 2.4.6a1 1 0 0 1 .8 1v3.9a.5.5 0 0 1-.5.5H19M9 17h6M2.4 11h16.1M10 6v5"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    break_: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5v-3.8l1-4.9a1 1 0 0 1 1-.8h10.6a1 1 0 0 1 .8.4l3.4 4.6 2.5.6a1 1 0 0 1 .7 1v2.9a.5.5 0 0 1-.5.5H19M9 17h6M2.6 12.5h16M8.5 7v5.5M13 7v5.5"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    monospace: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5V8a2 2 0 0 1 2-2h8.6a2 2 0 0 1 1.4.6l5.5 5.4 1.8.6a1 1 0 0 1 .7 1v2.9a.5.5 0 0 1-.5.5H19M9 17h6M2 12h17.5M8 6v6M13 6v6"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    utilitaire: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5V6a1 1 0 0 1 1-1h12.3a1 1 0 0 1 .8.4l3.3 4.6 2 .8a1 1 0 0 1 .6.9v4.8a.5.5 0 0 1-.5.5H19M9 17h6M15 5v6h5M5.5 9h6"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    coupe: '<path d="M5 17H2.5a.5.5 0 0 1-.5-.5v-2a1 1 0 0 1 .7-1l2.6-.8 3.8-3.2a2 2 0 0 1 1.3-.5h4.4a2 2 0 0 1 1.5.7l2.7 3.1 2.2.5a1 1 0 0 1 .8 1v2.2a.5.5 0 0 1-.5.5H19M9 17h6M6.5 12.6h12"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/>',
    sanspermis: '<path d="M7 17H5.5a.5.5 0 0 1-.5-.5V9.5A2.5 2.5 0 0 1 7.5 7h5.3a1 1 0 0 1 .8.4l3.6 5 1.2.4a1 1 0 0 1 .6.9v2.8a.5.5 0 0 1-.5.5H17M11 17h3M5 12h12.2M10.5 7v5"/><circle cx="9" cy="17" r="2"/><circle cx="15.5" cy="17" r="1.5"/>',
    piece: '<circle cx="12" cy="12" r="9"/><path d="M15.5 8.6a4.6 4.6 0 1 0 0 6.8M7 10.5h6.5M7 13.5h6.5"/>',
    etiquette: '<path d="M12.6 2.6A2 2 0 0 0 11.2 2H4a2 2 0 0 0-2 2v7.2a2 2 0 0 0 .6 1.4l8.7 8.7a2.4 2.4 0 0 0 3.4 0l6.6-6.6a2.4 2.4 0 0 0 0-3.4z"/><circle cx="7.5" cy="7.5" r="1.5"/>',
    ville: '<path d="M3 21h18M5 21V10l4-2v13M9 21V4l6 3v14M15 21v-9l4 2v7"/><path d="M12 10v.01M12 13v.01M12 16v.01M17 17v.01"/>',
    autoroute: '<path d="M8 3 4 21M16 3l4 18M12 4v2M12 10v3M12 17v3"/>',
    voiture: '<path d="M19 17h2c.6 0 1-.4 1-1v-3c0-.9-.7-1.7-1.5-1.9C18.7 10.6 16 10 16 10s-1.3-1.4-2.2-2.3c-.5-.4-1.1-.7-1.8-.7H5c-.6 0-1.1.4-1.4.9l-1.4 2.9A3.7 3.7 0 0 0 2 12v4c0 .6.4 1 1 1h2"/><circle cx="7" cy="17" r="2"/><path d="M9 17h6"/><circle cx="17" cy="17" r="2"/>',
    billet: '<rect width="20" height="12" x="2" y="6" rx="2"/><circle cx="12" cy="12" r="2"/><path d="M6 12h.01M18 12h.01"/>',
    bouclier: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/><path d="m9 12 2 2 4-4"/>',
    graphique: '<path d="M3 3v18h18"/><path d="M18 17V9M13 17V5M8 17v-3"/>',
    cadenas: '<rect width="18" height="11" x="3" y="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    livre: '<path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z"/><path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z"/>',
    code: '<path d="m16 18 6-6-6-6M8 6l-6 6 6 6"/>',
    aide: '<circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3M12 17h.01"/>',
    balance: '<path d="M12 3v18M7 21h10M3 7h18M6 7l-3 7a3 3 0 0 0 6 0zM18 7l-3 7a3 3 0 0 0 6 0z"/>',
    coeur: '<path d="M19 14c1.5-1.5 3-3.2 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.8 0-3 .5-4.5 2-1.5-1.5-2.7-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4 3 5.5l7 7z"/>',
    croix: '<path d="M18 6 6 18M6 6l12 12"/>',
    loupe: '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
    ampoule: '<path d="M9 18h6M10 22h4M12 2a7 7 0 0 0-4 12.7c.6.5 1 1.3 1 2.3h6c0-1 .4-1.8 1-2.3A7 7 0 0 0 12 2z"/>',
    drapeau: '<path d="M4 22V4M4 15s1-1 4-1 5 2 8 2 4-1 4-1V3s-1 1-4 1-5-2-8-2-4 1-4 1"/>',
    facture: '<path d="M4 2v20l3-2 3 2 2-2 2 2 3-2 3 2V2l-3 2-3-2-2 2-2-2-3 2z"/><path d="M8 8h8M8 12h8M8 16h5"/>',
    route: '<circle cx="6" cy="19" r="3"/><path d="M9 19h8.5a3.5 3.5 0 0 0 0-7h-11a3.5 3.5 0 0 1 0-7H15"/><circle cx="18" cy="5" r="3"/>',
    baisse: '<path d="m22 17-8.5-8.5-5 5L2 7"/><path d="M16 17h6v-6"/>',
    hausse: '<path d="m22 7-8.5 8.5-5-5L2 17"/><path d="M16 7h6v6"/>',
    eclair: '<path d="M13 2 4 14h7l-1 8 9-12h-7z"/>',
    pompe: '<path d="M3 22h12M4 9h10M14 22V4a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v18M14 13h2a2 2 0 0 1 2 2v2a2 2 0 0 0 4 0V9.8a2 2 0 0 0-.6-1.4L18 5"/>',
    chrono: '<path d="M10 2h4M12 14l3-3"/><circle cx="12" cy="14" r="8"/>',
    disque: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3"/>',
    engrenage: '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="2"/><path d="M12 2v2M12 22v-2M17 20.7l-1-1.7M11 10.3 7 3.3M20.7 17l-1.7-1M3.3 7l1.7 1M14 12h8M2 12h2M20.7 7 19 8M3.3 17 5 16M17 3.3l-1 1.7M11 13.7l-4 6.9"/>',
    cle: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.8-3.8a6 6 0 0 1-7.9 7.9l-6.9 6.9a2.1 2.1 0 0 1-3-3l6.9-6.9a6 6 0 0 1 7.9-7.9z"/>',
    volant: '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="2"/><path d="M12 14v8M10 12 2.5 10M14 12l7.5-2"/>',
    bulle: '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
    document: '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M16 13H8M16 17H8M10 9H8"/>',
    calendrier: '<rect width="18" height="18" x="3" y="4" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
    portefeuille: '<path d="M19 7V4a1 1 0 0 0-1-1H5a2 2 0 0 0 0 4h15a1 1 0 0 1 1 1v4h-3a2 2 0 0 0 0 4h3a1 1 0 0 0 1-1v-2a1 1 0 0 0-1-1"/><path d="M3 5v14a2 2 0 0 0 2 2h15a1 1 0 0 0 1-1v-4"/>',
    carte: '<rect width="20" height="14" x="2" y="5" rx="2"/><path d="M2 10h20"/>',
    immeuble: '<rect width="16" height="20" x="4" y="2" rx="2"/><path d="M9 22v-4h6v4M8 6h.01M12 6h.01M16 6h.01M8 10h.01M12 10h.01M16 10h.01M8 14h.01M12 14h.01M16 14h.01"/>',
    etoile: '<path d="M12 2l3.1 6.3 6.9 1-5 4.9 1.2 6.8-6.2-3.2-6.2 3.2L7 14.1 2 9.3l6.9-1z"/>',
    alerte: '<path d="m21.7 18-8-14a2 2 0 0 0-3.4 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.7-3"/><path d="M12 9v4M12 17h.01"/>',
    retour: '<path d="M9 14 4 9l5-5"/><path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11"/>',
    valide: '<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>',
    valise: '<rect width="20" height="14" x="2" y="7" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/>',
    famille: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/>',
    camion: '<path d="M14 18V6a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2v11a1 1 0 0 0 1 1h2M15 18H9M19 18h2a1 1 0 0 0 1-1v-3.6a1 1 0 0 0-.2-.6l-3.5-4.4a1 1 0 0 0-.8-.4H14"/><circle cx="17" cy="18" r="2"/><circle cx="7" cy="18" r="2"/>',
    montagne: '<path d="m8 3 4 8 5-5 5 15H2z"/>',
    compteur: '<path d="m12 14 4-4"/><path d="M3.3 19a10 10 0 1 1 17.4 0"/>',
    parking: '<rect width="18" height="18" x="3" y="3" rx="2"/><path d="M9 17V7h4a3 3 0 0 1 0 6H9"/>'
  };
  const E = {
    '🚗': 'citadine', '🚘': 'berline', '🚙': 'suv', '🧳': 'break_', '👨‍👩‍👧': 'monospace', '🚐': 'utilitaire', '🏎': 'coupe', '🛺': 'sanspermis',
    '💶': 'etiquette', '💰': 'piece', '😎': 'volant', '🧰': 'bouclier', '📊': 'graphique', '🔒': 'cadenas', '📚': 'livre', '📘': 'livre', '📖': 'livre', '💻': 'code',
    '❓': 'aide', '🤷': 'aide', '⚖': 'balance', '❤': 'coeur', '✖': 'croix', '🔎': 'loupe', '💡': 'ampoule', '🏁': 'drapeau',
    '🧾': 'facture', '🛣': 'autoroute', '📉': 'baisse', '📈': 'hausse', '⛽': 'pompe', '⚡': 'eclair', '⏱': 'chrono', '🦶': 'disque', '⚙': 'engrenage',
    '🚦': 'volant', '🗣': 'bulle', '📜': 'document', '📅': 'calendrier', '💸': 'portefeuille', '💳': 'carte', '🏙': 'ville',
    '⭐': 'etoile', '⚠': 'alerte', '↩': 'retour', '✅': 'valide', '🔧': 'cle'
  };
  const PLEIN = new Set(['coeur', 'etoile']), VEHICULES = {citadine: 13.4, berline: 14, suv: 12.5, break_: 13, monospace: 12.5, utilitaire: 12, coupe: 14.3, sanspermis: 13}; // centre vertical du dessin
  const svg = n => `<svg class="ic ic-${n}" viewBox="${n in VEHICULES ? `1.5 ${VEHICULES[n] - 10.5} 21 21` : '0 0 24 24'}" aria-hidden="true" focusable="false"${PLEIN.has(n) ? ' fill="currentColor"' : ''}>${P[n]}</svg>`;
  const convertir = racine => {
    if (!racine.querySelectorAll) return;
    const els = [...racine.querySelectorAll('.emo, .em')];
    if (racine.matches?.('.emo, .em')) els.push(racine);
    for (const el of els) {
      if (el.children.length) continue;
      const n = E[el.textContent.trim().replace(/️/g, '')];
      if (n) { el.innerHTML = svg(n); el.classList.add('a-icone'); }
    }
  };
  const lancer = () => {
    convertir(document.body);
    new MutationObserver(ms => { for (const m of ms) for (const n of m.addedNodes) if (n.nodeType === 1) convertir(n); })
      .observe(document.body, {childList: true, subtree: true});
  };
  document.body ? lancer() : document.addEventListener('DOMContentLoaded', lancer);
})();
