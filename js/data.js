/* UMNav data layer (Dev A) — stops, routes, feeders, UM rules.
   Single source of truth per CONTRACT.md §1. Stop IDs are immutable once agreed. */

var UM_DATA = (function () {
  "use strict";

  var stops = {
    // Hubs & transit
    umCentral:        { id: "umCentral",        name: "UM Central",              lat: 3.12090, lng: 101.65600, type: "hub" },
    lrtUniversiti:    { id: "lrtUniversiti",    name: "LRT Universiti",          lat: 3.12430, lng: 101.64890, type: "transit" },
    mrtPhileo:        { id: "mrtPhileo",        name: "MRT Phileo Damansara",    lat: 3.12510, lng: 101.66760, type: "transit" },
    dewanTunkuCanselor:{ id: "dewanTunkuCanselor", name: "Dewan Tunku Canselor", lat: 3.12110, lng: 101.65830, type: "transit" },
    pasum:            { id: "pasum",            name: "PASUM",                   lat: 3.11660, lng: 101.64930, type: "faculty" },
    klGateway:        { id: "klGateway",        name: "KL Gateway Mall",         lat: 3.11770, lng: 101.64830, type: "offcampus" },

    // Colleges (KK = Kolej Kediaman)
    kk1: { id: "kk1",  name: "KK1",  lat: 3.12680, lng: 101.65330, type: "college" },
    kk3: { id: "kk3",  name: "KK3",  lat: 3.12830, lng: 101.65430, type: "college" },
    kk4: { id: "kk4",  name: "KK4",  lat: 3.12780, lng: 101.65530, type: "college" },
    kk5: { id: "kk5",  name: "KK5",  lat: 3.11480, lng: 101.66000, type: "college" },
    kk7: { id: "kk7",  name: "KK7",  lat: 3.12640, lng: 101.65220, type: "college" },
    kk8: { id: "kk8",  name: "KK8",  lat: 3.12490, lng: 101.66180, type: "college" },
    kk9: { id: "kk9",  name: "KK9",  lat: 3.11790, lng: 101.66350, type: "college" },
    kk10:{ id: "kk10", name: "KK10", lat: 3.12530, lng: 101.66300, type: "college" },
    kk12:{ id: "kk12", name: "KK12", lat: 3.11440, lng: 101.65870, type: "college" },
    kk13:{ id: "kk13", name: "KK13", lat: 3.11330, lng: 101.66920, type: "college" },

    // Faculties
    facultyEngineering: { id: "facultyEngineering", name: "Faculty of Engineering", lat: 3.12290, lng: 101.65750, type: "faculty" },

    // Off-campus
    internationalHouse: { id: "internationalHouse", name: "International House", lat: 3.11520, lng: 101.65130, type: "offcampus" },
    happyMansion:       { id: "happyMansion",       name: "Happy Mansion",       lat: 3.12190, lng: 101.66430, type: "offcampus" },
    shellSek17:         { id: "shellSek17",         name: "Shell Sek. 17",       lat: 3.12490, lng: 101.67020, type: "offcampus" },
    ktmAngkasapuri:     { id: "ktmAngkasapuri",     name: "KTM Angkasapuri",     lat: 3.12080, lng: 101.64980, type: "transit" },
    pantaiPermai:       { id: "pantaiPermai",       name: "Pantai Permai",       lat: 3.11430, lng: 101.64570, type: "offcampus" },
    bangsarSouth:       { id: "bangsarSouth",       name: "Bangsar South",       lat: 3.11050, lng: 101.65270, type: "offcampus" },
    mahsaAvenue:        { id: "mahsaAvenue",        name: "Mahsa Avenue",        lat: 3.12100, lng: 101.66640, type: "offcampus" },
  };

  // NewGen UM Bus Guide: Route D = International House loop, Route E = KK9.
  var shuttleHours = { firstBus: "07:30", lastBus: "22:00" };

  var routes = [
    {
      id: "AB", name: "Route AB (Clockwise)", loop: true,
      stops: ["umCentral", "kk3", "kk4", "kk7", "kk8", "kk10", "kk5", "kk12", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#e63946",
    },
    {
      id: "BA", name: "Route BA (Anti-clockwise)", loop: true,
      stops: ["umCentral", "kk5", "kk12", "kk8", "kk10", "kk3", "kk4", "kk7", "facultyEngineering", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#457b9d",
    },
    {
      id: "C", name: "Route C (Off-Campus)", loop: true,
      stops: ["umCentral", "ktmAngkasapuri", "pantaiPermai", "bangsarSouth", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#2a9d8f",
    },
    {
      id: "D", name: "Route D (Off-Campus)", loop: true,
      stops: ["umCentral", "internationalHouse", "happyMansion", "shellSek17", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#e9c46a",
    },
    {
      id: "E", name: "Route E (Off-Campus)", loop: true,
      stops: ["umCentral", "kk9", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#f4a261",
    },
    {
      id: "13", name: "Route 13 (Off-Campus)", loop: true,
      stops: ["umCentral", "kk13", "umCentral"],
      headwayMin: 30, firstBus: "07:30", lastBus: "22:00", color: "#8338ec",
    },
  ];

  var feeders = [
    {
      id: "T789", name: "RapidKL T789", loop: true,
      stops: ["lrtUniversiti", "facultyEngineering", "umCentral", "dewanTunkuCanselor", "pasum", "klGateway", "lrtUniversiti"],
      headwayMin: 15, firstBus: "06:30", lastBus: "23:00", color: "#003d7c",
    },
    {
      id: "T815", name: "RapidKL T815", loop: true,
      stops: ["mrtPhileo", "kk13", "mahsaAvenue", "umCentral", "kk5", "kk12", "kk8", "kk10", "kk3", "kk4", "kk7", "facultyEngineering", "mrtPhileo"],
      headwayMin: 15, firstBus: "06:30", lastBus: "23:00", color: "#fb5607",
    },
  ];

  return {
    stops: stops,
    routes: routes,
    feeders: feeders,
    rules: {
      shuttleDays: [1, 2, 3, 4, 5],       // Mon–Fri (JS Date.getDay())
      breakWindow: ["12:30", "14:30"],    // lunch + Zohor/Friday prayers
      transferBufferMin: 5,
      rideMinPerSegment: 4,
    },
  };
})();
