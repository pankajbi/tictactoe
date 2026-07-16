import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/ads_service.dart';
import 'services/audio_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsService();
  await settings.load();
  final ads = AdMobAdsService();
  unawaited(ads.initialize()); // never block startup on ads
  runApp(TicTacToeApp(
    settings: settings,
    ads: ads,
    audio: AudioService(settings),
  ));
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({
    super.key,
    required this.settings,
    required this.ads,
    required this.audio,
  });

  final SettingsService settings;
  final AdsService ads;
  final AudioService audio;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        Provider<AdsService>.value(value: ads),
        Provider<AudioService>.value(value: audio),
      ],
      child: MaterialApp(
        title: 'Tic Tac Toe',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
