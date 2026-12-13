import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

void main() {
  const sizes = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
    Size(1280, 800),
    Size(1024, 768),
    Size(900, 700),
    Size(800, 600),
    Size(768, 1024),
    Size(721, 800),
    Size(720, 800),
    Size(719, 800),
    Size(700, 500),
    Size(600, 800),
    Size(500, 700),
    Size(414, 896),
    Size(375, 667),
    Size(360, 640),
    Size(1280, 400),
    Size(1280, 300),
    Size(1280, 200),
    Size(1280, 150),
    Size(3000, 800),
    Size(2560, 1440),
    Size(1000, 1000),
  ];

  for (final s in sizes) {
    testWidgets('viewport ${s.width}x${s.height}', (tester) async {
      final errors = <String>[];
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d.exceptionAsString().split('\n').first);
        // no re-lanzar para no fallar el test por overflow
      };
      addTearDown(() => FlutterError.onError = oldOnError);

      await tester.binding.setSurfaceSize(s);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: HomeUsuarioScreen())),
      );
      await tester.pumpAndSettle();

      final saludo = find.text('Comercios de tu zona').evaluate().length;
      final footer = find.textContaining('Versión demo').evaluate().length;
      final fab = find.text('Xolito').evaluate().length;
      // rectangulo real del saludo dentro de la pantalla
      Rect? r;
      if (saludo > 0) r = tester.getRect(find.text('Comercios de tu zona'));
      final scaffoldRect = tester.getRect(find.byType(Scaffold));

      debugPrint('SIZE ${s.width}x${s.height} -> saludo=$saludo footer=$footer fab=$fab '
          'scaffold=$scaffoldRect saludoRect=$r errores=${errors.length} '
          '${errors.isEmpty ? "" : errors.take(3).join(" | ")}');
      expect(saludo, greaterThan(0), reason: 'saludo no visible en ${s.width}x${s.height}');
    });
  }
}
