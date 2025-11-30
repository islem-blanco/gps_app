// lib/services/mock_location_service.dart
import 'dart:async';
import 'dart:math';
import 'package:latlong2/latlong.dart';
import '../models/location_data.dart';

class MockLocationService {
  final Random _random = Random();
  Timer? _timer;

  late LatLng restrictedCenter;
  late double maxAllowedDistance;
  LatLng _position = const LatLng(37.238, 9.873);
  double _angle = 0;
  final List<LatLng> _trail = [];
  DateTime? _startTime;
  int _updateCount = 0;

  final _controller = StreamController<LocationData>.broadcast();
  final _trailController = StreamController<List<LatLng>>.broadcast();

  Stream<LocationData> get stream => _controller.stream;
  Stream<List<LatLng>> get trailStream => _trailController.stream;

  void initializeWithRestrictedZone(LatLng center, double radius) {
    restrictedCenter = center;
    maxAllowedDistance = radius * 0.98; // petite marge
    _angle = _random.nextDouble() * 360;
    _position = _move(center, _angle, radius * 0.3);
    _trail.add(_position);
    _startTime = DateTime.now();
    _updateCount = 0;
    _emit();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _update());
  }

  void updateRestrictedZone(LatLng center, double radius) {
    restrictedCenter = center;
    maxAllowedDistance = radius * 0.98; // petite marge
  }

  void _update() {
    _updateCount++;
    _angle += 2 + _random.nextDouble() * 7;
    
    // Après 30 mises à jour (1 minute), permettre de sortir de la zone
    // La distance augmente progressivement pour sortir de la zone
    double maxDistance = maxAllowedDistance;
    if (_updateCount > 30) {
      // Permettre de sortir progressivement après 1 minute (30 * 2 secondes = 60 secondes)
      double extraDistance = (_updateCount - 30) * 50; // 50m de plus à chaque mise à jour
      maxDistance = maxAllowedDistance + extraDistance;
    }
    
    double targetDist = 100 + _random.nextDouble() * (maxDistance - 50);
    _position = _move(restrictedCenter, _angle, targetDist);
    
    if (_trail.length > 200) _trail.removeAt(0);
    _trail.add(_position);
    _emit();
  }

  void _emit() {
    _controller.add(LocationData(
      id: 'shepherd_001',
      latitude: _position.latitude,
      longitude: _position.longitude,
      speed: 2.0 + _random.nextDouble() * 2,
      timestamp: DateTime.now(),
      batteryLevel: 85,
      entityType: 'shepherd',
      name: 'user',
    ));
    _trailController.add(List.from(_trail));
  }

  LatLng _move(LatLng start, double angleDeg, double distM) {
    const R = 6371000.0;
    final lat1 = start.latitude * pi / 180;
    final lon1 = start.longitude * pi / 180;
    final brng = angleDeg * pi / 180;
    final lat2 = asin(sin(lat1) * cos(distM / R) + cos(lat1) * sin(distM / R) * cos(brng));
    final lon2 = lon1 + atan2(sin(brng) * sin(distM / R) * cos(lat1), cos(distM / R) - sin(lat1) * sin(lat2));
    return LatLng(lat2 * 180 / pi, lon2 * 180 / pi);
  }

  void dispose() {
    _timer?.cancel();
    _controller.close();
    _trailController.close();
  }
}