import 'dart:math';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Standard Addis Ababa sub-cities for manual selection (FR-16: manual area selection)
  final List<String> availableAreas = [
    'All Areas',
    'Addis Ketema',
    'Akaki Kality',
    'Arada',
    'Bole',
    'Gullele',
    'Kirkos',
    'Kolfe Keranio',
    'Lemi Kura',
    'Lideta',
    'Nifas Silk-Lafto',
    'Yeka',
  ];

  static const Map<String, String> _amharicAreaNames = {
    'All Areas': 'ሁሉም አካባቢዎች',
    'Addis Ketema': 'አዲስ ከተማ',
    'Akaki Kality': 'አቃቂ ቃሊቲ',
    'Arada': 'አራዳ',
    'Bole': 'ቦሌ',
    'Gullele': 'ጉለሌ',
    'Kirkos': 'ቂርቆስ',
    'Kolfe Keranio': 'ኮልፌ ቀራንዮ',
    'Lemi Kura': 'ለሚ ኩራ',
    'Lideta': 'ልደታ',
    'Nifas Silk-Lafto': 'ንፋስ ስልክ ላፍቶ',
    'Yeka': 'የካ',
  };

  /// Returns pure Amharic name when [isAmharic] is true, or pure English otherwise.
  String localizedArea(String area, {required bool isAmharic}) {
    if (!isAmharic) return area;
    return _amharicAreaNames[area] ?? area;
  }

  String _currentSelectedArea = 'All Areas';
  bool _useGpsSimulation = true;

  // Simulated device coordinate (Downtown coordinates default)
  double deviceLatitude = 9.0227;
  double deviceLongitude = 38.7469;

  String get currentSelectedArea => _currentSelectedArea;
  bool get useGpsSimulation => _useGpsSimulation;

  void setSelectedArea(String area) {
    if (availableAreas.contains(area)) {
      _currentSelectedArea = area;
    }
  }

  bool addArea(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || availableAreas.contains(trimmed)) return false;
    availableAreas.add(trimmed);
    return true;
  }

  bool removeArea(String name) {
    if (name == 'All Areas') return false;
    final removed = availableAreas.remove(name);
    if (removed && _currentSelectedArea == name) {
      _currentSelectedArea = 'All Areas';
    }
    return removed;
  }

  void toggleGpsSimulation(bool enable) {
    _useGpsSimulation = enable;
  }

  /// Calculates approximate distance in kilometers using the Haversine formula
  double calculateDistance(double lat, double lon) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat - deviceLatitude);
    final dLon = _degToRad(lon - deviceLongitude);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(deviceLatitude)) *
            cos(_degToRad(lat)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  String formatDistance(double lat, double lon) {
    final dist = calculateDistance(lat, lon);
    if (dist < 1.0) {
      return '${(dist * 1000).toStringAsFixed(0)} m away';
    }
    return '${dist.toStringAsFixed(1)} km away';
  }

  double _degToRad(double deg) => deg * (pi / 180.0);
}
