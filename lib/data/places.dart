// UMNav data layer (Dev A): campus places (faculties, residential colleges,
// libraries, food, rail stations, facilities). Additive: no stop or route
// changes. Coordinates are the centre of each named OpenStreetMap feature
// (© OpenStreetMap contributors, ODbL), checked against the campus map in
// December 2026. nearestStop and walkMin are straight-line distance to the
// closest stop in stops.dart at 80 m/min with a 1.3 path factor.

enum PlaceCategory { faculty, college, library, food, transit, facility }

class Place {
  final String id;
  final String name;
  final PlaceCategory category;
  final double lat;
  final double lng;
  final String nearestStop; // stop id in stops.dart
  final int walkMin;
  const Place(this.id, this.name, this.category, this.lat, this.lng,
      this.nearestStop, this.walkMin);
}

// dart format off
const places = <String, Place>{
  // faculty
  'fBuiltEnv': Place('fBuiltEnv', 'Faculty of Built Environment', PlaceCategory.faculty, 3.11633, 101.65520, 'facultyEngineering', 5),
  'fLanguages': Place('fLanguages', 'Faculty of Languages & Linguistics', PlaceCategory.faculty, 3.12243, 101.65092, 'kk4', 4),
  'fDentistry': Place('fDentistry', 'Faculty of Dentistry', PlaceCategory.faculty, 3.11123, 101.65319, 'facultyEngineering', 15),
  'fEducation': Place('fEducation', 'Faculty of Education', PlaceCategory.faculty, 3.12014, 101.65239, 'umCentral', 3),
  'fEngineering': Place('fEngineering', 'Faculty of Engineering', PlaceCategory.faculty, 3.11747, 101.65510, 'facultyEngineering', 3),
  'fBusinessEcon': Place('fBusinessEcon', 'Faculty of Business & Economics', PlaceCategory.faculty, 3.11860, 101.65275, 'umCentral', 5),
  'fCreativeArts': Place('fCreativeArts', 'Faculty of Creative Arts', PlaceCategory.faculty, 3.12114, 101.65700, 'dewanTunkuCanselor', 1),
  'fMedicine': Place('fMedicine', 'Faculty of Medicine', PlaceCategory.faculty, 3.11519, 101.65286, 'facultyEngineering', 9),
  'fPharmacy': Place('fPharmacy', 'Faculty of Pharmacy', PlaceCategory.faculty, 3.11529, 101.65187, 'mahsaAvenue', 8),
  'fScience': Place('fScience', 'Faculty of Science', PlaceCategory.faculty, 3.12411, 101.65381, 'kk4', 4),
  'fArtsSocSci': Place('fArtsSocSci', 'Faculty of Arts & Social Sciences', PlaceCategory.faculty, 3.12109, 101.65185, 'umCentral', 3),
  'fLaw': Place('fLaw', 'Faculty of Law', PlaceCategory.faculty, 3.11799, 101.66122, 'kk1', 3),
  'fComputerSci': Place('fComputerSci', 'Faculty of Computer Science & IT', PlaceCategory.faculty, 3.12841, 101.65049, 'kk8', 3),
  'fSportsSci': Place('fSportsSci', 'Faculty of Sports & Exercise Science', PlaceCategory.faculty, 3.13004, 101.65970, 'kk5', 6),
  'aIslamic': Place('aIslamic', 'Academy of Islamic Studies (API)', PlaceCategory.faculty, 3.13289, 101.65741, 'kk5', 12),
  'aMalay': Place('aMalay', 'Academy of Malay Studies (APM)', PlaceCategory.faculty, 3.12476, 101.65248, 'kk4', 2),
  'pasumCentre': Place('pasumCentre', 'Centre for Foundation Studies in Science (PASUM)', PlaceCategory.faculty, 3.12284, 101.65887, 'pasum', 2),
  'gsb': Place('gsb', 'Graduate School of Business', PlaceCategory.faculty, 3.11938, 101.65326, 'umCentral', 3),
  'ias': Place('ias', 'Institute for Advanced Studies', PlaceCategory.faculty, 3.12457, 101.65947, 'kk12', 1),
  // college
  'rcKK1': Place('rcKK1', 'KK1 Kolej Kediaman Pertama', PlaceCategory.college, 3.11741, 101.65938, 'kk1', 1),
  'rcKK2': Place('rcKK2', 'KK2 Kolej Kediaman Tuanku Bahiyah', PlaceCategory.college, 3.11764, 101.65723, 'kk1', 4),
  'rcKK3': Place('rcKK3', 'KK3 Kolej Kediaman Tuanku Kurshiah', PlaceCategory.college, 3.12409, 101.65046, 'kk4', 2),
  'rcKK4': Place('rcKK4', 'KK4 Kolej Kediaman Bestari', PlaceCategory.college, 3.12504, 101.64940, 'kk3', 4),
  'rcKK5': Place('rcKK5', 'KK5 Kolej Kediaman Dayasari', PlaceCategory.college, 3.12752, 101.65851, 'kk5', 3),
  'rcKK6': Place('rcKK6', 'KK6 Kolej Kediaman Ibnu Sina', PlaceCategory.college, 3.11500, 101.65503, 'facultyEngineering', 7),
  'rcKK7': Place('rcKK7', 'KK7 Kolej Kediaman Za\'ba', PlaceCategory.college, 3.12620, 101.65062, 'kk7', 2),
  'rcKK8': Place('rcKK8', 'KK8 Kolej Kediaman Kinabalu', PlaceCategory.college, 3.12990, 101.64932, 'kk8', 1),
  'rcKK9': Place('rcKK9', 'KK9 Kolej Kediaman Tun Syed Zahiruddin', PlaceCategory.college, 3.12119, 101.64545, 'kk9', 2),
  'rcKK10': Place('rcKK10', 'KK10 Kolej Kediaman Tun Ahmad Zaidi', PlaceCategory.college, 3.13110, 101.65038, 'kk10', 2),
  'rcKK11': Place('rcKK11', 'KK11 Kolej Kediaman Raja Ungku Aziz', PlaceCategory.college, 3.12952, 101.66087, 'kk5', 5),
  'rcKK12': Place('rcKK12', 'KK12 Kolej Kediaman Raja Dr. Nazrin Shah', PlaceCategory.college, 3.12540, 101.66069, 'kk12', 2),
  'rcKK13': Place('rcKK13', 'KK13 Kolej Kediaman Ke-13', PlaceCategory.college, 3.12035, 101.64030, 'kk13', 3),
  'intlHouse': Place('intlHouse', 'International House (Rumah Antarabangsa)', PlaceCategory.college, 3.11950, 101.63736, 'internationalHouse', 1),
  // library
  'libMain': Place('libMain', 'Main Library (Perpustakaan Utama)', PlaceCategory.library, 3.12036, 101.65406, 'umCentral', 2),
  'libZaba': Place('libZaba', 'Za\'ba Memorial Library', PlaceCategory.library, 3.11865, 101.65357, 'facultyEngineering', 4),
  'libLaw': Place('libLaw', 'Law Library', PlaceCategory.library, 3.11771, 101.66174, 'kk1', 4),
  'libMedical': Place('libMedical', 'T.J. Danaraj Medical Library', PlaceCategory.library, 3.11433, 101.65341, 'facultyEngineering', 9),
  'libBuiltEnv': Place('libBuiltEnv', 'Built Environment Library', PlaceCategory.library, 3.11617, 101.65544, 'facultyEngineering', 5),
  'libEducation': Place('libEducation', 'Faculty of Education Library', PlaceCategory.library, 3.12034, 101.65236, 'umCentral', 3),
  // food
  'foodPerdanasiswa': Place('foodPerdanasiswa', 'Kompleks Perdanasiswa food court', PlaceCategory.food, 3.12035, 101.65625, 'facultyEngineering', 3),
  'foodZus': Place('foodZus', 'ZUS Coffee (Main Library)', PlaceCategory.food, 3.12046, 101.65443, 'umCentral', 2),
  'foodHeShe': Place('foodHeShe', 'He & She Coffee (UM Central)', PlaceCategory.food, 3.12082, 101.65368, 'umCentral', 1),
  'foodNelsons': Place('foodNelsons', 'Nelson\'s (UM Central)', PlaceCategory.food, 3.12079, 101.65402, 'umCentral', 1),
  'foodRumahUniv': Place('foodRumahUniv', 'Rumah Universiti Cafeteria', PlaceCategory.food, 3.12237, 101.65720, 'dewanTunkuCanselor', 1),
  'foodKafeSains': Place('foodKafeSains', 'Kafe Sains (Faculty of Science)', PlaceCategory.food, 3.12471, 101.65442, 'kk4', 5),
  'foodUmec': Place('foodUmec', 'UMEC Foodbox', PlaceCategory.food, 3.12227, 101.65352, 'umCentral', 2),
  'foodEducation': Place('foodEducation', 'Faculty of Education Cafeteria', PlaceCategory.food, 3.12049, 101.65242, 'umCentral', 2),
  'foodKafeBahasa': Place('foodKafeBahasa', 'Kafe Bahasa (FLL)', PlaceCategory.food, 3.12298, 101.65048, 'kk4', 3),
  'foodEngineering': Place('foodEngineering', 'Faculty of Engineering Canteen', PlaceCategory.food, 3.11819, 101.65637, 'facultyEngineering', 2),
  'foodClove': Place('foodClove', 'Clove Cafe', PlaceCategory.food, 3.11794, 101.65571, 'facultyEngineering', 2),
  'foodAloha': Place('foodAloha', 'Aloha Cafe (FBE)', PlaceCategory.food, 3.11809, 101.65339, 'facultyEngineering', 4),
  'foodQBistro': Place('foodQBistro', 'Q Bistro (Faculty of Law)', PlaceCategory.food, 3.11825, 101.66173, 'kk1', 4),
  'foodPasum': Place('foodPasum', 'PASUM Cafe', PlaceCategory.food, 3.12378, 101.65905, 'kk12', 3),
  'foodAlumni': Place('foodAlumni', 'Alumni Cafe', PlaceCategory.food, 3.12328, 101.65967, 'kk12', 3),
  'foodMedicafe': Place('foodMedicafe', 'Medicafe (UMMC)', PlaceCategory.food, 3.11457, 101.65332, 'facultyEngineering', 9),
  'foodPakTam': Place('foodPakTam', 'Pak Tam food court (UMMC)', PlaceCategory.food, 3.11371, 101.65240, 'mahsaAvenue', 11),
  'foodKK1': Place('foodKK1', 'Buana Cafe KK1', PlaceCategory.food, 3.11678, 101.66036, 'kk1', 3),
  'foodKK2': Place('foodKK2', 'KK2 Cafeteria', PlaceCategory.food, 3.11777, 101.65783, 'kk1', 3),
  'foodKK4': Place('foodKK4', 'Selera Bestari KK4', PlaceCategory.food, 3.12547, 101.65017, 'kk3', 3),
  'foodKK5': Place('foodKK5', 'Kantin Griyasari KK5', PlaceCategory.food, 3.12832, 101.65907, 'kk5', 3),
  'foodKK8': Place('foodKK8', 'KK8 Cafeteria', PlaceCategory.food, 3.12975, 101.64861, 'kk8', 3),
  'foodKK10': Place('foodKK10', 'KK10 Cafeteria', PlaceCategory.food, 3.13108, 101.64964, 'kk8', 2),
  'foodKK11': Place('foodKK11', 'KK11 Cafeteria', PlaceCategory.food, 3.12944, 101.66105, 'kk5', 5),
  'foodKK12': Place('foodKK12', 'Foody Avenue Twelve (KK12)', PlaceCategory.food, 3.12560, 101.66119, 'kk12', 2),
  'foodKafeBuana': Place('foodKafeBuana', 'Kafe Buana (FSKTM)', PlaceCategory.food, 3.12877, 101.65115, 'kk10', 2),
  'klGatewayMall': Place('klGatewayMall', 'KL Gateway Mall', PlaceCategory.food, 3.11364, 101.66324, 'klGateway', 1),
  // transit
  'stnLrtUniversiti': Place('stnLrtUniversiti', 'LRT Universiti (KJ19)', PlaceCategory.transit, 3.11455, 101.66170, 'lrtUniversiti', 1),
  'stnLrtKerinchi': Place('stnLrtKerinchi', 'LRT Kerinchi (KJ18)', PlaceCategory.transit, 3.11549, 101.66850, 'ktmAngkasapuri', 9),
  'stnMrtPhileo': Place('stnMrtPhileo', 'MRT Phileo Damansara (KG12)', PlaceCategory.transit, 3.12922, 101.64296, 'mrtPhileo', 1),
  'stnKtmAngkasapuri': Place('stnKtmAngkasapuri', 'KTM Angkasapuri (KD02)', PlaceCategory.transit, 3.11269, 101.67344, 'ktmAngkasapuri', 1),
  // facility
  'dtc': Place('dtc', 'Dewan Tunku Canselor', PlaceCategory.facility, 3.12146, 101.65656, 'dewanTunkuCanselor', 1),
  'chancellery': Place('chancellery', 'Chancellery (Canselori)', PlaceCategory.facility, 3.12030, 101.65768, 'pasum', 3),
  'perdanasiswa': Place('perdanasiswa', 'Kompleks Perdanasiswa', PlaceCategory.facility, 3.12042, 101.65573, 'facultyEngineering', 2),
  'studentClinic': Place('studentClinic', 'Student Health Clinic', PlaceCategory.facility, 3.12182, 101.65259, 'umCentral', 2),
  'ummc': Place('ummc', 'UM Medical Centre (PPUM)', PlaceCategory.facility, 3.11250, 101.65458, 'facultyEngineering', 12),
  'ummcEmergency': Place('ummcEmergency', 'UMMC Trauma & Emergency', PlaceCategory.facility, 3.11225, 101.65205, 'mahsaAvenue', 13),
  'sportsCentre': Place('sportsCentre', 'UM Sports Centre', PlaceCategory.facility, 3.13016, 101.65927, 'kk5', 6),
  'umArena': Place('umArena', 'UM Arena', PlaceCategory.facility, 3.13095, 101.65883, 'kk5', 8),
  'pool': Place('pool', 'Sports Centre Swimming Pool', PlaceCategory.facility, 3.12882, 101.65958, 'kk5', 4),
  'examHall': Place('examHall', 'Examination Hall', PlaceCategory.facility, 3.11519, 101.65880, 'kk1', 5),
  'ptm': Place('ptm', 'IT Centre (PTM)', PlaceCategory.facility, 3.12327, 101.65156, 'kk4', 2),
  'mosque': Place('mosque', 'Masjid Ar-Rahman', PlaceCategory.facility, 3.11792, 101.66277, 'kk1', 6),
  'rimbaIlmu': Place('rimbaIlmu', 'Rimba Ilmu Botanical Garden', PlaceCategory.facility, 3.12996, 101.65708, 'kk5', 8),
  'tasikVarsiti': Place('tasikVarsiti', 'Tasik Varsiti', PlaceCategory.facility, 3.11924, 101.65748, 'facultyEngineering', 3),
  'museumAsianArt': Place('museumAsianArt', 'Museum of Asian Art', PlaceCategory.facility, 3.11820, 101.65318, 'facultyEngineering', 5),
  'museumGeology': Place('museumGeology', 'Geology Museum', PlaceCategory.facility, 3.12229, 101.65241, 'umCentral', 3),
  'artGallery': Place('artGallery', 'UM Art Gallery', PlaceCategory.facility, 3.12033, 101.65435, 'umCentral', 2),
  'gateKL': Place('gateKL', 'KL Gate', PlaceCategory.facility, 3.11873, 101.66278, 'kk1', 6),
  'gatePJ': Place('gatePJ', 'PJ Gate', PlaceCategory.facility, 3.11588, 101.65125, 'mahsaAvenue', 7),
  'gateJalanElmu': Place('gateJalanElmu', 'Jalan Elmu Gate', PlaceCategory.facility, 3.11881, 101.65117, 'mahsaAvenue', 6),
};
// dart format on
