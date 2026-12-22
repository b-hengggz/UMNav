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
  // Minutes from each stop to the next, one per gap (stops.length - 1).
  // From the UM infoboard ETAs. A route with segmentMin runs only in the
  // listed direction; null means rideMinPerSegment per stop, either way.
  final List<int>? segmentMin;
  const BusRoute(this.id, this.name, this.loop, this.stops, this.headwayMin,
      this.firstBus, this.lastBus, this.color, {this.segmentMin});
}

class UmRules {
  static const shuttleDays = [1, 2, 3, 4, 5]; // Mon–Fri (DateTime.weekday)
  static const breakStart = '12:30'; // lunch + Zohor/Friday prayers
  static const breakEnd = '14:30';
  static const transferBufferMin = 5;
  static const rideMinPerSegment = 4; // routes without segmentMin (feeders)
}

// Stop ids that share one physical stop with another id: the planner plans
// from and to the shared stop (see stops.dart).
const stopAliases = <String, String>{
  'kk3': 'kk7', // Kurshiah / Bestari / Za'ba RC
  'kk4': 'kk7',
  'kk8': 'kk10', // Kinabalu / Tun Ahmad Zaidi RC & FSKTM
};

// RapidKL stops a short walk from a stop, tried as well when a trip starts or
// ends there. T815 does not call at KK13 itself but at the UIA stops beside it.
const nearbyStops = <String, List<String>>{
  'kk13': ['uiaSelatan', 'uiaAisyah'],
  'mahsaAvenue': ['mahsaAvenueEast'],
};

// Stop order and minutes from the UM infoboard (Dec 2026). The minutes are
// the gaps between the board's ETAs; segments the board leaves out are
// marked "est.".
const shuttleRoutes = <BusRoute>[
  BusRoute('AB', 'Route AB (Clockwise)', true,
      ['umCentral', 'kk7', 'kk10', 'api', 'kk11', 'kk12', 'kk1', 'facultyEngineering', 'umCentral'],
      30, '07:30', '22:00', '#e63946',
      segmentMin: [1, 1, 3, 2, 1, 3, 3, 4]),
  // The board lists Faculty of Science after KK3/4/7, but drivers usually
  // skip it and drop off at UM Central, so it is left out.
  BusRoute('BA', 'Route BA (Anti-clockwise)', true,
      ['umCentral', 'pasum', 'kk5', 'api', 'kk10', 'academyMalayStudies', 'kk7', 'umCentral'],
      30, '07:30', '22:00', '#457b9d',
      segmentMin: [3, 4, 2, 3, 1, 1, 2]), // last gap est.
  BusRoute('C', 'Route C (Off-Campus)', true,
      ['umCentral', 'pasum', 'ktmAngkasapuri', 'pantaiPermai', 'bangsarSouth', 'facultyEngineering', 'umCentral'],
      30, '07:30', '22:00', '#2a9d8f',
      segmentMin: [3, 7, 2, 4, 7, 3]),
  BusRoute('D', 'Route D (Off-Campus)', true,
      ['umCentral', 'facultyEngineeringWest', 'internationalHouse', 'flatSS17', 'skSriDamai',
       'happyMansion', 'happyMansionGateA', 'shellSek17', 'perumahanSek16', 'kk13', 'umCentral'],
      30, '07:30', '22:00', '#e9c46a',
      segmentMin: [0, 6, 1, 1, 1, 1, 1, 2, 4, 4]),
  BusRoute('E', 'Route E (Off-Campus)', true,
      ['umCentral', 'kk9', 'facultyScience', 'umCentral'],
      30, '07:30', '22:00', '#f4a261',
      segmentMin: [3, 3, 1]), // last gap est.
  BusRoute('13', 'Route 13 (Off-Campus)', true, ['umCentral', 'kk13', 'umCentral'],
      30, '07:30', '22:00', '#8338ec',
      segmentMin: [3, 4]),
];

// Departures from UM Central (Mon–Fri), from the official JPPHB "Shuttle Bus
// Operation Schedule" (Oct 2024): every 30 min until 16:30, then 17:10,
// 17:40, and hourly in the evening. AB, BA and E also run at 18:00; C, D and
// 13 do not. The first five D and 13 trips start elsewhere (tripStarts below).
// C's first five start from Pantai Permai; the planner still treats those as
// UM Central.
// The planner skips departures inside the 12:30–14:30 break.
const _halfHourly = <String>[
  '07:30', '08:00', '08:30', '09:00', '09:30', '10:00', '10:30', '11:00',
  '11:30', '12:00', '12:30', '13:00', '13:30', '14:00', '14:30', '15:00',
  '15:30', '16:00', '16:30', '17:10', '17:40',
];
const _withSix = <String>[..._halfHourly, '18:00', '19:00', '20:00', '21:00', '22:00'];
const _noSix = <String>[..._halfHourly, '19:00', '20:00', '21:00', '22:00'];
const timetables = <String, List<String>>{
  'AB': _withSix,
  'BA': _withSix,
  'E': _withSix,
  'C': _noSix,
  'D': _noSix,
  '13': _noSix,
};

// Where the first five trips of the day (07:30–09:30) start, from the same
// schedule. Those trips run from here to UM Central, so the stops listed
// before this one are not served. D's times after International House come
// from the infoboard's minutes (segmentMin), not from the schedule.
const earlyTrips = 5;
const earlyTripStart = <String, String>{
  'D': 'internationalHouse',
  '13': 'kk13',
};

// RapidKL feeders — same shape, run daily. T815's real runs are in
// rapidkl_times.dart (its headway and segmentMin here are typical values), so
// it is offered all day; T789 is estimated and only covers breaks and weekends.
const feederRoutes = <BusRoute>[
  BusRoute('T789', 'RapidKL T789', true,
      ['lrtUniversiti', 'facultyEngineering', 'umCentral', 'dewanTunkuCanselor', 'pasum', 'klGateway', 'lrtUniversiti'],
      15, '06:30', '23:00', '#003d7c'),
  BusRoute('T815', 'RapidKL T815', true,
      ['mrtPhileo', 'uiaSelatan', 'mahsaAvenueEast', 'umCentral', 'pasum', 'kk12', 'kk5', 'kk11', 'kk10',
       'academyMalayStudies', 'kk7', 'umCentral', 'pasum', 'kk1', 'facultyEngineering', 'mahsaAvenue',
       'uiaAisyah', 'mrtPhileo'],
      20, '06:00', '23:30', '#fb5607',
      segmentMin: [4, 2, 3, 2, 2, 0, 1, 3, 1, 1, 1, 2, 2, 1, 3, 3, 4]),
];
