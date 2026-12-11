import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'intro_screen.dart';
import 'sfx.dart';
import 'storage.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  appStorage = await GameStorage.load();
  appStore = StoreService(appStorage);
  appStore.init();
  Sfx.init();
  runApp(const KelimeTuretApp());
}

class KelimeTuretApp extends StatelessWidget {
  const KelimeTuretApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harf Kaydır',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: kFont,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.gold,
          brightness: Brightness.dark,
        ),
      ),
      home: const IntroScreen(),
    );
  }
}
