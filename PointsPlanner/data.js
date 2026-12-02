/* PointsPlanner reference data. No personal data here: this repo is public.
 * Balances live only in the browser (localStorage) on the device that typed them.
 *
 * Ratios are partner miles per 1 point transferred.
 * step/min are transfer sizes in points. Where a source didn't state a step,
 * the note says so and the planner rounds up to the safe side.
 * Checked 2026-12-02. Re-check the issuer's own page before any transfer:
 * transfers can't be undone.
 */
window.PP_DATA = {
  checked: '2026-12-02',

  programs: {
    aerlingus: 'Aer Lingus AerClub',
    aeromexico: 'Aeromexico Rewards',
    aeroplan: 'Air Canada Aeroplan',
    flyingblue: 'Air France-KLM Flying Blue',
    alaska: 'Atmos Rewards (Alaska/Hawaiian)',
    american: 'American AAdvantage',
    ana: 'ANA Mileage Club',
    avianca: 'Avianca LifeMiles',
    ba: 'British Airways Club',
    cathay: 'Cathay Pacific (Asia Miles)',
    copa: 'Copa ConnectMiles',
    delta: 'Delta SkyMiles',
    emirates: 'Emirates Skywards',
    etihad: 'Etihad Guest',
    eva: 'EVA Air Infinity MileageLands',
    finnair: 'Finnair Plus',
    frontier: 'Frontier Miles',
    iberia: 'Iberia Plus',
    jal: 'Japan Airlines Mileage Bank',
    jetblue: 'JetBlue TrueBlue',
    qantas: 'Qantas Frequent Flyer',
    qatar: 'Qatar Airways Privilege Club',
    singapore: 'Singapore KrisFlyer',
    southwest: 'Southwest Rapid Rewards',
    tap: 'TAP Miles&Go',
    turkish: 'Turkish Miles&Smiles',
    united: 'United MileagePlus',
    virgin: 'Virgin Atlantic Flying Club',
    hyatt: 'World of Hyatt',
    ihg: 'IHG One Rewards',
    marriott: 'Marriott Bonvoy',
    hilton: 'Hilton Honors',
    wyndham: 'Wyndham Rewards',
    choice: 'Choice Privileges',
    accor: 'Accor Live Limitless'
  },

  currencies: {
    chase_ur: {
      name: 'Chase Ultimate Rewards',
      step: 1000, min: 1000,
      stepNote: 'Chase transfers in 1,000-point steps (the source page left this blank).',
      source: 'AwardWallet transfer table, updated Dec 1, 2026 (Chase shows its list only after sign-in)',
      partners: [
        { p: 'aerlingus', r: 1 }, { p: 'aeroplan', r: 1 }, { p: 'flyingblue', r: 1 },
        { p: 'ba', r: 1 }, { p: 'cathay', r: 1 }, { p: 'iberia', r: 1 },
        { p: 'jetblue', r: 1 }, { p: 'qantas', r: 1 }, { p: 'singapore', r: 1 },
        { p: 'southwest', r: 1 }, { p: 'united', r: 1 },
        { p: 'virgin', r: 1, bonus: 0.40, bonusEnds: '2026-12-30' },
        { p: 'hyatt', r: 0.75, rReserve: 1, note: '1:1 with Sapphire Reserve; 4:3 with Sapphire Preferred or Ink Business Preferred' },
        { p: 'ihg', r: 1, bonus: 0.80, bonusEnds: '2026-12-03' },
        { p: 'marriott', r: 1 },
        { p: 'wyndham', r: 1, bonus: 0.30, bonusEnds: '2026-12-03' }
      ]
    },
    capone: {
      name: 'Capital One miles',
      step: 1000, min: 1000,
      stepNote: 'Capital One needs at least 1,000 miles; the planner rounds to 1,000-mile steps to be safe.',
      source: "Capital One's transfer partners page, dated Nov 2, 2026",
      partners: [
        { p: 'aeromexico', r: 1 }, { p: 'aeroplan', r: 1 }, { p: 'avianca', r: 1 },
        { p: 'ba', r: 1 }, { p: 'cathay', r: 1 }, { p: 'etihad', r: 1 },
        { p: 'finnair', r: 1 }, { p: 'flyingblue', r: 1 }, { p: 'qantas', r: 1 },
        { p: 'qatar', r: 1 }, { p: 'singapore', r: 1 }, { p: 'tap', r: 1 },
        { p: 'turkish', r: 1 },
        { p: 'copa', r: 0.75 }, { p: 'emirates', r: 0.75 }, { p: 'eva', r: 0.75 }, { p: 'jal', r: 0.75 },
        { p: 'jetblue', r: 0.6 },
        { p: 'choice', r: 1 }, { p: 'wyndham', r: 1 }, { p: 'accor', r: 0.5 }
      ]
    },
    marriott: {
      name: 'Marriott Bonvoy points',
      step: 3, min: 3000,
      stepNote: '3 points per mile, at least 3,000 points; 5,000 bonus miles per 60,000 points (10,000 for United; none for American, Avianca or Delta).',
      source: "Marriott's Points to Miles page, read Dec 2, 2026",
      marriottStyle: true,
      partners: [
        'aegean', 'aerlingus', 'aeromexico', 'aeroplan', 'flyingblue', 'alaska', 'american', 'ana',
        'avianca', 'ba', 'cathay', 'copa', 'delta', 'emirates', 'etihad', 'frontier', 'iberia',
        'jal', 'qantas', 'qatar', 'singapore', 'southwest', 'tap', 'turkish', 'united', 'virgin'
      ].filter(function (p) { return p !== 'aegean'; }).map(function (p) {
        var block = (p === 'united') ? 10000 : (p === 'american' || p === 'avianca' || p === 'delta') ? 0 : 5000;
        return { p: p, r: 1 / 3, blockBonus: block };
      })
    }
  },

  /* Accounts the planner starts with. Balances start at 0; type yours in on the page. */
  defaultAccounts: [
    { id: 'sapphire', label: 'Chase Sapphire', kind: 'chase_ur' },
    { id: 'freedom', label: 'Chase Freedom', kind: 'chase_ur', note: 'Move these to your Sapphire in Chase before transferring; Freedom points alone can’t go to partners.' },
    { id: 'ink', label: 'Chase Ink Business Preferred', kind: 'chase_ur' },
    { id: 'capone', label: 'Capital One', kind: 'capone' },
    { id: 'marriott', label: 'Marriott Bonvoy', kind: 'marriott' },
    { id: 'hilton', label: 'Hilton Honors', kind: 'hotel', program: 'hilton' },
    { id: 'united', label: 'United MileagePlus', kind: 'miles', program: 'united' },
    { id: 'amazon', label: 'Amazon Prime Visa', kind: 'cash', note: 'About 1 cent each at Amazon or as cash back. They can’t move to Ultimate Rewards or to partners.' }
  ],

  defaultTrips: [
    { id: 't1', from: 'EWR, PHL', to: 'AMD', start: '2027-01-29', end: '2027-02-19', cabin: 'Any', maxMiles: '', notes: 'Usually connects via DEL, BOM or a Gulf hub' }
  ],

  searchSites: [
    { name: 'seats.aero', url: 'https://seats.aero/' },
    { name: 'PointsYeah', url: 'https://www.pointsyeah.com/' },
    { name: 'AwardTool', url: 'https://www.awardtool.com/' },
    { name: 'point.me', url: 'https://www.point.me/' },
    { name: 'United', url: 'https://www.united.com/' },
    { name: 'Aeroplan', url: 'https://www.aircanada.com/aeroplan' }
  ]
};
