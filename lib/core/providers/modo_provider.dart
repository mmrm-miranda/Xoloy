import 'package:flutter_riverpod/flutter_riverpod.dart';

/// true = modo Tienda/POS  |  false = modo Usuario/Visitante
final modoTiendaProvider = NotifierProvider<_ModoNotifier, bool>(_ModoNotifier.new);

class _ModoNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setTienda()  => state = true;
  void setUsuario() => state = false;
}
