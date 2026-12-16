import 'package:flutter/material.dart';
import '../../screens/home_usuario/home_usuario_screen.dart';
import '../../screens/home_tienda/home_tienda_screen.dart';
import '../../screens/mapa_usuario/mapa_usuario_screen.dart';
import '../../screens/login/login_screen.dart';
import '../../screens/register/register_screen.dart';
import '../../screens/register_usuario/register_usuario_screen.dart';
import '../../screens/register_business/register_business_screen.dart';
import '../../screens/pagos/pagos_screen.dart';
import '../../screens/perfil/perfil_screen.dart';
import '../../screens/pos/pos_screen.dart';
import '../../screens/resenas/resenas_screen.dart';

class AppRoutes {
  static const homeUsuario = '/';
  static const homeTienda = '/tienda';
  static const mapa = '/mapa';
  static const login = '/login';
  static const registro = '/registro';
  static const registroUsuario = '/registro-usuario';
  static const registroNegocio = '/registro-negocio';
  static const pagos = '/pagos';
  static const pos = '/pos';
  static const perfil = '/perfil';
  static const resenas = '/resenas';
}

Route<dynamic> generateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.homeUsuario:
      return _fade(const HomeUsuarioScreen());
    case AppRoutes.homeTienda:
      return _fade(const HomeTiendaScreen());
    case AppRoutes.mapa:
      return _slide(const MapaUsuarioScreen());
    case AppRoutes.login:
      return _slide(const LoginScreen());
    case AppRoutes.registro:
      // `arguments` opcional: un `bool` que dice si abrir con el switch de
      // tienda encendido (lo manda PerfilScreen con el modo del usuario).
      // Sin argumentos (p. ej. desde Login) abre en modo usuario.
      return _slide(RegisterScreen(esTienda: settings.arguments == true));
    case AppRoutes.registroUsuario:
      return _slide(const RegisterUsuarioScreen());
    case AppRoutes.registroNegocio:
      return _slide(const RegisterBusinessScreen());
    case AppRoutes.pagos:
      return _slide(const PagosScreen());
    case AppRoutes.pos:
      return _slide(const PosScreen());
    case AppRoutes.perfil:
      return _slide(const PerfilScreen());
    case AppRoutes.resenas:
      return _slide(const ResenasScreen());
    default:
      return _fade(const HomeUsuarioScreen());
  }
}

PageRouteBuilder _fade(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (_, anim, __, child) =>
      FadeTransition(opacity: anim, child: child),
  transitionDuration: const Duration(milliseconds: 220),
);

PageRouteBuilder _slide(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (_, anim, __, child) => SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
    child: child,
  ),
  transitionDuration: const Duration(milliseconds: 280),
);
