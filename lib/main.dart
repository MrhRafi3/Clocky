import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest_10y.dart' as tz;
import 'constants/app_colors.dart';
import 'services/alarm_service.dart';
import 'views/home_screen.dart';
import 'views/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tz.initializeTimeZones();

  bool hasRingingAlarm = false;
  if (AlarmService.isSupportedPlatform) {
    try {
      await AlarmService.init();
      await AlarmService.requestPermissions();
      hasRingingAlarm = await AlarmService.hasRingingAlarms();
    } catch (e) {
      debugPrint('Startup alarm initialization error: $e');
    }
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(MyApp(skipSplash: hasRingingAlarm));
}

class MyApp extends StatelessWidget {
  final bool skipSplash;

  const MyApp({super.key, this.skipSplash = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Clocky',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      ),
      home: skipSplash ? const HomeScreen() : const SplashScreen(),
    );
  }
}
