/* PointsPlanner maths. Pure functions, no DOM, so they can be tested in Node. */
(function (root) {
  'use strict';

  function bonusLive(partner, today) {
    if (!partner.bonus) return 0;
    if (partner.bonusEnds && today > partner.bonusEnds) return 0;
    return partner.bonus;
  }

  function rateFor(partner, opts) {
    if (partner.rReserve && opts && opts.sapphireType === 'reserve') return partner.rReserve;
    return partner.r;
  }

  /* Miles received for transferring `points` of a currency to a partner. */
  function milesFor(currency, partner, points, opts) {
    opts = opts || {};
    if (points < currency.min) return 0;
    if (currency.marriottStyle) {
      return Math.floor(points / 3) + (partner.blockBonus || 0) * Math.floor(points / 60000);
    }
    var rate = rateFor(partner, opts) * (1 + bonusLive(partner, opts.today || '0000-00-00'));
    return Math.floor(points * rate + 1e-9);
  }

  /* Fewest points (on the currency's step, at least its min) that give >= target miles. */
  function pointsNeeded(currency, partner, target, opts) {
    opts = opts || {};
    if (target <= 0) return 0;
    if (currency.marriottStyle) {
      var best = Infinity;
      var B = partner.blockBonus || 0;
      var maxK = Math.ceil((target * 3) / 60000) + 1;
      for (var k = 0; k <= maxK; k++) {
        var base = Math.max(0, target - B * k);
        var p = Math.max(currency.min, 60000 * k, 3 * base);
        p = Math.ceil(p / currency.step) * currency.step;
        if (milesFor(currency, partner, p, opts) >= target && p < best) best = p;
      }
      return best;
    }
    var rate = rateFor(partner, opts) * (1 + bonusLive(partner, opts.today || '0000-00-00'));
    var pts = Math.ceil(target / rate - 1e-9);
    pts = Math.max(currency.min, Math.ceil(pts / currency.step) * currency.step);
    while (milesFor(currency, partner, pts, opts) < target) pts += currency.step;
    return pts;
  }

  /*
   * For one award: program, miles per person, passengers.
   * balances: { chase_ur: n, capone: n, marriott: n, miles: { united: n, ... } }
   * values: cents per point for each currency (your own valuation), used for ranking.
   * Returns options sorted best first: covered ones by cost in cents, then short ones.
   */
  function planAward(data, award, balances, opts) {
    opts = opts || {};
    var values = opts.values || {};
    var total = Math.max(0, Math.round(award.miles * (award.pax || 1)));
    var held = (balances.miles && balances.miles[award.program]) || 0;
    var useHeld = Math.min(held, total);
    var gap = total - useHeld;
    var options = [];

    if (gap === 0) {
      options.push({ currency: null, name: 'Miles you already hold', points: 0, gives: 0, held: useHeld, covered: true, cost: 0, steps: [] });
      return { total: total, held: held, gap: 0, options: options };
    }

    Object.keys(data.currencies).forEach(function (key) {
      var cur = data.currencies[key];
      var partner = null;
      for (var i = 0; i < cur.partners.length; i++) if (cur.partners[i].p === award.program) partner = cur.partners[i];
      if (!partner) return;
      var pts = pointsNeeded(cur, partner, gap, opts);
      var have = balances[key] || 0;
      var gives = milesFor(cur, partner, pts, opts);
      var cv = values[key] != null ? values[key] : 1;
      options.push({
        currency: key,
        name: cur.name,
        points: pts,
        gives: gives,
        held: useHeld,
        have: have,
        covered: have >= pts,
        short: Math.max(0, pts - have),
        cost: pts * cv,
        bonus: bonusLive(partner, opts.today || '0000-00-00'),
        note: partner.note || '',
        stepNote: cur.stepNote
      });
    });

    options.sort(function (a, b) {
      if (a.covered !== b.covered) return a.covered ? -1 : 1;
      return a.cost - b.cost;
    });
    return { total: total, held: held, gap: gap, options: options };
  }

  var api = { milesFor: milesFor, pointsNeeded: pointsNeeded, planAward: planAward, bonusLive: bonusLive };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.PP_CALC = api;
})(this);
