// lib/main.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'services/mock_location_service.dart';
import 'widgets/tracking_map_widget.dart';
import 'models/location_data.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Custom Geofencing',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.red,
        useMaterial3: true,
      ),
      home: const ZoneSelectionScreen(),
    );
  }
}

class ZoneSelectionScreen extends StatefulWidget {
  const ZoneSelectionScreen({super.key});
  @override
  State<ZoneSelectionScreen> createState() => _ZoneSelectionScreenState();
}

class _ZoneSelectionScreenState extends State<ZoneSelectionScreen> {
  LatLng? selectedCenter;
  LatLng? currentPosition;
  double selectedRadius = 1000;
  bool isLoadingLocation = false;
  String? locationError;

  final MapController _mapController = MapController();
  final List<double> radiusOptions = [500, 800, 1000, 1500, 2000];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      isLoadingLocation = true;
      locationError = null;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permission denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permission permanently denied');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        currentPosition = LatLng(position.latitude, position.longitude);
        isLoadingLocation = false;
      });

      _mapController.move(currentPosition!, 15.0);
    } catch (e) {
      setState(() {
        locationError = e.toString();
        isLoadingLocation = false;
        currentPosition = const LatLng(36.8065, 10.1815); // Default: Tunis
      });
    }
  }

  void _useCurrentLocation() {
    if (currentPosition != null) {
      setState(() {
        selectedCenter = currentPosition;
      });
      _mapController.move(currentPosition!, 15.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Choose Restricted Area"),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: isLoadingLocation ? null : _getCurrentLocation,
            tooltip: "Refresh my location",
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              onTap: (_, latlng) {
                setState(() => selectedCenter = latlng);
              },
              initialCenter: currentPosition ?? const LatLng(36.8065, 10.1815),
              initialZoom: 12,
              minZoom: 5,
              maxZoom: 19,
              // ZOOM PARFAIT AVEC MOLETTE PC
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.drag | 
                       InteractiveFlag.pinchZoom | 
                       InteractiveFlag.doubleTapZoom |
                       InteractiveFlag.scrollWheelZoom, // Zoom molette explicite
                scrollWheelVelocity: 0.005, // Sensibilité optimale
                pinchZoomWinGestures: MultiFingerGesture.pinchZoom,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.example.app',
              ),

              // Selected restricted area
              if (selectedCenter != null)
                CircleLayer(circles: [
                  CircleMarker(
                    point: selectedCenter!,
                    radius: selectedRadius,
                    useRadiusInMeter: true,
                    color: Colors.red.withAlpha(50),
                    borderColor: Colors.red,
                    borderStrokeWidth: 4,
                  ),
                  CircleMarker(
                    point: selectedCenter!,
                    radius: selectedRadius * 0.9,
                    useRadiusInMeter: true,
                    color: Colors.orange.withAlpha(40),
                    borderColor: Colors.orange,
                    borderStrokeWidth: 3,
                  ),
                ]),

              // Markers
              MarkerLayer(markers: [
                // Current user position
                if (currentPosition != null)
                  Marker(
                    point: currentPosition!,
                    width: 80,
                    height: 80,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue.withAlpha(200),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withAlpha(100),
                            blurRadius: 10,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person_pin,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),

                // Center of restricted area
                if (selectedCenter != null)
                  Marker(
                    point: selectedCenter!,
                    width: 60,
                    height: 60,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 50,
                    ),
                  ),
              ]),
            ],
          ),

          // Loading indicator
          if (isLoadingLocation)
            Container(
              color: Colors.black.withAlpha(100),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text("Getting your location..."),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Location error message
          if (locationError != null && !isLoadingLocation)
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Card(
                color: Colors.orange.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          "Location unavailable. Tap the map to choose your position.",
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => locationError = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Control panel
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Card(
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // "Use my location" button
                    if (currentPosition != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.gps_fixed),
                          label: const Text("Use my current location"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _useCurrentLocation,
                        ),
                      ),

                    const Divider(),

                    const Text(
                      "Restricted area radius:",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      children: radiusOptions.map((r) {
                        return ChoiceChip(
                          label: Text("${r.toInt()} m"),
                          selected: selectedRadius == r,
                          onSelected: (_) => setState(() => selectedRadius = r),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Instructions
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 20, color: Colors.blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              selectedCenter == null
                                  ? "Tap the map to place the restricted area"
                                  : "Area selected! Start tracking",
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Start tracking button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle),
                        label: const Text("Start tracking with this area"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: selectedCenter == null
                            ? null
                            : () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TrackingScreen(
                                      restrictedCenter: selectedCenter!,
                                      maxRadius: selectedRadius,
                                      userPosition: currentPosition,
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Edit zone dialog
class _EditZoneDialog extends StatefulWidget {
  final LatLng initialCenter;
  final double initialRadius;
  final List<double> radiusOptions;
  final Function(LatLng, double) onSave;

  const _EditZoneDialog({
    required this.initialCenter,
    required this.initialRadius,
    required this.radiusOptions,
    required this.onSave,
  });

  @override
  State<_EditZoneDialog> createState() => _EditZoneDialogState();
}

class _EditZoneDialogState extends State<_EditZoneDialog> {
  late LatLng tempCenter;
  late double tempRadius;
  late MapController mapController;
  bool _mapInitialized = false;

  @override
  void initState() {
    super.initState();
    tempCenter = widget.initialCenter;
    tempRadius = widget.initialRadius;
    mapController = MapController();
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mapInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          mapController.move(tempCenter, 14);
          _mapInitialized = true;
        }
      });
    }

    return AlertDialog(
      title: const Text('Edit Restricted Area'),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.9,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tap the map to move the center of the restricted area',
                style: TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 300,
                child: FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    onTap: (_, latlng) {
                      setState(() {
                        tempCenter = latlng;
                      });
                      mapController.move(latlng, mapController.camera.zoom);
                    },
                    initialCenter: tempCenter,
                    initialZoom: 14,
                    minZoom: 5,
                    maxZoom: 19,
                    // ZOOM PARFAIT AVEC MOLETTE PC
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.drag | 
                             InteractiveFlag.pinchZoom | 
                             InteractiveFlag.doubleTapZoom |
                             InteractiveFlag.scrollWheelZoom,
                      scrollWheelVelocity: 0.005,
                      pinchZoomWinGestures: MultiFingerGesture.pinchZoom,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.example.app',
                    ),
                    CircleLayer(circles: [
                      CircleMarker(
                        point: tempCenter,
                        radius: tempRadius,
                        useRadiusInMeter: true,
                        color: Colors.red.withAlpha(50),
                        borderColor: Colors.red,
                        borderStrokeWidth: 4,
                      ),
                    ]),
                    MarkerLayer(markers: [
                      Marker(
                        point: tempCenter,
                        width: 60,
                        height: 60,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 50,
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Restricted area radius:",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                children: widget.radiusOptions.map((r) {
                  return ChoiceChip(
                    label: Text("${r.toInt()} m"),
                    selected: tempRadius == r,
                    onSelected: (_) => setState(() => tempRadius = r),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onSave(tempCenter, tempRadius);
            Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// Tracking screen
class TrackingScreen extends StatefulWidget {
  final LatLng restrictedCenter;
  final double maxRadius;
  final LatLng? userPosition;

  const TrackingScreen({
    super.key,
    required this.restrictedCenter,
    required this.maxRadius,
    this.userPosition,
  });

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final service = MockLocationService();
  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<LocationData>? _shepherdSubscription;
  LatLng? currentUserPosition;
  bool isOutsideZone = false;

  late LatLng restrictedCenter;
  late double maxRadius;
  final List<double> radiusOptions = [500, 800, 1000, 1500, 2000];

  @override
  void initState() {
    super.initState();
    currentUserPosition = widget.userPosition;
    restrictedCenter = widget.restrictedCenter;
    maxRadius = widget.maxRadius;
    service.initializeWithRestrictedZone(restrictedCenter, maxRadius);
    _startLocationTracking();
    _startShepherdTracking();
  }

  void _startShepherdTracking() {
    _shepherdSubscription = service.stream.listen((locationData) {
      final shepherdPos = LatLng(locationData.latitude, locationData.longitude);
      _checkIfOutsideZone(shepherdPos);
    });
  }

  void _startLocationTracking() async {
    try {
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((Position position) {
        setState(() {
          currentUserPosition = LatLng(position.latitude, position.longitude);
        });
        _checkIfOutsideZone(currentUserPosition!);
      });
    } catch (e) {
      debugPrint("Location tracking error: $e");
    }
  }

  double _calculateDistance(LatLng p1, LatLng p2) {
    return Geolocator.distanceBetween(
      p1.latitude,
      p1.longitude,
      p2.latitude,
      p2.longitude,
    );
  }

  void _checkIfOutsideZone(LatLng userPos) {
    final distance = _calculateDistance(userPos, restrictedCenter);
    final wasOutside = isOutsideZone;
    final nowOutside = distance > maxRadius;

    setState(() => isOutsideZone = nowOutside);

    if (nowOutside && !wasOutside) {
      _showAlert(distance);
    }
  }

  void _showAlert(double distance) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.red.shade50,
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 60),
        title: const Text(
          'RESTRICTED AREA ALERT',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'You have left the authorized area!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Distance from center:'),
                      Text('${distance.toInt()} m',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Allowed radius:'),
                      Text('${maxRadius.toInt()} m', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Exceeded by:'),
                      Text('${(distance - maxRadius).toInt()} m',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('You are outside the authorized area',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("I understand")),
        ],
      ),
    );
  }

  @override
  void dispose() {
    service.dispose();
    _positionSubscription?.cancel();
    _shepherdSubscription?.cancel();
    super.dispose();
  }

  void _showEditZoneDialog() {
    showDialog(
      context: context,
      builder: (_) => _EditZoneDialog(
        initialCenter: restrictedCenter,
        initialRadius: maxRadius,
        radiusOptions: radiusOptions,
        onSave: (newCenter, newRadius) {
          setState(() {
            restrictedCenter = newCenter;
            maxRadius = newRadius;
            service.updateRestrictedZone(restrictedCenter, maxRadius);
            if (currentUserPosition != null) {
              final distance = _calculateDistance(currentUserPosition!, restrictedCenter);
              isOutsideZone = distance > maxRadius;
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("User Tracking - Restricted Area Active"),
        backgroundColor: isOutsideZone ? Colors.red.shade900 : Colors.red.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_location),
            tooltip: "Edit restricted area",
            onPressed: _showEditZoneDialog,
          ),
          if (isOutsideZone)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.warning_amber_rounded, color: Colors.yellow, size: 28),
            ),
        ],
      ),
      body: TrackingMapWidget(
        restrictedCenter: restrictedCenter,
        maxRadius: maxRadius,
        service: service,
        userPosition: currentUserPosition,
        isOutsideZone: isOutsideZone,
      ),
    );
  }
}