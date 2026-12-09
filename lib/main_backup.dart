import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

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
  StreamSubscription<Position>? subscription;
  Timer? clock;
  Position? lastPosition;

  double distance = 0;
  int seconds = 0;
  bool running = false;
  String status = 'READY TO RUN';

  String get duration {
    final h = (seconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get pace {
    if (distance < 0.01 || seconds == 0) return '--:--';

    final value = seconds / 60 / distance;
    final m = value.floor();
    final s = ((value - m) * 60).round();

    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> startRun() async {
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

      setState(() {
        distance = 0;
        seconds = 0;
        lastPosition = null;
        running = true;
        status = 'TRACKING YOUR RUN';
      });

      clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => seconds++);
        }
      });

      subscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        ),
      ).listen(
        (position) {
          if (lastPosition != null) {
            final moved = Geolocator.distanceBetween(
              lastPosition!.latitude,
              lastPosition!.longitude,
              position.latitude,
              position.longitude,
            );

            if (moved < 100) {
              distance += moved / 1000;
            }
          }

          lastPosition = position;

          if (mounted) {
            setState(() {});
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

  Future<void> stopRun() async {
    await subscription?.cancel();
    subscription = null;
    clock?.cancel();

    if (!mounted) return;

    setState(() {
      running = false;
      status = 'RUN COMPLETED';
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const lime = Color(0xFFB7F34A);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.directions_run,
                    color: lime,
                    size: 34,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'PACEON',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'RUN YOUR OWN PACE',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 55),
              Center(
                child: Column(
                  children: [
                    const Text(
                      'DISTANCE',
                      style: TextStyle(color: Colors.white54),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      distance.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 68,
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
              const SizedBox(height: 45),
              Row(
                children: [
                  Expanded(child: metric('PACE', pace, '/KM')),
                  Expanded(child: metric('TIME', duration, 'H:M:S')),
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
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        running ? Colors.redAccent : lime,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: running ? stopRun : startRun,
                  child: Text(
                    running ? 'FINISH RUN' : 'START RUN',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget metric(String title, String value, String unit) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white54),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 27,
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
}
