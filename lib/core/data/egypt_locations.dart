/// Egypt cities (governorates) and their districts/areas used for mandatory
/// user onboarding, profile editing, and Home feed location filtering.
const Map<String, List<String>> egyptCitiesAndAreas = {
  'Cairo': [
    'New Cairo (Fifth Settlement)',
    'Nasr City',
    'Maadi',
    'Zamalek',
    'Heliopolis',
    'Downtown Cairo',
    'Rehab City',
    'Madinaty',
    'Mokattam',
    'Sheraton',
    'Shoubra',
    'El Shorouk',
    'Badr City',
  ],
  'Giza': [
    'Sheikh Zayed',
    '6th of October',
    'Dokki',
    'Mohandessin',
    'Haram',
    'Faisal',
    'Smart Village',
    'Hadayek October',
    'Agouza',
  ],
  'Alexandria': [
    'Smouha',
    'Sidi Gaber',
    'Gleem',
    'San Stefano',
    'Stanley',
    'Miami',
    'Montaza',
    'Louran',
    'Borg El Arab',
  ],
  'Qalyubia': [
    'Obour City',
    'Banha',
    'Shubra El Kheima',
    'Qalyub',
  ],
  'Dakahlia': [
    'Mansoura',
    'Talkha',
    'Mit Ghamr',
    'New Mansoura',
  ],
  'Sharqia': [
    '10th of Ramadan',
    'Zagazig',
    'Belbeis',
  ],
  'Gharbia': [
    'Tanta',
    'El Mahalla El Kubra',
  ],
  'Monufia': [
    'Sadat City',
    'Shibin El Kom',
  ],
  'Beheira': [
    'Damanhour',
    'Kafr El Dawar',
  ],
  'Damietta': [
    'Damietta City',
    'New Damietta',
    'Ras El Bar',
  ],
  'Port Said': [
    'Al Sharq',
    'Port Fouad',
    'Al Zohour',
  ],
  'Ismailia': [
    'Ismailia City',
    'Fayed',
  ],
  'Suez': [
    'Suez City',
    'Ain Sokhna',
  ],
  'Red Sea': [
    'Hurghada',
    'El Gouna',
    'Safaga',
    'Marsa Alam',
  ],
  'South Sinai': [
    'Sharm El Sheikh',
    'Dahab',
    'Nuweiba',
  ],
  'Matrouh': [
    'Marsa Matrouh',
    'North Coast (Sahel)',
    'El Alamein',
  ],
  'Fayoum': ['Fayoum City', 'New Fayoum'],
  'Beni Suef': ['Beni Suef City', 'New Beni Suef'],
  'Minya': ['Minya City', 'New Minya'],
  'Assiut': ['Assiut City', 'New Assiut'],
  'Sohag': ['Sohag City', 'New Sohag'],
  'Qena': ['Qena City', 'Nag Hammadi'],
  'Luxor': ['Luxor City', 'Karnak'],
  'Aswan': ['Aswan City', 'New Aswan'],
  'Kafr El Sheikh': ['Kafr El Sheikh City', 'Desouk'],
};

List<String> get egyptCities => egyptCitiesAndAreas.keys.toList();

String formatEgyptLocation(String area, String city) => '$area, $city';

/// Parses `"Area, City"` into `(city, area)` when matching [egyptCitiesAndAreas].
(String?, String?) parseEgyptLocation(String? rawLocation) {
  final raw = (rawLocation ?? '').trim();
  if (raw.isEmpty) return (null, null);
  final parts = raw.split(',').map((s) => s.trim()).toList();
  if (parts.length >= 2) {
    final areaPart = parts.first;
    final cityPart = parts.last;
    for (final entry in egyptCitiesAndAreas.entries) {
      if (entry.key.toLowerCase() == cityPart.toLowerCase()) {
        final matchedArea = entry.value.firstWhere(
          (a) => a.toLowerCase() == areaPart.toLowerCase(),
          orElse: () => entry.value.first,
        );
        return (entry.key, matchedArea);
      }
    }
  }
  for (final entry in egyptCitiesAndAreas.entries) {
    if (entry.key.toLowerCase() == raw.toLowerCase()) {
      return (entry.key, null);
    }
    for (final area in entry.value) {
      if (area.toLowerCase() == raw.toLowerCase()) {
        return (entry.key, area);
      }
    }
  }
  return (null, null);
}
