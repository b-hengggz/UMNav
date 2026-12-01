/* UMNav app module (Dev B) — UI state + rendering.
   Shell bootstrap only for now: panel switching and guarded wiring.
   Search results, timeline, and time simulator land with their own tasks. */

var UMApp = (function () {
  "use strict";

  function engineReady() {
    return typeof UM_ENGINE !== "undefined" &&
           typeof UM_ENGINE.plan === "function" &&
           typeof UM_DATA !== "undefined" &&
           typeof UM_DATA.stops === "object";
  }

  function init() {
    // Panel switching: back to search
    var backBtn = document.getElementById("back-btn");
    if (backBtn) {
      backBtn.addEventListener("click", function () {
        document.getElementById("search-panel").hidden = false;
        document.getElementById("results-panel").hidden = true;
        document.getElementById("map-panel").hidden = true;
      });
    }

    // Enable Plan button only when both stops are picked (wired in search task)
    var planBtn = document.getElementById("plan-btn");
    var form = document.getElementById("search-form");
    if (form) {
      form.addEventListener("submit", function (e) {
        e.preventDefault();
        if (planBtn && planBtn.disabled) return;
        if (!engineReady()) {
          var banner = document.getElementById("banner");
          if (banner) {
            banner.textContent =
              "Routing engine not loaded yet — Dev A's stub hasn't landed.";
            banner.classList.remove("banner--hidden");
          }
          return;
        }
        // Journey planning lands with the search + results task.
      });
    }

    if (typeof UMMap !== "undefined" && UMMap.isReady()) {
      UMMap.initMap();
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }

  return { init: init };
})();
