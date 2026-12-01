// UMNav data layer (Dev A) — stops. Single source of truth per CONTRACT.md.
// Stop IDs are immutable once agreed.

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
  'umCentral': Stop('umCentral', 'UM Central', 3.12090, 101.65600, StopType.hub),
  'lrtUniversiti': Stop('lrtUniversiti', 'LRT Universiti', 3.12430, 101.64890, StopType.transit),
  'mrtPhileo': Stop('mrtPhileo', 'MRT Phileo Damansara', 3.12510, 101.66760, StopType.transit),
  'dewanTunkuCanselor': Stop('dewanTunkuCanselor', 'Dewan Tunku Canselor', 3.12110, 101.65830, StopType.transit),
  'pasum': Stop('pasum', 'PASUM', 3.11660, 101.64930, StopType.faculty),
  'klGateway': Stop('klGateway', 'KL Gateway Mall', 3.11770, 101.64830, StopType.offcampus),

  // Colleges (KK = Kolej Kediaman)
  'kk1': Stop('kk1', 'KK1', 3.12680, 101.65330, StopType.college),
  'kk3': Stop('kk3', 'KK3', 3.12830, 101.65430, StopType.college),
  'kk4': Stop('kk4', 'KK4', 3.12780, 101.65530, StopType.college),
  'kk5': Stop('kk5', 'KK5', 3.11480, 101.66000, StopType.college),
  'kk7': Stop('kk7', 'KK7', 3.12640, 101.65220, StopType.college),
  'kk8': Stop('kk8', 'KK8', 3.12490, 101.66180, StopType.college),
  'kk9': Stop('kk9', 'KK9', 3.11790, 101.66350, StopType.college),
  'kk10': Stop('kk10', 'KK10', 3.12530, 101.66300, StopType.college),
  'kk12': Stop('kk12', 'KK12', 3.11440, 101.65870, StopType.college),
  'kk13': Stop('kk13', 'KK13', 3.11330, 101.66920, StopType.college),

  // Faculties
  'facultyEngineering': Stop('facultyEngineering', 'Faculty of Engineering', 3.12290, 101.65750, StopType.faculty),

  // Off-campus
  'internationalHouse': Stop('internationalHouse', 'International House', 3.11520, 101.65130, StopType.offcampus),
  'happyMansion': Stop('happyMansion', 'Happy Mansion', 3.12190, 101.66430, StopType.offcampus),
  'shellSek17': Stop('shellSek17', 'Shell Sek. 17', 3.12490, 101.67020, StopType.offcampus),
  'ktmAngkasapuri': Stop('ktmAngkasapuri', 'KTM Angkasapuri', 3.12080, 101.64980, StopType.transit),
  'pantaiPermai': Stop('pantaiPermai', 'Pantai Permai', 3.11430, 101.64570, StopType.offcampus),
  'bangsarSouth': Stop('bangsarSouth', 'Bangsar South', 3.11050, 101.65270, StopType.offcampus),
  'mahsaAvenue': Stop('mahsaAvenue', 'Mahsa Avenue', 3.12100, 101.66640, StopType.offcampus),
};
