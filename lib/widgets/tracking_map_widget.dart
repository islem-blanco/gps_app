// lib/widgets/tracking_map_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/location_data.dart';
import '../services/mock_location_service.dart';

class TrackingMapWidget extends StatelessWidget {
  final LatLng restrictedCenter;
  final double maxRadius;
  final MockLocationService service;
  final LatLng? userPosition;
  final bool isOutsideZone;

  const TrackingMapWidget({
    super.key,
    required this.restrictedCenter,
    required this.maxRadius,
    required this.service,
    this.userPosition,
    this.isOutsideZone = false,
  });

  Widget _coloredDot(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LocationData>(
      stream: service.stream,
      builder: (context, snapshot) {
        final shepherd = snapshot.data;

        return Stack(
          children: [
            // ==================== MAP ====================
            FlutterMap(
              options: MapOptions(
                initialCenter: restrictedCenter,
                initialZoom: 14.5,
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

                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: restrictedCenter,
                      radius: maxRadius,
                      useRadiusInMeter: true,
                      color: Colors.red.withAlpha(60),
                      borderColor: Colors.red,
                      borderStrokeWidth: 5,
                    ),
                  ],
                ),

                StreamBuilder<List<LatLng>>(
                  stream: service.trailStream,
                  builder: (context, trailSnapshot) {
                    if (!trailSnapshot.hasData || trailSnapshot.data!.length < 2) {
                      return const SizedBox.shrink();
                    }
                    return PolylineLayer(
                      polylines: [
                        Polyline(
                          points: trailSnapshot.data!,
                          strokeWidth: 5,
                          color: Colors.blue.withAlpha(220),
                          borderStrokeWidth: 2,
                          borderColor: Colors.white,
                        ),
                      ],
                    );
                  },
                ),

                MarkerLayer(
                  markers: [
                    Marker(
                      point: restrictedCenter,
                      width: 60,
                      height: 60,
                      child: const Icon(Icons.location_on, color: Colors.red, size: 50),
                    ),

                    if (userPosition != null)
                      Marker(
                        point: userPosition!,
                        width: 80,
                        height: 80,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          decoration: BoxDecoration(
                            color: isOutsideZone ? Colors.red.withAlpha(200) : Colors.green.withAlpha(200),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: isOutsideZone ? Colors.red.withAlpha(150) : Colors.green.withAlpha(100),
                                blurRadius: isOutsideZone ? 20 : 10,
                                spreadRadius: isOutsideZone ? 8 : 5,
                              ),
                            ],
                          ),
                          child: Icon(
                            isOutsideZone ? Icons.person_off : Icons.person_pin,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ),

                    if (shepherd != null)
                      Marker(
                        point: LatLng(shepherd.latitude, shepherd.longitude),
                        width: 70,
                        height: 70,
                        child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 55),
                      ),
                  ],
                ),
              ],
            ),

            // ==================== INFO PANEL ====================
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isOutsideZone ? Colors.red.shade50 : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: isOutsideZone ? Border.all(color: Colors.redAccent, width: 2) : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isOutsideZone)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red, width: 2),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 26),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'OUTSIDE AUTHORIZED AREA!',
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 17),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Restricted area
                    Row(
                      children: [
                        _coloredDot(Colors.red),
                        const SizedBox(width: 8),
                        const Text("Restricted area", style: TextStyle(fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Text("Radius: ${maxRadius.toInt()} m"),
                      ],
                    ),
                    const Divider(height: 16),

                    // Your real position
                    Row(
                      children: [
                        _coloredDot(isOutsideZone ? Colors.red : Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          isOutsideZone ? "Your position (OUTSIDE)" : "Your position",
                          style: TextStyle(
                            fontWeight: isOutsideZone ? FontWeight.bold : FontWeight.normal,
                            color: isOutsideZone ? Colors.red : null,
                          ),
                        ),
                        const Spacer(),
                        if (userPosition != null)
                          Icon(Icons.gps_fixed, color: isOutsideZone ? Colors.red : Colors.green, size: 16)
                        else
                          const Icon(Icons.gps_off, color: Colors.grey, size: 16),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Simulated user
                    Row(
                      children: [
                        _coloredDot(Colors.blue),
                        const SizedBox(width: 8),
                        const Text("Simulated user"),
                        const Spacer(),
                        if (shepherd != null)
                          Text("${shepherd.speed.toStringAsFixed(1)} km/h", style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}