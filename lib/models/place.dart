class Place {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;

  const Place({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 150,
  });
}
