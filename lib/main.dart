import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads.dart';
import 'app.dart';
import 'home_screen.dart';
import 'storage.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  appStorage = await GameStorage.load();
  appStore = StoreService(appStorage);
  appStore.init();
  Ads.instance.init();
  runApp(const KelimeTuretApp());
}

class KelimeTuretApp extends StatelessWidget {
  const KelimeTuretApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EC Kelime Türet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.gold,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
