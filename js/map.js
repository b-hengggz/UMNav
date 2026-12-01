/* Bum map module (Dev B) — Leaflet + OSM, per-leg polylines in route colors.
   Route colors always come from UM_DATA (CONTRACT.md §3), never hardcoded. */

var UMMap = (function () {
  "use strict";

  var map = null;
  var routeLayer = null;   // polylines for the shown journey
  var stopLayer = null;    // markers for the shown journey's stops
  var offlineNoted = false;

  function isReady() {
    return typeof window.L !== "undefined" &&
           typeof UM_DATA !== "undefined" &&
           typeof UM_DATA.stops === "object";
  }

  function stopById(id) {
    return UM_DATA.stops[id] || null;
  }

  function routeById(id) {
    var lists = [UM_DATA.routes || [], UM_DATA.feeders || []];
    for (var i = 0; i < lists.length; i++) {
      for (var j = 0; j < lists[i].length; j++) {
        if (lists[i][j].id === id) return lists[i][j];
      }
    }
    return null;
  }

  /* Interpolate the ordered stop sequence a leg traverses between its
     board and alight stops, so the polyline follows the actual route path. */
  function legPath(leg) {
    var route = routeById(leg.route);
    var board = stopById(leg.boardStop);
    var alight = stopById(leg.alightStop);
    if (!route || !board || !alight) {
      return board && alight ? [[board.lat, board.lng], [alight.lat, alight.lng]] : [];
    }
    var seq = route.stops || [];
    var start = seq.indexOf(leg.boardStop);
    var end = seq.indexOf(leg.alightStop);
    if (start === -1 || end === -1) {
      return [[board.lat, board.lng], [alight.lat, alight.lng]];
    }
    var idxs = [];
    if (end >= start) {
      for (var i = start; i <= end; i++) idxs.push(seq[i]);
    } else {
      // loop route travelled "backwards": wrap around the loop
      for (var i2 = start; i2 < seq.length; i2++) idxs.push(seq[i2]);
      for (var i3 = 0; i3 <= end; i3++) idxs.push(seq[i3]);
    }
    var pts = [];
    idxs.forEach(function (id) {
      var s = stopById(id);
      if (s) pts.push([s.lat, s.lng]);
    });
    return pts;
  }

  function markerHtml(color) {
    return '<span class="map-marker" style="background:' + color + '"></span>';
  }

  function initMap() {
    if (!isReady() || map) return;
    map = L.map("map", { zoomControl: true, attributionControl: true });
    var tiles = L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
    }).addTo(map);
    // Graceful degradation: if tiles fail (offline demo), keep the vector layer usable
    tiles.on("tileerror", function () {
      if (offlineNoted) return;
      offlineNoted = true;
      var note = document.querySelector(".map-panel__offline");
      if (note) note.hidden = false;
    });
    routeLayer = L.layerGroup().addTo(map);
    stopLayer = L.layerGroup().addTo(map);
    map.setView([3.1209, 101.656], 14); // UM campus fallback center
  }

  /* Draw one journey: per-leg polylines in route colors + numbered stop markers.
     legs = [{ route, boardStop, alightStop, ... }] per CONTRACT.md §2. */
  function showJourney(legs) {
    if (!map) initMap();
    if (!map) return;
    routeLayer.clearLayers();
    stopLayer.clearLayers();

    var bounds = L.latLngBounds([]);
    var stopIdx = 0;

    legs.forEach(function (leg) {
      var route = routeById(leg.route);
      var color = route ? route.color : "#2f7fd1";
      var pts = legPath(leg);
      if (pts.length >= 2) {
        L.polyline(pts, { color: color, weight: 5, opacity: 0.85 })
          .addTo(routeLayer);
        pts.forEach(function (p) { bounds.extend(p); });
      }
    });

    // Numbered markers: board stops of each leg, then the final alight stop
    var stops = [];
    legs.forEach(function (leg) {
      stops.push({ id: leg.boardStop, n: ++stopIdx });
    });
    var last = legs[legs.length - 1];
    if (last) stops.push({ id: last.alightStop, n: ++stopIdx });

    stops.forEach(function (item) {
      var s = stopById(item.id);
      if (!s) return;
      var route = legs[0] ? routeById(legs[0].route) : null;
      var icon = L.divIcon({
        className: "",
        html: markerHtml(route ? route.color : "#2f7fd1"),
        iconSize: [14, 14],
        iconAnchor: [7, 7],
      });
      L.marker([s.lat, s.lng], { icon: icon, title: s.name })
        .bindPopup("<b>Stop " + item.n + "</b><br>" + s.name)
        .addTo(stopLayer);
      bounds.extend([s.lat, s.lng]);
    });

    if (bounds.isValid()) {
      map.fitBounds(bounds, { padding: [24, 24], maxZoom: 16 });
    }
  }

  return {
    initMap: initMap,
    isReady: isReady,
    showJourney: showJourney,
  };
})();
