import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/game_store.dart';
import 'theme/micah_theme.dart';
import 'ui/screens/intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GameStore.init();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const MicahLudoApp());
}

class MicahLudoApp extends StatelessWidget {
  const MicahLudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: GameStore.notifier,
      builder: (_, __, ___) => MaterialApp(
        title: 'MICAH LUDO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: MicahColors.midnightNavy,
          colorScheme: const ColorScheme.dark(
            primary: MicahColors.electricBlue,
            secondary: MicahColors.electricCyan,
            surface: MicahColors.cardBg,
          ),
          textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: MicahColors.iceWhite,
            displayColor: MicahColors.iceWhite,
          ),
        ),
        home: const IntroScreen(),
      ),
    );
  }
}
