import 'dart:math';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Standard areas for manual selection (FR-16: manual area selection)
  final List<String> availableAreas = [
    'All Areas',
    'Downtown / City Center',
    'Medical District',
    'Uptown Suburbs',
    'West Valley',
    'East Side Commercial Hub',
  ];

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
