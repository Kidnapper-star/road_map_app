class RoadSegment {
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;
  final String color;

  RoadSegment({
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    required this.color,
  });

  factory RoadSegment.fromMap(Map<String, dynamic> map) {
    return RoadSegment(
      startLat: map['start_lat']?.toDouble() ?? 0.0,
      startLng: map['start_lng']?.toDouble() ?? 0.0,
      endLat: map['end_lat']?.toDouble() ?? 0.0,
      endLng: map['end_lng']?.toDouble() ?? 0.0,
      color: map['color'] ?? 'gray',
    );
  }
}
