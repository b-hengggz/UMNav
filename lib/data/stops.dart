// UMNav data layer (Dev A) — stops. Single source of truth per CONTRACT.md.
// Stop IDs are immutable once agreed.
//
// Coordinates (Dec 2026) are the real bus-stop positions, not the buildings:
// RapidKL stops from the Prasarana GTFS feed on data.gov.my (stop code in
// the comment), UM shuttle-only stops from the OpenStreetMap stop nodes
// tagged with the shuttle routes (AB, BA, C, D, E). The AB shuttle serves
// KK3, KK4 and KK7 from one shared stop; kk3 sits on it, kk4 on the RapidKL
// KK4 stop 40 m away and kk7 on the APM stop nearest Kolej Za'ba.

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
  'kk3': Stop('kk3', 'KK3', 3.12486, 101.65147, StopType.college), // OSM, KK3/4/7 shared stop
  'kk4': Stop('kk4', 'KK4', 3.12439, 101.65154, StopType.college), // GTFS KL2348
  'kk5': Stop('kk5', 'KK5', 3.12670, 101.65975, StopType.college), // GTFS KL2343
  'kk7': Stop('kk7', 'KK7', 3.12619, 101.65160, StopType.college), // GTFS KL2347 / APM stop
  'kk8': Stop('kk8', 'KK8', 3.12977, 101.65007, StopType.college), // OSM, KK8/10 & FSKTM (AB)
  'kk9': Stop('kk9', 'KK9', 3.12019, 101.64633, StopType.college), // OSM, KK9 (E)
  'kk10': Stop('kk10', 'KK10', 3.12987, 101.65052, StopType.college), // GTFS KL2345
  'kk12': Stop('kk12', 'KK12', 3.12458, 101.66028, StopType.college), // OSM, KK12 (AB)
  'kk13': Stop('kk13', 'KK13', 3.11878, 101.63965, StopType.college), // OSM, KK13 (D)

  // Faculties
  'facultyEngineering': Stop('facultyEngineering', 'Faculty of Engineering', 3.11908, 101.65559, StopType.faculty), // GTFS KL1104

  // Off-campus
  'internationalHouse': Stop('internationalHouse', 'International House', 3.11978, 101.63684, StopType.offcampus), // OSM (D)
  'happyMansion': Stop('happyMansion', 'Happy Mansion', 3.12345, 101.63406, StopType.offcampus), // OSM (D)
  'shellSek17': Stop('shellSek17', 'Shell Sek. 17', 3.12473, 101.63676, StopType.offcampus), // OSM (D)
  'ktmAngkasapuri': Stop('ktmAngkasapuri', 'KTM Angkasapuri', 3.11319, 101.67319, StopType.transit), // OSM (C)
  'pantaiPermai': Stop('pantaiPermai', 'Pantai Permai', 3.10723, 101.67185, StopType.offcampus), // GTFS KL1437
  'bangsarSouth': Stop('bangsarSouth', 'Bangsar South', 3.10892, 101.66800, StopType.offcampus), // GTFS KL1438
  'mahsaAvenue': Stop('mahsaAvenue', 'Mahsa Avenue', 3.11796, 101.64805, StopType.offcampus), // GTFS PJ260
};
