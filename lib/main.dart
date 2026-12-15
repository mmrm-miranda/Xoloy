import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/env.dart';
import 'core/providers/modo_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/xoloy_theme.dart';
import 'screens/home_usuario/home_usuario_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Vacío = Supabase apagado (la app arranca igual, sin crash), igual que
  // el patrón ya usado para ASISTENTE_API_URL en Env.
  if (Env.supabaseUrl.isNotEmpty && Env.supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  } else {
    debugPrint('Supabase desactivado: faltan SUPABASE_URL/SUPABASE_PUBLISHABLE_KEY.');
  }

  runApp(
    const ProviderScope(
      child: XoloyApp(),
    ),
  );
}

class XoloyApp extends ConsumerWidget {
  const XoloyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esTienda = ref.watch(modoTiendaProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Xoloy',
      // Mismo fondo y estructura en los dos modos; el acento (botones, FAB)
      // cambia según el modo activo para que se distingan de un vistazo.
      theme: esTienda ? XoloyTheme.tienda : XoloyTheme.light,
      onGenerateRoute: generateRoute,
      home: const HomeUsuarioScreen(),
    );
  }
}
