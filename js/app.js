/* Bum app module (Dev B) — page flow, navigation, rendering.
   Sign-in is a visual mock only (zero-backend app per AGENTS.md). */

var UMApp = (function () {
  "use strict";

  var SESSION_KEY = "umtransit.session";
  var SAVED_KEY = "umtransit.saved";

  var state = {
    page: "plan",        // active app tab: plan | routes | saved
    signedIn: false,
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

  /* ---------- Session (mock) ---------- */

  function isSignedIn() {
    try { return localStorage.getItem(SESSION_KEY) === "1"; }
    catch (e) { return false; }
  }

  function signIn() {
    try { localStorage.setItem(SESSION_KEY, "1"); } catch (e) {}
    state.signedIn = true;
    renderShell();
  }

  function signOut() {
    try { localStorage.removeItem(SESSION_KEY); } catch (e) {}
    state.signedIn = false;
    renderShell();
  }

  /* ---------- Page flow ---------- */

  function showTopLevel() {
    $("page-onboarding").hidden = state.signedIn;
    $("page-signin").hidden = true;
    $("app").hidden = !state.signedIn;
    if (state.signedIn) {
      $("time-pill").hidden = false;
      setTab(state.page);
    } else {
      $("time-pill").hidden = true;
    }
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

  var SVG_BUS = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="3" width="16" height="14" rx="3"/><path d="M4 11h16M8 21l-2-4M16 21l2-4M7.5 14.5h.01M16.5 14.5h.01"/></svg>';
  var SVG_PIN = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 21s-7-5.3-7-11a7 7 0 0 1 14 0c0 5.7-7 11-7 11z"/><circle cx="12" cy="10" r="2.5"/></svg>';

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

    var routes = dataReady() ? UM_DATA.routes || [] : PLACEHOLDER_ROUTES;
    var q = (filter || "").trim().toLowerCase();

    var matches = routes.filter(function (r) {
      if (!q) return true;
      var hay = (r.name + " " + (r.sub || "") + " " + (r.path || (r.stops || []).join("→"))).toLowerCase();
      return hay.indexOf(q) !== -1;
    });

    list.textContent = "";
    matches.forEach(function (r) {
      var card = document.createElement("div");
      card.className = "route-card";

      var head = document.createElement("div");
      head.className = "route-card__head";
      var icon = document.createElement("span");
      icon.className = "route-card__icon";
      icon.innerHTML = SVG_BUS;
      var names = document.createElement("div");
      var nm = document.createElement("div");
      nm.className = "route-card__name";
      nm.textContent = r.name;
      var sub = document.createElement("div");
      sub.className = "route-card__sub";
      sub.textContent = r.sub || "";
      names.appendChild(nm);
      names.appendChild(sub);
      head.appendChild(icon);
      head.appendChild(names);
      card.appendChild(head);

      var path = document.createElement("p");
      path.className = "route-card__path";
      path.textContent = r.path || (r.stops || []).map(function (id) {
        var s = dataReady() ? UM_DATA.stops[id] : null;
        return s ? s.name : id;
      }).join(" → ");
      card.appendChild(path);

      var view = document.createElement("button");
      view.type = "button";
      view.className = "route-card__view";
      view.textContent = "View stops";
      view.setAttribute("aria-expanded", "false");
      var stopsPanel = document.createElement("div");
      stopsPanel.className = "route-card__stops";
      stopsPanel.hidden = true;
      view.addEventListener("click", function () {
        stopsPanel.hidden = !stopsPanel.hidden;
        view.setAttribute("aria-expanded", stopsPanel.hidden ? "false" : "true");
        if (!stopsPanel.childNodes.length) renderRouteStops(r, stopsPanel);
      });
      card.appendChild(view);
      card.appendChild(stopsPanel);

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

  function renderRouteStops(route, panel) {
    var parts = [];
    if (route.headwayMin) parts.push("Every " + route.headwayMin + " min");
    if (route.firstBus && route.lastBus) parts.push(route.firstBus + "–" + route.lastBus);
    var meta = document.createElement("p");
    meta.className = "route-card__meta";
    meta.textContent = parts.join(" · ");
    panel.appendChild(meta);

    var ol = document.createElement("ol");
    ol.className = "route-card__stoplist";
    (route.stops || []).forEach(function (id) {
      var s = dataReady() ? UM_DATA.stops[id] : null;
      var li = document.createElement("li");
      li.textContent = s ? s.name : id;
      ol.appendChild(li);
    });
    panel.appendChild(ol);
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
    var opts = null;
    var arriveToggle = $("arrive-by-toggle");
    if (arriveToggle && arriveToggle.checked) {
      // Arrive-by 9:00 AM on the (possibly simulated) service day
      var by = simulatedWhen();
      by.setHours(9, 0, 0, 0);
      opts = { arriveBy: by };
    }
    var journeys = UM_ENGINE.plan(state.fromId, state.toId, simulatedWhen(), opts);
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
    // Onboarding → app flow
    var gs = $("get-started-btn");
    if (gs) gs.addEventListener("click", signIn);
    var ha = $("have-account-btn");
    if (ha) ha.addEventListener("click", function () {
      $("page-onboarding").hidden = true;
      $("page-signin").hidden = false;
    });
    var sb = $("signin-back-btn");
    if (sb) sb.addEventListener("click", function () {
      $("page-signin").hidden = true;
      $("page-onboarding").hidden = false;
    });

    var form = $("signin-form");
    if (form) form.addEventListener("submit", function (e) {
      e.preventDefault();
      var email = $("signin-email").value.trim();
      var pw = $("signin-password").value;
      var err = $("signin-error");
      if (pw.length < 4) {
        err.textContent = "Please enter at least 4 characters (demo check).";
        err.hidden = false;
        return;
      }
      err.hidden = true;
      signIn();
    });

    // Bottom nav
    $("nav-plan").addEventListener("click", function () { setTab("plan"); });
    $("nav-routes").addEventListener("click", function () { setTab("routes"); });
    $("nav-saved").addEventListener("click", function () { setTab("saved"); renderSaved(); });

    // "UM students" tag acts as demo sign-out (long-press-free reset)
    var tag = document.querySelector(".app-header__tag");
    if (tag) {
      tag.title = "Tap to sign out (demo)";
      tag.style.cursor = "pointer";
      tag.addEventListener("click", signOut);
    }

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
    if (swap) swap.addEventListener("click", function () {
      var a = $("stop-from"), b = $("stop-to");
      var tmp = a.value; a.value = b.value; b.value = tmp;
      var tid = state.fromId; state.fromId = state.toId; state.toId = tid;
      updatePlanBtn();
    });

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

    state.signedIn = isSignedIn();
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
