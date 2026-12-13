import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Escala tipográfica: false = 1.0 (normal), true = 1.3 (letra grande)
final letraGrandeProvider = NotifierProvider<_LetraNotifier, bool>(_LetraNotifier.new);

class _LetraNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

double getTextScale(bool letraGrande) => letraGrande ? 1.3 : 1.0;
