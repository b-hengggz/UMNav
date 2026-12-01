/* UMNav map module (Dev B) — Leaflet + OSM, polylines in route colors.
   No-ops until Dev A's data + engine land; initMap() is called by app.js. */

var UMMap = (function () {
  "use strict";

  var map = null;
  var routeLayer = null;

  function isReady() {
    return typeof window.L !== "undefined" &&
           typeof UM_DATA !== "undefined" &&
           typeof UM_DATA.stops === "object";
  }

  function initMap() {
    if (!isReady() || map) return;
    map = L.map("map", { zoomControl: true, attributionControl: true });
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
    }).addTo(map);
    routeLayer = L.layerGroup().addTo(map);
    map.setView([3.1209, 101.6560], 14); // UM campus fallback center
  }

  return {
    initMap: initMap,
    isReady: isReady,
  };
})();
