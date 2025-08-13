import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Road Quality App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("raw_data");
  final List<double> _accBuffer = [];
  double _lastAccX = 0.0, _lastAccY = 0.0, _lastAccZ = 0.0;
  LatLng? _currentLocation;
  Timer? _sendTimer;
  StreamSubscription<AccelerometerEvent>? _accSub;
  List<Map<String, dynamic>> _polylinePoints = [];

  @override
  void initState() {
    super.initState();
    _initLocation();
    _startSensors();
    _startSending();
    _listenProcessedData();
  }

  void _initLocation() async {
    try {
      await Geolocator.requestPermission();
      var pos = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
      });
    } catch (e) {
      print("Error initializing location: $e");
      setState(() {
        _currentLocation = LatLng(37.4219983, -122.084);
      });
    }
  }

  void _startSensors() {
    _accSub = accelerometerEvents.listen((event) {
      _lastAccX = event.x;
      _lastAccY = event.y;
      _lastAccZ = event.z;
      _accBuffer.add(_accMagnitude(event.x, event.y, event.z));
      if (_accBuffer.length > 10) _accBuffer.removeAt(0);
    }, onError: (e) {
      print("Sensor error: $e");
    });
  }

  double _accMagnitude(double x, double y, double z) {
    return sqrt(x * x + y * y + z * z);
  }

  double _movingAverage() {
    if (_accBuffer.isEmpty) return 0;
    return _accBuffer.reduce((a, b) => a + b) / _accBuffer.length;
  }

  void _startSending() {
    _sendTimer = Timer.periodic(Duration(seconds: 3), (_) async {
      if (_currentLocation != null) {
        try {
          await _dbRef.push().set({
            "shake_level": _movingAverage(),
            "latitude": _currentLocation!.latitude,
            "longitude": _currentLocation!.longitude
          });
        } catch (e) {
          print("Error sending data: $e");
        }
      }
    });
  }

  void _listenProcessedData() {
    FirebaseDatabase.instance.ref("processed_data").onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        List<Map<String, dynamic>> polylines = [];
        data.forEach((segmentKey, segmentValue) {
          if (segmentKey.startsWith("segment_")) {
            String? color = segmentValue["color"] as String?;
            List<dynamic>? points = segmentValue["points"] as List<dynamic>?;
            if (color != null && points != null && points.length >= 2) {
              var startPoint = points[0];
              var endPoint = points[1];
              if (startPoint is Map && endPoint is Map) {
                var startLat = startPoint["lat"];
                var startLon = startPoint["lon"];
                var endLat = endPoint["lat"];
                var endLon = endPoint["lon"];
                if (startLat is num && startLon is num && endLat is num && endLon is num) {
                  List<LatLng> linePoints = [
                    LatLng(startLat.toDouble(), startLon.toDouble()),
                    LatLng(endLat.toDouble(), endLon.toDouble()),
                  ];
                  polylines.add({"points": linePoints, "color": color});
                }
              }
            }
          }
        });
        setState(() {
          _polylinePoints = polylines;
        });
      }
    }, onError: (e) {
      print("Database listen error: $e");
    });
  }

  @override
  void dispose() {
    _accSub?.cancel();
    _sendTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _currentLocation == null
          ? Center(child: CircularProgressIndicator())
          : Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: _currentLocation!,
                initialZoom: 15,
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                ),
                PolylineLayer(
                  polylines: _polylinePoints.map((polyline) {
                    return Polyline(
                      points: polyline["points"],
                      strokeWidth: 4,
                      color: Color(int.parse(polyline["color"].replaceAll("#", "0xFF"))),
                    );
                  }).toList(),
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      child: Icon(Icons.location_on, color: Colors.blue),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: SensorOverlay(
                currentLocation: _currentLocation,
                accX: _lastAccX,
                accY: _lastAccY,
                accZ: _lastAccZ,
              ),
            ),
          ],
        ),
    );
  }
}

class SensorOverlay extends StatelessWidget {
  final LatLng? currentLocation;
  final double accX, accY, accZ;

  const SensorOverlay({
    required this.currentLocation,
    required this.accX,
    required this.accY,
    required this.accZ,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Lat: ${currentLocation?.latitude.toStringAsFixed(5)}",
            style: TextStyle(color: Colors.white),
          ),
          Text(
            "Lon: ${currentLocation?.longitude.toStringAsFixed(5)}",
            style: TextStyle(color: Colors.white),
          ),
          Text(
            "Acc X: ${accX.toStringAsFixed(2)}",
            style: TextStyle(color: Colors.white),
          ),
          Text(
            "Acc Y: ${accY.toStringAsFixed(2)}",
            style: TextStyle(color: Colors.white),
          ),
          Text(
            "Acc Z: ${accZ.toStringAsFixed(2)}",
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}