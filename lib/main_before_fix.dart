import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const PaceonApp());
}

class PaceonApp extends StatelessWidget {
  const PaceonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF101410),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB7F34A),
          brightness: Brightness.dark,
        ),
      ),
      home: const RunScreen(),
    );
  }
}

class RunScreen extends StatefulWidget {
  const RunScreen({super.key});

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  static const lime = Color(0xFFB7F34A);

  final MapController mapController = MapController();

  StreamSubscription<Position>? subscription;
  Timer? clock;

  Position? lastPosition;
  LatLng? currentLocation;

  final List<LatLng> routePoints = [];

  double distance = 0;
  int seconds = 0;

  bool running = false;
  bool hasStarted = false;

  String status = 'READY TO RUN';

  String get pace {
    if (distance <= 0) return '--:--';

    final value = seconds / 60 / distance;
    final minutes = value.floor();
    final secs = ((value - minutes) * 60).round();

    final adjustedMinutes = secs == 60 ? minutes + 1 : minutes;
    final adjustedSeconds = secs == 60 ? 0 : secs;

    return '$adjustedMinutes:${adjustedSeconds.toString().padLeft(2, '0')}';
  }

  String get duration {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;

    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  Future<void> startRun() async {
    if (running) return;

    try {
      final service = await Geolocator.isLocationServiceEnabled();

      if (!service) {
        setState(() => status = 'PLEASE ENABLE GPS');
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => status = 'GPS PERMISSION REQUIRED');
        return;
      }

      if (!mounted) return;

      if (!hasStarted) {
        distance = 0;
        seconds = 0;
        lastPosition = null;
        currentLocation = null;
        routePoints.clear();
      }

      setState(() {
        running = true;
        hasStarted = true;
        status = 'TRACKING YOUR RUN';
      });

      clock?.cancel();
      clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && running) {
          setState(() => seconds++);
        }
      });

      subscription?.cancel();

      subscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        ),
      ).listen(
        (position) {
          final point = LatLng(
            position.latitude,
            position.longitude,
          );

          if (lastPosition != null) {
            final moved = Geolocator.distanceBetween(
              lastPosition!.latitude,
              lastPosition!.longitude,
              position.latitude,
              position.longitude,
            );

            if (moved >= 2 && moved < 100) {
              distance += moved / 1000;
              routePoints.add(point);
            }
          } else {
            routePoints.add(point);
          }

          lastPosition = position;
          currentLocation = point;

          if (mounted) {
            setState(() {});
            mapController.move(point, 17);
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => status = 'GPS TRACKING ERROR');
          }
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() => status = 'GPS ERROR');
      }
    }
  }

  Future<void> pauseRun() async {
    await subscription?.cancel();
    subscription = null;

    clock?.cancel();

    if (!mounted) return;

    setState(() {
      running = false;
      status = 'RUN PAUSED';
    });
  }

  Future<void> finishRun() async {
    await subscription?.cancel();
    subscription = null;

    clock?.cancel();

    if (!mounted) return;

    setState(() {
      running = false;
      hasStarted = false;
      status = 'RUN COMPLETED';
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    clock?.cancel();
    super.dispose();
  }

  Widget metric(String title, String value, String unit) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(color: Colors.white38),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = currentLocation ??
        const LatLng(-6.200000, 106.816666);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.directions_run,
                    color: lime,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'PACEON',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.gps_fixed,
                    color: lime,
                  ),
                ],
              ),

              const SizedBox(height: 5),

              const Text(
                'RUN YOUR OWN PACE',
                style: TextStyle(color: Colors.white54),
              ),

              const SizedBox(height: 18),

              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 255,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 14,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.paceon.running',
                          ),
                          if (routePoints.length > 1)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: routePoints,
                                  strokeWidth: 5,
                                  color: lime,
                                ),
                              ],
                            ),
                          if (currentLocation != null)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: currentLocation!,
                                  width: 30,
                                  height: 30,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: lime,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      Positioned(
                        bottom: 8,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IconButton(
                          onPressed: () {
                            if (currentLocation != null) {
                              mapController.move(
                                currentLocation!,
                                17,
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.my_location,
                            color: lime,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Center(
                child: Column(
                  children: [
                    const Text(
                      'DISTANCE',
                      style: TextStyle(
                        color: Colors.white54,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      distance.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 62,
                        fontWeight: FontWeight.bold,
                        color: lime,
                      ),
                    ),
                    const Text(
                      'KILOMETERS',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  metric('PACE', pace, '/KM'),
                  metric('TIME', duration, 'H:M:S'),
                ],
              ),

              const Spacer(),

              Center(
                child: Text(
                  status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: lime,
                    letterSpacing: 2,
                    fontSize: 12,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              if (!hasStarted)
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: startRun,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: lime,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text(
                      'START RUN',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 58,
                        child: ElevatedButton(
                          onPressed: running ? pauseRun : startRun,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                running ? Colors.orange : lime,
                            foregroundColor: Colors.black,
                          ),
                          child: Text(
                            running ? 'PAUSE' : 'RESUME',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 58,
                        child: ElevatedButton(
                          onPressed: finishRun,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text(
                            'FINISH',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
