import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_footer.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

/// Regresión: con `XoloyTheme.light`, `minimumSize: Size.fromHeight(52)`
/// (ancho infinito) en los botones del tema hace que los OutlinedButton del
/// `Wrap` del footer midan Infinity → el `Expanded(_marca())` del Row recibe
/// ancho 0 → el tagline se pinta letra por línea → el pie crece a cientos de
/// px y desplaza el `Column(spaceBetween)` del cuerpo.
///
/// Nota: en modo debug (tests) el framework NO llega a asignar tamaños
/// infinitos: `BoxConstraints.debugAssertIsValid` aborta el layout con
/// "BoxConstraints forces an infinite width" y deja cajas sin tamaño. Por eso
/// el aserto central verifica (a) cajas sin tamaño o con tamaño infinito en el
/// subárbol del footer y (b) que no se haya capturado ese error de constraints
/// infinitos. En release/web sí se observan los tamaños Infinity.
///
/// El ancho de prueba (1000px) se eligió a propósito por debajo de 1100: a
/// partir de ahí [HomeUsuarioScreen] cambia a [XoloySidebar] y XoloyFooter ya
/// no se monta, así que un ancho ≥1100 no ejercitaría nada. A 1000px el pie
/// sigue usando el `Wrap` de botones (`_contenidoIntermedio`) que originó el
/// bug, así que la regresión sigue cubierta.
void main() {
  testWidgets('XoloyFooter no mide anchos/altos infinitos con XoloyTheme.light',
      (tester) async {
    // En la fase roja el layout aborta con una cascada de ~35 excepciones que
    // taparían el aserto; las capturamos sin relanzar para poder citarlas.
    final erroresDeLayout = <({String mensaje, String completo})>[];
    final onErrorOriginal = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails detalles) {
      erroresDeLayout.add((
        mensaje: detalles.exceptionAsString(),
        completo: detalles.toString(),
      ));
    };
    addTearDown(() => FlutterError.onError = onErrorOriginal);

    await tester.binding.setSurfaceSize(const Size(1000, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: XoloyTheme.light,
          home: const HomeUsuarioScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Restauramos ANTES de los expects: si un expect falla con el handler
    // todavía sobreescrito, flutter_test aborta con
    // "_pendingExceptionDetails != null" (y el test se cuelga).
    FlutterError.onError = onErrorOriginal;

    // Errores de constraints infinitos (deduplicados por mensaje).
    final erroresInfinitos = <String>{};
    for (final e in erroresDeLayout) {
      if (!e.mensaje.toLowerCase().contains('infinite') &&
          !e.completo.toLowerCase().contains('infinite')) {
        continue;
      }
      final primeraLinea = e.mensaje.split('\n').first.trim();
      var atribucion = '';
      for (final linea in e.completo.split('\n')) {
        if (linea.contains('xoloy_footer.dart')) {
          atribucion = ' [${linea.trim()}]';
          break;
        }
      }
      erroresInfinitos.add('$primeraLinea$atribucion');
    }

    // ── 1. Aserto central: ninguna caja del subárbol del footer mide
    //        width/height infinito ni quedó sin layout (síntoma en debug de
    //        los mismos constraints infinitos).
    final footerRoot = tester.renderObject(find.byType(XoloyFooter));
    final problemas = <String>[];
    void recorrer(RenderObject nodo) {
      if (problemas.length >= 15) return;
      if (nodo is RenderBox) {
        if (!nodo.hasSize) {
          problemas.add(
              '${nodo.runtimeType}: sin tamaño (layout abortado por constraints infinitos)');
        } else {
          final s = nodo.size;
          if (s.width.isInfinite || s.height.isInfinite) {
            problemas.add('${nodo.runtimeType}: tamaño infinito $s');
          }
        }
      }
      nodo.visitChildren(recorrer);
    }

    recorrer(footerRoot);
    expect(
      problemas,
      isEmpty,
      reason: 'Subárbol de XoloyFooter con cajas sin layout o de tamaño '
          'infinito (causa: minimumSize: Size.fromHeight(52) en XoloyTheme → '
          'ancho Infinity en los OutlinedButton del Wrap). '
          'Cajas: ${problemas.take(8).join("; ")} | '
          'Errores de layout capturados: ${erroresInfinitos.take(3).join(" | ")}',
    );

    // ── 1b. Backstop: ningún error de constraints infinitos durante el pump.
    expect(
      erroresInfinitos,
      isEmpty,
      reason: 'Errores de layout con constraints infinitos: '
          '${erroresInfinitos.take(3).join(" | ")}',
    );

    // ── 2. El tagline debe caber en una sola línea. Hoy tiene ancho 0 y
    //        cientos de px de alto (una letra por línea).
    final tagline = tester.getSize(find.textContaining('Cobros CoDi'));
    expect(tagline.width, greaterThan(0),
        reason: 'tagline con ancho $tagline (debería ser una línea)');
    expect(tagline.height, lessThan(60),
        reason: 'tagline con alto $tagline (debería ser una sola línea)');

    // ── 3. La altura total del footer debe ser razonable. Hoy supera los 800.
    final footerSize = tester.getSize(find.byType(XoloyFooter));
    expect(footerSize.height, lessThan(400),
        reason: 'altura del footer = ${footerSize.height} (esperada < 400)');

    // ── 4. El cuerpo de la pantalla sigue existiendo (no desaparece).
    expect(find.text('Comercios de tu zona'), findsOneWidget);
  });
}
