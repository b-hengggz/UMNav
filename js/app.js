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

  /* ---------- Search wiring (populated when UM_DATA lands) ---------- */

  function updatePlanBtn() {
    var btn = $("plan-btn");
    if (btn) btn.disabled = !(state.fromId && state.toId);
  }

  function planJourney(e) {
    e.preventDefault();
    var banner = $("banner");
    if (!engineReady()) {
      if (banner) {
        banner.textContent =
          "Routing engine not loaded yet — Dev A's stub hasn't landed.";
        banner.classList.remove("banner--hidden");
      }
      return;
    }
    // Journey planning + result cards land with the search/results task.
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
