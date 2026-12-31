import 'package:flutter/material.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  runApp(const RevoxMusicApp());
}

class RevoxMusicApp extends StatelessWidget {
  const RevoxMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'REVOX Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF09090F),
        useMaterial3: true,
      ),
      home: const MusicHomePage(),
    );
  }
}

class MusicHomePage extends StatelessWidget {
  const MusicHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 28),
              const Text('REVOX', style: TextStyle(
                fontSize: 14, letterSpacing: 5,
                fontWeight: FontWeight.w700, color: Color(0xFFB8A2FF),
              )),
              const SizedBox(height: 8),
              const Text('Music, without limits.',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              const Text(
                'Your music library will live here. This first build verifies '
                'that the Flutter interface can initialize the Rust core.',
                style: TextStyle(color: Colors.white70, height: 1.5),
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF171522),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF39304F)),
                ),
                child: const Row(children: [
                  Icon(Icons.memory_rounded, color: Color(0xFFB8A2FF)),
                  SizedBox(width: 12),
                  Expanded(child: Text('Flutter UI + Rust core',
                    style: TextStyle(fontWeight: FontWeight.w600))),
                  Icon(Icons.check_circle, color: Color(0xFF70D6A4)),
                ]),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
