// UMNav data layer (Dev A) — stops. Single source of truth per CONTRACT.md.
// Stop IDs are immutable once agreed.
//
// Coordinates (Dec 2026) are the real bus-stop positions, not the buildings:
// RapidKL stops from the Prasarana GTFS feed on data.gov.my (stop code in
// the comment), UM shuttle-only stops from the OpenStreetMap stop nodes
// tagged with the shuttle routes (AB, BA, C, D, E).
//
// Shared stops (UM infoboard, Dec 2026): KK3, KK4 and KK7 are one shuttle
// stop, "Kurshiah / Bestari / Za'ba RC" (route id kk7), and KK8, KK10 and
// FSKTM are one stop, "Kinabalu / Tun Ahmad Zaidi RC" (route id kk10).
// kk3, kk4 and kk8 stay as ids so search still finds them; they sit on the
// shared stop and the planner treats them as aliases (stopAliases in
// routes.dart).

enum StopType { hub, college, faculty, transit, offcampus }

class Stop {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final StopType type;
  const Stop(this.id, this.name, this.lat, this.lng, this.type);
}

const stops = <String, Stop>{
  // Hubs & transit
  'umCentral': Stop('umCentral', 'UM Central', 3.12109, 101.65363, StopType.hub), // OSM, UM Central (AB/C/D/E)
  'lrtUniversiti': Stop('lrtUniversiti', 'LRT Universiti', 3.11401, 101.66221, StopType.transit), // GTFS KL1440
  'mrtPhileo': Stop('mrtPhileo', 'MRT Phileo Damansara', 3.12842, 101.64275, StopType.transit), // GTFS PJ823
  'dewanTunkuCanselor': Stop('dewanTunkuCanselor', 'Dewan Tunku Canselor', 3.12187, 101.65719, StopType.transit), // GTFS KL1107
  'pasum': Stop('pasum', 'PASUM', 3.12174, 101.65835, StopType.faculty), // GTFS KL1108
  'klGateway': Stop('klGateway', 'KL Gateway Mall', 3.11329, 101.66255, StopType.offcampus), // GTFS KL1397

  // Colleges (KK = Kolej Kediaman)
  'kk1': Stop('kk1', 'KK1', 3.11812, 101.65932, StopType.college), // GTFS KL1103
  'kk3': Stop('kk3', 'KK3', 3.12486, 101.65147, StopType.college), // alias of kk7 (shared stop)
  'kk4': Stop('kk4', 'KK4', 3.12486, 101.65147, StopType.college), // alias of kk7 (shared stop)
  'kk5': Stop('kk5', 'KK5', 3.12670, 101.65975, StopType.college), // GTFS KL2343
  'kk7': Stop('kk7', 'KK3 / KK4 / KK7', 3.12486, 101.65147, StopType.college), // OSM, Kurshiah / Bestari / Za'ba RC (KK3/4/7)
  'kk8': Stop('kk8', 'KK8', 3.12977, 101.65007, StopType.college), // alias of kk10 (shared stop)
  'kk9': Stop('kk9', 'KK9', 3.12019, 101.64633, StopType.college), // OSM, Tun Syed Zahiruddin RC (KK9)
  'kk10': Stop('kk10', 'KK8 / KK10 / FSKTM', 3.12977, 101.65007, StopType.college), // OSM, Kinabalu / Tun Ahmad Zaidi RC (KK8/10) & FSKTM
  'kk11': Stop('kk11', 'KK11', 3.12908, 101.66025, StopType.college), // OSM, Ungku Aziz RC (KK11)
  'kk12': Stop('kk12', 'KK12', 3.12458, 101.66028, StopType.college), // OSM, KK12 (AB)
  'kk13': Stop('kk13', 'KK13', 3.11878, 101.63965, StopType.college), // OSM, KK13 (D)

  // Faculties
  'facultyEngineering': Stop('facultyEngineering', 'Faculty of Engineering', 3.11908, 101.65559, StopType.faculty), // GTFS KL1104
  // Route D's first stop. OSM has a "Fakulti Kejuruteraan (Barat)" stop here;
  // to be confirmed on the ground in final checks.
  'facultyEngineeringWest': Stop('facultyEngineeringWest', 'Faculty of Engineering (West)', 3.11836, 101.65435, StopType.faculty), // OSM, Fakulti Kejuruteraan (Barat)
  'facultyScience': Stop('facultyScience', 'Faculty of Science', 3.12196, 101.65358, StopType.faculty), // OSM, Faculty of Science (E)
  'api': Stop('api', 'Academy of Islamic Studies (API)', 3.13181, 101.65867, StopType.faculty), // OSM, Academy of Islamic Studies (API)
  'academyMalayStudies': Stop('academyMalayStudies', 'Academy of Malay Studies', 3.12618, 101.65149, StopType.faculty), // OSM, Academy of Malay Studies (APM)

  // Off-campus
  'internationalHouse': Stop('internationalHouse', 'International House', 3.11978, 101.63684, StopType.offcampus), // OSM (D)
  'flatSS17': Stop('flatSS17', 'Flat SS17', 3.11980, 101.63435, StopType.offcampus), // OSM, Rapid Stop 1 (D)
  'skSriDamai': Stop('skSriDamai', 'SK Sri Damai', 3.12119, 101.63385, StopType.offcampus), // OSM, Padang SRK Sri Damai / SK Sri Damai (D)
  'happyMansion': Stop('happyMansion', 'PJ 219 Happy Mansion Apartment', 3.12345, 101.63406, StopType.offcampus), // OSM (D)
  'happyMansionGateA': Stop('happyMansionGateA', 'PJ 220 Happy Mansion Apartment Gate A', 3.12474, 101.63463, StopType.offcampus), // OSM, Happy Apartment Gate A (D)
  'shellSek17': Stop('shellSek17', 'PJ 233 Shell 17/22', 3.12473, 101.63676, StopType.offcampus), // OSM (D)
  'perumahanSek16': Stop('perumahanSek16', 'Perumahan Seksyen 16', 3.12373, 101.63998, StopType.offcampus), // OSM (D)
  'ktmAngkasapuri': Stop('ktmAngkasapuri', 'Angkasapuri', 3.11319, 101.67319, StopType.transit), // OSM (C)
  'pantaiPermai': Stop('pantaiPermai', 'Pantai Permai', 3.10723, 101.67185, StopType.offcampus), // GTFS KL1437
  'bangsarSouth': Stop('bangsarSouth', 'Bangsar South', 3.10892, 101.66800, StopType.offcampus), // GTFS KL1438
  'mahsaAvenue': Stop('mahsaAvenue', 'Mahsa Avenue', 3.11796, 101.64805, StopType.offcampus), // GTFS PJ260
  'mahsaAvenueEast': Stop('mahsaAvenueEast', 'Mahsa Avenue (towards UM)', 3.11702, 101.64978, StopType.offcampus), // GTFS PJ247
  // T815's stops for KK13: Selatan on the way into UM, Aisyah on the way out.
  'uiaSelatan': Stop('uiaSelatan', 'UIA PJ (Selatan) / KK13', 3.11880, 101.63911, StopType.offcampus), // GTFS PJ237
  'uiaAisyah': Stop('uiaAisyah', 'UIA Mahallah Aisyah', 3.11961, 101.64320, StopType.offcampus), // GTFS PJ239
};
