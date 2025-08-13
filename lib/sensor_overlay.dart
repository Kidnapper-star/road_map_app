import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class SensorOverlay extends StatelessWidget {
  final LatLng? currentLocation;
  final double accX;
  final double accY;
  final double accZ;

  const SensorOverlay({
    super.key,
    required this.currentLocation,
    required this.accX,
    required this.accY,
    required this.accZ,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.black54,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text(
          'Lat: ${currentLocation?.latitude.toStringAsFixed(5) ?? "—"}\n'
          'Lng: ${currentLocation?.longitude.toStringAsFixed(5) ?? "—"}\n'
          'AccX: ${accX.toStringAsFixed(2)}\n'
          'AccY: ${accY.toStringAsFixed(2)}\n'
          'AccZ: ${accZ.toStringAsFixed(2)}',
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
    );
  }
}
