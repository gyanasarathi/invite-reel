import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/ad_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const InviteReelApp());
  // Ads start in the background so the first screen shows instantly.
  AdService.instance.init();
}

class InviteReelApp extends StatelessWidget {
  const InviteReelApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFB5179E);
    return MaterialApp(
      title: 'InviteReel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        fontFamily: 'Poppins',
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
