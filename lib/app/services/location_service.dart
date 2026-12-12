import 'package:geolocator/geolocator.dart';

import 'package:my_quran/app/services/geocoding_service.dart';

/// A resolved device position.
class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    this.name,
  });

  final double latitude;
  final double longitude;

  /// Reverse-geocoded place name, or null when it could not be resolved.
  final String? name;
}

/// Thin wrapper around geolocator that never throws for the common cases.
class LocationService {
  const LocationService({this._geocoding = const GeocodingService()});

  final GeocodingService _geocoding;

  /// Returns the current device location, or null when unavailable/denied.
  Future<DeviceLocation?> resolve() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final name = await _geocoding.reverse(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      return DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        name: name,
      );
    } catch (_) {
      return null;
    }
  }
}
