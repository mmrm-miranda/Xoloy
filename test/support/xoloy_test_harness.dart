import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fija el lienzo de la prueba a un tamaño real y lo restaura al terminar.
///
/// Sin esto `MediaQuery` vale 600x800 por defecto y los cortes por ancho/alto
/// de las pantallas no se ejercitan como en escritorio.
Future<void> fijarViewport(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// Monta [app] y devuelve todos los errores que Flutter reporta durante el
/// layout, incluidos los "RenderFlex overflow" (que llegan por
/// `FlutterError.onError`, no como excepción del `pump`).
///
/// Se reemplaza `FlutterError.onError` para acumular todos y no abortar en el
/// primero, igual que hacen los tests de regresión ya existentes.
Future<List<String>> montarCapturandoErrores(
  WidgetTester tester,
  Widget app,
) async {
  final errores = <String>[];
  final original = FlutterError.onError;
  FlutterError.onError = (detalles) => errores.add(detalles.exceptionAsString());
  try {
    await tester.pumpWidget(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  } finally {
    FlutterError.onError = original;
  }
  return errores;
}

/// Posición de scroll vertical del primer `CustomScrollView` de la pantalla.
///
/// Se filtra por eje vertical porque el `TextField` del buscador introduce un
/// `Scrollable` horizontal extra en el árbol y no queremos medir ese.
ScrollPosition posicionVertical(WidgetTester tester) {
  final estados = tester.stateList<ScrollableState>(
    find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    ),
  );
  return estados.firstWhere((e) => e.position.axis == Axis.vertical).position;
}
