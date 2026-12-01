/* Bum app module (Dev B) — page flow, navigation, rendering.
   Sign-in free for the hackathon demo. */

var UMApp = (function () {
  "use strict";

  var SAVED_KEY = "umtransit.saved";

  var state = {
    page: "plan",        // active app tab: plan | routes | saved
    fromId: null,
    toId: null,
    timePreset: "now",
  };

  function $(id) { return document.getElementById(id); }

  function dataReady() {
    return typeof UM_DATA !== "undefined" &&
           typeof UM_DATA.stops === "object";
  }

  function engineReady() {
    return typeof UM_ENGINE !== "undefined" &&
           typeof UM_ENGINE.plan === "function";
  }

  /* ---------- Page flow ---------- */

  function showTopLevel() {
    $("time-pill").hidden = false;
    setTab(state.page);
  }

  function renderShell() { showTopLevel(); }

  function setTab(tab) {
    state.page = tab;
    $("page-plan").hidden = tab !== "plan";
    $("page-routes").hidden = tab !== "routes";
    $("page-saved").hidden = tab !== "saved";
    $("nav-plan").setAttribute("aria-selected", tab === "plan");
    $("nav-routes").setAttribute("aria-selected", tab === "routes");
    $("nav-saved").setAttribute("aria-selected", tab === "saved");
  }

  /* ---------- Routes page (placeholder until UM_DATA lands) ---------- */

  /* ---------- Routes page ---------- */

  var SVG_BUS = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="3" width="16" height="14" rx="3"/><path d="M4 11h16M8 21l-2-4M16 21l2-4M7.5 14.5h.01M16.5 14.5h.01"/></svg>';
  var SVG_PIN = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 21s-7-5.3-7-11a7 7 0 0 1 14 0c0 5.7-7 11-7 11z"/><circle cx="12" cy="10" r="2.5"/></svg>';

  /* KK colleges' full names (Kolej Kediaman). Display-only lookup —
     UM_DATA stop names are Dev A's and stay untouched. */
  var KK_NAMES = {
    kk1: "Pertama",
    kk3: "Tuanku Kurshiah",
    kk4: "Bestari",
    kk5: "Dayasari",
    kk7: "Za'Ba",
    kk8: "Kinabalu",
    kk9: "Tun Syed Zahiruddin",
    kk10: "Tun Ahmad Zaidi",
    kk12: "Raja Dr. Nazrin Shah",
    kk13: "Pendeta Za'aba",
  };

  /* Display label: "Route AB (Clockwise)" → "Bus AB" (display-only;
     UM_DATA names stay untouched — read-only per contract). */
  function busLabel(route) {
    var name = (route.name || "").replace(/\s*\([^)]*\)/g, "");
    var m = name.match(/^Route\s+(.+)$/);
    var id = m ? m[1] : (name || route.id || "");
    return "Bus " + id;
  }

  var PLACEHOLDER_ROUTES = [
    {
      id: "UM",
      name: "UM shuttle",
      sub: "Campus loop",
      path: "Main gate → Library → Student centre",
    },
    {
      id: "B2",
      name: "Bus 2",
      sub: "Library connector · placeholder",
      path: "Student centre → Sports centre",
    },
    {
      id: "B3",
      name: "Bus 3",
      sub: "Faculty connector · placeholder",
      path: "Main gate → Faculty of Engineering",
    },
  ];

  function renderRoutes(filter) {
    var list = $("routes-list");
    if (!list) return;

    // full service list: UM shuttles + RapidKL feeders (feeders run daily)
    var routes = dataReady()
      ? (UM_DATA.routes || []).concat(UM_DATA.feeders || [])
      : PLACEHOLDER_ROUTES;
    var q = (filter || "").trim().toLowerCase();

    var matches = routes.filter(function (r) {
      if (!q) return true;
      var hay = (r.name + " " + (r.sub || "") + " " + (r.path || (r.stops || []).join("→"))).toLowerCase();
      return hay.indexOf(q) !== -1;
    });

    list.textContent = "";
    matches.forEach(function (r) {
      // Whole card is the button: tap anywhere to expand schedule + stops
      var card = document.createElement("button");
      card.type = "button";
      card.className = "route-card route-card--pressable";
      card.setAttribute("aria-expanded", "false");

      var head = document.createElement("div");
      head.className = "route-card__head";
      var icon = document.createElement("span");
      icon.className = "route-card__icon";
      icon.innerHTML = SVG_BUS;
      icon.style.background = "transparent";
      icon.style.color = r.color || "var(--accent)";
      icon.style.border = "2px solid " + (r.color || "var(--accent)");
      var names = document.createElement("div");
      var nm = document.createElement("div");
      nm.className = "route-card__name";
      nm.textContent = busLabel(r);
      names.appendChild(nm);
      // Feeders get a RapidKL tag so the two service families read apart
      if (isFeederRoute(r)) {
        var tag = document.createElement("span");
        tag.className = "route-card__feeder-tag";
        tag.textContent = "RapidKL · daily";
        names.appendChild(tag);
      }
      head.appendChild(icon);
      head.appendChild(names);
      card.appendChild(head);

      var chevron = document.createElement("span");
      chevron.className = "route-card__chevron";
      chevron.textContent = "›";
      head.appendChild(chevron);

      var stopsPanel = document.createElement("div");
      stopsPanel.className = "route-card__stops";
      stopsPanel.hidden = true;
      card.appendChild(stopsPanel);

      card.addEventListener("click", function () {
        var willOpen = stopsPanel.hidden;
        // accordion: close any other open card first
        list.querySelectorAll(".route-card__stops:not([hidden])").forEach(function (open) {
          open.hidden = true;
          var c = open.closest(".route-card");
          if (c) {
            c.setAttribute("aria-expanded", "false");
            c.classList.remove("route-card--open");
          }
        });
        if (willOpen) {
          if (!stopsPanel.childNodes.length) renderRouteStops(r, stopsPanel);
          stopsPanel.hidden = false;
          card.setAttribute("aria-expanded", "true");
          card.classList.add("route-card--open");
        }
      });

      list.appendChild(card);
    });

    if (!matches.length) {
      var empty = document.createElement("p");
      empty.className = "disclaimer";
      empty.textContent = "No routes match that search.";      list.appendChild(empty);
    }
  }

  /* ---------- Saved page ---------- */

  function getSaved() {
    try { return JSON.parse(localStorage.getItem(SAVED_KEY) || "[]"); }
    catch (e) { return []; }
  }

  function renderSaved() {
    var list = $("saved-list");
    var empty = $("saved-empty");
    if (!list) return;
    var saved = getSaved();
    list.textContent = "";
    if (empty) empty.hidden = saved.length > 0;
    saved.forEach(function (name) {
      var card = document.createElement("div");
      card.className = "route-card";
      var head = document.createElement("div");
      head.className = "route-card__head";
      var icon = document.createElement("span");
      icon.className = "route-card__icon";
      icon.innerHTML = SVG_PIN;
      var nm = document.createElement("div");
      nm.className = "route-card__name";
      nm.textContent = name;
      head.appendChild(icon);
      head.appendChild(nm);
      card.appendChild(head);
      list.appendChild(card);
    });
  }

  /* Expanded card body: schedule line + vertical stop timeline in the
     route's color. Rendered inside the pressable card. */
  function renderRouteStops(route, panel) {
    var color = route.color || "var(--accent)";

    var schedule = document.createElement("p");
    schedule.className = "route-card__schedule";
    schedule.innerHTML =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>' +
      "<span>Every " + (route.headwayMin || "—") + " min · " +
      (route.firstBus || "—") + " – " + (route.lastBus || "—") + "</span>";
    panel.appendChild(schedule);

    var ol = document.createElement("ol");
    ol.className = "route-stopline";
    var seq = route.stops || [];
    seq.forEach(function (id, i) {
      var s = dataReady() ? UM_DATA.stops[id] : null;
      var li = document.createElement("li");
      li.className = "route-stopline__item";
      if (i === 0) li.classList.add("route-stopline__item--first");
      if (i === seq.length - 1) li.classList.add("route-stopline__item--last");

      var dot = document.createElement("span");
      dot.className = "route-stopline__dot";
      dot.style.background = color;
      if (i === 0 || i === seq.length - 1) {
        // terminal ring: small spread so it never touches the stop name
        dot.style.boxShadow = "0 0 0 2px #fff, 0 0 0 3.5px " + color;
      }

      var label = document.createElement("span");
      label.className = "route-stopline__name";
      label.textContent = s ? s.name : id;
      // Colleges: show the full name in brackets (display-only; data.js names stay untouched)
      var extra = KK_NAMES[id];
      if (extra) {
        var small = document.createElement("span");
        small.className = "route-stopline__detail";
        small.textContent = "  (" + extra + ")";
        label.appendChild(small);
      }
      if (i === 0) label.appendChild(document.createTextNode("  ·  start"));
      if (i === seq.length - 1) label.appendChild(document.createTextNode("  ·  end"));

      li.appendChild(dot);
      li.appendChild(label);
      ol.appendChild(li);
    });
    panel.appendChild(ol);

    var flourish = document.createElement("p");
    flourish.className = "route-stopline__note";
    flourish.innerHTML = SVG_BUS.replace("<svg ", '<svg fill="' + color + '" ') +
      (route.loop ? "&nbsp;Loop service — returns to its first stop." :
        "&nbsp;One-way service.");
    panel.appendChild(flourish);
  }

  /* ---------- Time simulator (pitch-critical) ---------- */

  var TIME_PRESETS = {
    "now":  null,  // real current time
    "tue-0815": { day: 2, h: 8,  m: 15 },
    "fri-1300": { day: 5, h: 13, m: 0 },
    "sun":      { day: 0, h: 13, m: 0 },
  };

  function simulatedWhen() {
    var key = state.timePreset || "now";
    var p = TIME_PRESETS[key];
    if (!p) return new Date();
    var d = new Date();
    // Shift by whole weeks until we land on the wanted weekday.
    var delta = (p.day - d.getDay() + 7) % 7;
    d.setDate(d.getDate() + delta);
    d.setHours(p.h, p.m, 0, 0);
    return d;
  }

  /* ---------- Search wiring ---------- */

  function updatePlanBtn() {
    var btn = $("plan-btn");
    if (btn) btn.disabled = !(state.fromId && state.toId);
  }

  /* Swap FROM/TO with a smooth vertical cross-slide; the button icon
     rotates with each tap. Values are swapped mid-flight so the text
     appears to travel between the two fields. */
  function swapStops() {
    var fromRow = document.querySelector(".search-row--from");
    var toRow = document.querySelector(".search-row--to");
    var from = $("stop-from"), to = $("stop-to");
    var swapBtn = $("swap-btn");
    if (!from || !to) return;

    var fromVal = from.value, toVal = to.value;
    var fromId = state.fromId, toId = state.toId;

    // Don't re-run while an animation is in flight
    if (swapBtn.dataset.animating === "1") return;
    swapBtn.dataset.animating = "1";

    // Icon spins a further half-turn each tap
    swapBtn.dataset.rotations = (parseInt(swapBtn.dataset.rotations || "0", 10) + 1) % 100;
    swapBtn.style.transform = "rotate(" + (swapBtn.dataset.rotations * 180) + "deg)";

    function phase(cls) {
      fromRow.classList.remove("swap-out-up", "swap-in-down");
      toRow.classList.remove("swap-out-down", "swap-in-up");
      void fromRow.offsetWidth; // reflow so the next animation restarts cleanly
      fromRow.classList.add(cls === "out" ? "swap-out-up" : "swap-in-down");
      toRow.classList.add(cls === "out" ? "swap-out-down" : "swap-in-up");
    }

    phase("out");
    setTimeout(function () {
      // swap the actual values while both rows are faded out
      from.value = toVal;
      to.value = fromVal;
      state.fromId = toId;
      state.toId = fromId;
      updatePlanBtn();
      phase("in");
    }, 200);
    setTimeout(function () {
      fromRow.classList.remove("swap-in-down");
      toRow.classList.remove("swap-in-up");
      swapBtn.dataset.animating = "0";
    }, 420);
  }

  function setBanner(text) {
    var banner = $("banner");
    if (!banner) return;
    if (text) {
      banner.textContent = text;
      banner.classList.remove("banner--hidden");
    } else {
      banner.classList.add("banner--hidden");
    }
  }

  function fmtTime(d) {
    var h = d.getHours(), m = d.getMinutes();
    var ap = h < 12 ? "AM" : "PM";
    h = h % 12; if (h === 0) h = 12;
    return h + ":" + (m < 10 ? "0" : "") + m + " " + ap;
  }

  function fmtMin(n) {
    return n + " min";
  }

  function stopName(id) {
    if (!dataReady()) return id;
    var s = UM_DATA.stops[id];
    return s ? s.name : id;
  }

  function routeColor(routeId) {
    if (!dataReady()) return "var(--accent)";
    var lists = [UM_DATA.routes || [], UM_DATA.feeders || []];
    for (var i = 0; i < lists.length; i++) {
      for (var j = 0; j < lists[i].length; j++) {
        if (lists[i][j].id === routeId) return lists[i][j].color;
      }
    }
    return "var(--accent)";
  }

  function isFeeder(routeId) {
    if (!dataReady()) return false;
    return (UM_DATA.feeders || []).some(function (f) { return f.id === routeId; });
  }

  function isFeederRoute(route) {
    return isFeeder(route.id);
  }

  /* Journey card: big ETA + per-leg timeline with clock times (contract shape:
     legs: [{ route, boardStop, alightStop, waitMin, rideMin, startTime }]) */
  function renderJourneys(journeys) {
    var list = $("results-list");
    var noRoute = $("no-route-msg");
    list.textContent = "";
    if (!journeys.length) {
      noRoute.hidden = false;
      return;
    }
    noRoute.hidden = true;

    journeys.forEach(function (j, idx) {
      var card = document.createElement("article");
      card.className = "journey-card";

      var topline = document.createElement("div");
      topline.className = "journey-card__topline";
      var kicker = document.createElement("span");
      kicker.className = "journey-card__kicker";
      kicker.textContent = idx === 0 ? "Shortest route" : "Alternative " + (idx + 1);
      var tag = document.createElement("span");
      tag.className = "journey-card__tag";
      tag.textContent = j.fallback ? "RAPIDKL FALLBACK" : "UM SHUTTLE";
      topline.appendChild(kicker);
      topline.appendChild(tag);
      card.appendChild(topline);

      var headline = document.createElement("h3");
      headline.className = "journey-card__headline";
      headline.textContent = stopName(state.fromId) + " → " + stopName(state.toId);
      card.appendChild(headline);

      var etaRow = document.createElement("div");
      etaRow.className = "journey-card__eta-row";
      var eta = document.createElement("span");
      eta.className = "journey-card__eta";
      eta.textContent = fmtMin(j.totalMin);
      var meta = document.createElement("span");
      meta.className = "journey-card__meta";
      var transfers = j.legs.length - 1;
      meta.textContent = transfers === 0 ? "No transfers" :
        transfers + " transfer" + (transfers > 1 ? "s" : "");
      etaRow.appendChild(eta);
      etaRow.appendChild(meta);
      card.appendChild(etaRow);

      var tl = document.createElement("ol");
      tl.className = "journey-card__timeline";
      j.legs.forEach(function (leg) {
        var li = document.createElement("li");
        li.className = "journey-leg";

        var time = document.createElement("span");
        time.className = "journey-leg__time";
        time.textContent = leg.startTime ? fmtTime(leg.startTime) : "";

        var badge = document.createElement("span");
        badge.className = "journey-leg__badge";
        badge.textContent = leg.route;
        badge.style.background = routeColor(leg.route);
        if (isFeeder(leg.route)) badge.classList.add("journey-leg__badge--feeder");

        var body = document.createElement("div");
        body.className = "journey-leg__body";
        var seg = document.createElement("p");
        seg.className = "journey-leg__segment";
        seg.textContent = stopName(leg.boardStop) + " → " + stopName(leg.alightStop);
        var detail = document.createElement("p");
        detail.className = "journey-leg__detail";
        detail.textContent = "Wait " + fmtMin(leg.waitMin) + " · Ride " + fmtMin(leg.rideMin);

        body.appendChild(seg);
        body.appendChild(detail);
        li.appendChild(time);
        li.appendChild(badge);
        li.appendChild(body);
        tl.appendChild(li);
      });

      var arrive = document.createElement("li");
      arrive.className = "journey-leg journey-leg--arrive";
      var last = j.legs[j.legs.length - 1];
      var arriveTime = document.createElement("span");
      arriveTime.className = "journey-leg__time";
      if (last && last.startTime) {
        var arrival = new Date(last.startTime.getTime() + (last.waitMin + last.rideMin) * 60000);
        arriveTime.textContent = fmtTime(arrival);
      }
      var arriveBody = document.createElement("div");
      arriveBody.className = "journey-leg__body";
      var arriveText = document.createElement("p");
      arriveText.className = "journey-leg__segment";
      arriveText.textContent = "Arrive " + stopName(state.toId);
      arriveBody.appendChild(arriveText);
      arrive.appendChild(arriveTime);
      arrive.appendChild(arriveBody);
      tl.appendChild(arrive);

      card.appendChild(tl);

      var mapBtn = document.createElement("button");
      mapBtn.type = "button";
      mapBtn.className = "journey-card__map-btn";
      mapBtn.textContent = "Show on map";
      mapBtn.addEventListener("click", function () {
        showJourneyOnMap(j);
      });
      card.appendChild(mapBtn);

      list.appendChild(card);
    });
  }

  function showJourneyOnMap(journey) {
    var panel = $("map-panel");
    if (typeof UMMap === "undefined" || !UMMap.isReady()) {
      if (panel) {
        panel.hidden = false;
        var note = panel.querySelector(".map-panel__offline");
        if (note) note.hidden = false;
      }
      return;
    }
    panel.hidden = false;
    UMMap.showJourney(journey.legs);
    panel.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  function planJourney(e) {
    e.preventDefault();
    if (!engineReady()) {
      setBanner("Routing engine not loaded — check js/engine.js.");
      return;
    }
    if (!state.fromId || !state.toId) return;

    setBanner(null);
    var journeys = UM_ENGINE.plan(state.fromId, state.toId, simulatedWhen(), null);
    renderJourneys(journeys);

    if (journeys.length) {
      var j = journeys[0];
      if (j.notice) setBanner(j.notice);
      // Pin a "planned at" marker next to the results so the demo reads clearly
      var label = $("time-pill-label");
      if (label) label.textContent = timePresetLabel(state.timePreset || "now");
    }
    $("results-panel").hidden = false;
    $("results-panel").scrollIntoView({ behavior: "smooth", block: "start" });
  }

  function timePresetLabel(key) {
    var select = $("time-pill-select");
    if (!select) return "Now";
    for (var i = 0; i < select.options.length; i++) {
      if (select.options[i].value === key) return select.options[i].textContent;
    }
    return "Now";
  }

  /* FROM/TO fuzzy comboboxes over UM_DATA.stops — store stop IDs, show names */

  function allStops() {
    if (!dataReady()) return [];
    return Object.keys(UM_DATA.stops).map(function (k) { return UM_DATA.stops[k]; });
  }

  function fuzzyMatches(query, limit) {
    var q = (query || "").trim().toLowerCase();
    var stops = allStops();
    if (!q) return stops.slice(0, limit);
    var scored = [];
    stops.forEach(function (s) {
      var name = s.name.toLowerCase();
      var idx = name.indexOf(q);
      if (idx === 0) scored.push({ s: s, rank: 0 });
      else if (idx > 0) scored.push({ s: s, rank: 1 });
      // every query token must appear somewhere
      else {
        var ok = q.split(/\s+/).every(function (tok) {
          return name.indexOf(tok) !== -1;
        });
        if (ok) scored.push({ s: s, rank: 2 });
      }
    });
    scored.sort(function (a, b) { return a.rank - b.rank; });
    return scored.slice(0, limit).map(function (x) { return x.s; });
  }

  function makeCombobox(input, listEl, onPick) {
    var highlights = [];

    function hide() {
      listEl.hidden = true;
      input.setAttribute("aria-expanded", "false");
      highlights = [];
    }

    function render(items) {
      listEl.textContent = "";
      highlights = items;
      items.forEach(function (s, i) {
        var li = document.createElement("li");
        li.textContent = s.name;
        li.setAttribute("role", "option");
        li.setAttribute("aria-selected", "false");
        li.addEventListener("mousedown", function (ev) {
          // mousedown beats blur, so the pick registers before the list closes
          ev.preventDefault();
          pick(s);
        });
        listEl.appendChild(li);
      });
      listEl.hidden = items.length === 0;
      input.setAttribute("aria-expanded", items.length > 0 ? "true" : "false");
    }

    function pick(s) {
      input.value = s.name;
      hide();
      onPick(s.id);
    }

    input.addEventListener("input", function () {
      render(fuzzyMatches(input.value, 8));
    });
    input.addEventListener("focus", function () {
      render(fuzzyMatches(input.value, 8));
    });
    input.addEventListener("blur", hide);
    input.addEventListener("keydown", function (e) {
      if (listEl.hidden) return;
      var active = listEl.querySelector('[aria-selected="true"]');
      var next = null;
      if (e.key === "ArrowDown") {
        next = active ? (active.nextElementSibling || listEl.firstChild) : listEl.firstChild;
      } else if (e.key === "ArrowUp") {
        next = active ? (active.previousElementSibling || listEl.lastChild) : listEl.lastChild;
      } else if (e.key === "Enter" && active) {
        e.preventDefault();
        var idx = Array.prototype.indexOf.call(listEl.children, active);
        if (highlights[idx]) pick(highlights[idx]);
        return;
      } else if (e.key === "Escape") {
        hide();
        return;
      }
      if (next) {
        e.preventDefault();
        if (active) active.setAttribute("aria-selected", "false");
        next.setAttribute("aria-selected", "true");
      }
    });
  }

  /* ---------- Init ---------- */

  function init() {
    // Bottom nav
    $("nav-plan").addEventListener("click", function () { setTab("plan"); });
    $("nav-routes").addEventListener("click", function () { setTab("routes"); });
    $("nav-saved").addEventListener("click", function () { setTab("saved"); renderSaved(); });

    // Back to search
    var back = $("back-btn");
    if (back) back.addEventListener("click", function () {
      $("results-panel").hidden = true;
      $("map-panel").hidden = true;
      setBanner(null);
    });

    // Search form
    var sf = $("search-form");
    if (sf) sf.addEventListener("submit", planJourney);
    var swap = $("swap-btn");
    if (swap) swap.addEventListener("click", swapStops);

    // FROM/TO comboboxes (populate from UM_DATA; IDs stored in state)
    makeCombobox($("stop-from"), $("stop-from-list"), function (id) {
      state.fromId = id;
      updatePlanBtn();
    });
    makeCombobox($("stop-to"), $("stop-to-list"), function (id) {
      state.toId = id;
      updatePlanBtn();
    });

    // Demo time simulator — drives the `when` passed to UM_ENGINE.plan
    var ts = $("time-pill-select");
    if (ts) ts.addEventListener("change", function () {
      state.timePreset = ts.value;
      $("time-pill-label").textContent = timePresetLabel(ts.value);
      // Re-plan if a search is already showing
      if (!$("results-panel").hidden && state.fromId && state.toId) {
        planJourney({ preventDefault: function () {} });
      }
    });

    // Routes search
    var rs = $("routes-search-input");
    if (rs) rs.addEventListener("input", function () {
      renderRoutes(rs.value);
    });

    renderRoutes("");
    renderSaved();
    showTopLevel();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }

  return { init: init };
})();
