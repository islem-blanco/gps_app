/// Location data model for all tracked entities
class LocationData {
  final String id;
  final double latitude;
  final double longitude;
  final double speed; // km/h
  final DateTime timestamp;
  final double batteryLevel; // 0-100
  final String entityType; // 'shepherd', 'herd', 'farm'
  final String? name; // Optional name for display
  final Map<String, dynamic>? metadata; // Extra data like state

  LocationData({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.speed = 0.0,
    required this.timestamp,
    this.batteryLevel = 100.0,
    required this.entityType,
    this.name,
    this.metadata,
  });

  /// Create from JSON (for backend integration later)
  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      id: json['id'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.parse(json['timestamp'] as String),
      batteryLevel: (json['batteryLevel'] as num?)?.toDouble() ?? 100.0,
      entityType: json['entityType'] as String,
      name: json['name'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to JSON (for backend integration later)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'timestamp': timestamp.toIso8601String(),
      'batteryLevel': batteryLevel,
      'entityType': entityType,
      'name': name,
      'metadata': metadata,
    };
  }

  /// Create a copy with updated fields
  LocationData copyWith({
    String? id,
    double? latitude,
    double? longitude,
    double? speed,
    DateTime? timestamp,
    double? batteryLevel,
    String? entityType,
    String? name,
    Map<String, dynamic>? metadata,
  }) {
    return LocationData(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speed: speed ?? this.speed,
      timestamp: timestamp ?? this.timestamp,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      entityType: entityType ?? this.entityType,
      name: name ?? this.name,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  String toString() {
    return 'LocationData(id: $id, lat: $latitude, lng: $longitude, type: $entityType)';
  }
}