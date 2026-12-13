import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/gemini_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/xoloy_theme.dart';
import 'screens/home_usuario/home_usuario_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final gemini = GeminiService();
  if (gemini.estaConfigurado) {
    await gemini.init();
  }

  runApp(
    const ProviderScope(
      child: XoloyApp(),
    ),
  );
}

class XoloyApp extends StatelessWidget {
  const XoloyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Xoloy',
      theme: XoloyTheme.light,
      onGenerateRoute: generateRoute,
      home: const HomeUsuarioScreen(),
    );
  }
}
