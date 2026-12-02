// UMNav data layer (Dev A) — routes, feeders, rules.
// NewGen UM Bus Guide: Route D = International House loop, Route E = KK9.

class BusRoute {
  final String id;
  final String name;
  final bool loop;
  final List<String> stops; // ordered stop sequence (direction of travel as listed)
  final int headwayMin;
  final String firstBus;
  final String lastBus;
  final String color; // hex, used by map polylines and badges
  const BusRoute(this.id, this.name, this.loop, this.stops, this.headwayMin,
      this.firstBus, this.lastBus, this.color);
}

class UmRules {
  static const shuttleDays = [1, 2, 3, 4, 5]; // Mon–Fri (DateTime.weekday)
  static const breakStart = '12:30'; // lunch + Zohor/Friday prayers
  static const breakEnd = '14:30';
  static const transferBufferMin = 5;
  static const rideMinPerSegment = 4;
}

const shuttleRoutes = <BusRoute>[
  BusRoute('AB', 'Route AB (Clockwise)', true,
      ['umCentral', 'kk3', 'kk4', 'kk7', 'kk8', 'kk10', 'kk5', 'kk12', 'kk1', 'umCentral'],
      30, '07:30', '22:00', '#e63946'),
  BusRoute('BA', 'Route BA (Anti-clockwise)', true,
      ['umCentral', 'kk5', 'kk12', 'kk8', 'kk10', 'kk3', 'kk4', 'kk7', 'facultyEngineering', 'umCentral'],
      30, '07:30', '22:00', '#457b9d'),
  BusRoute('C', 'Route C (Off-Campus)', true,
      ['umCentral', 'ktmAngkasapuri', 'pantaiPermai', 'bangsarSouth', 'umCentral'],
      30, '07:30', '22:00', '#2a9d8f'),
  BusRoute('D', 'Route D (Off-Campus)', true,
      ['umCentral', 'internationalHouse', 'happyMansion', 'shellSek17', 'umCentral'],
      30, '07:30', '22:00', '#e9c46a'),
  BusRoute('E', 'Route E (Off-Campus)', true, ['umCentral', 'kk9', 'umCentral'],
      30, '07:30', '22:00', '#f4a261'),
  BusRoute('13', 'Route 13 (Off-Campus)', true, ['umCentral', 'kk13', 'umCentral'],
      30, '07:30', '22:00', '#8338ec'),
];

// RapidKL feeders — same shape, run daily (weekend/break fallback services).
const feederRoutes = <BusRoute>[
  BusRoute('T789', 'RapidKL T789', true,
      ['lrtUniversiti', 'facultyEngineering', 'umCentral', 'dewanTunkuCanselor', 'pasum', 'klGateway', 'lrtUniversiti'],
      15, '06:30', '23:00', '#003d7c'),
  BusRoute('T815', 'RapidKL T815', true,
      ['mrtPhileo', 'kk13', 'mahsaAvenue', 'umCentral', 'kk5', 'kk12', 'kk8', 'kk10', 'kk3', 'kk4', 'kk7', 'facultyEngineering', 'mrtPhileo'],
      15, '06:30', '23:00', '#fb5607'),
];
