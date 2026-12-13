import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../config/env.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/providers/perfil_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/utils/validadores.dart';
import 'widgets/register_business_header.dart';
import 'widgets/business_form.dart';
import 'widgets/reservas_pregunta.dart';

/// Registro de negocio: nombre, categoría, WhatsApp, dirección opcional y
/// la pregunta de reservas/adelantos. Todo se guarda localmente con un
/// `empresa_id` y de aquí se entra al panel de tienda.
class RegisterBusinessScreen extends ConsumerStatefulWidget {
  const RegisterBusinessScreen({super.key});

  @override
  ConsumerState<RegisterBusinessScreen> createState() => _RegisterBusinessScreenState();
}

class _RegisterBusinessScreenState extends ConsumerState<RegisterBusinessScreen> {
  final _nombreController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _direccionController = TextEditingController();
  String? _tipoSeleccionado;
  bool? _tieneReservas;
  bool _guardando = false;
  bool _ubicacionCargando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _whatsappController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: XoloyColors.canyonRust),
    );
  }

  /// Dirección por coordenadas. Devuelve null cuando no se pudo leer
  /// (sin clave, sin conexión o respuesta inesperada) y quien llama avisa.
  Future<String?> _reverseGeocodeWeb(double lat, double lng) async {
    final apiKey = Env.googleMapsApiKey;
    if (apiKey.isEmpty) return null;

    try {
      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '$lat,$lng',
        'key': apiKey,
        'language': 'es',
      });
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>?;
        if (results != null && results.isNotEmpty) {
          final formatted = results.first['formatted_address'] as String?;
          if (formatted != null && formatted.isNotEmpty) return formatted;
        }
      }
    } catch (_) {
      // Sin conexión o respuesta inesperada: lo reporta quien llama.
    }
    return null;
  }

  Future<void> _getLocationAddress() async {
    setState(() => _ubicacionCargando = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Los servicios de ubicación están desactivados.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Permisos de ubicación denegados.');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Permisos de ubicación denegados permanentemente.');
      }

      final position = await Geolocator.getCurrentPosition();
      final address = await _reverseGeocodeWeb(position.latitude, position.longitude);
      final respaldo =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';

      if (mounted) {
        setState(() => _direccionController.text = address ?? respaldo);
        if (address == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No pude leer la dirección automática. Escríbela tú o usa las coordenadas.'),
              backgroundColor: XoloyColors.canyonRust,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _mostrarError(e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _ubicacionCargando = false);
    }
  }

  Future<void> _guardarYEntrar() async {
    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      _mostrarError('Pon el nombre de tu negocio');
      return;
    }
    if (_tipoSeleccionado == null) {
      _mostrarError('Elige qué tipo de negocio tienes');
      return;
    }
    final whatsapp = _whatsappController.text.trim();
    if (whatsapp.isEmpty) {
      _mostrarError('Agrega el WhatsApp de tu negocio para recibir cotizaciones');
      return;
    }
    final errorWhatsApp = validarTelefono(whatsapp);
    if (errorWhatsApp != null) {
      _mostrarError(errorWhatsApp);
      return;
    }
    if (_tieneReservas == null) {
      _mostrarError('Responde si tienes reservas y adelantos');
      return;
    }

    setState(() => _guardando = true);
    try {
      await ref.read(perfilNegocioProvider.notifier).guardar(
            nombre: nombre,
            tipo: _tipoSeleccionado!,
            whatsapp: whatsapp,
            direccion: _direccionController.text.trim(),
            tieneReservas: _tieneReservas!,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tu negocio quedó guardado'),
          backgroundColor: XoloyColors.sagebrush,
        ),
      );
      _irATienda();
    } catch (e) {
      if (mounted) _mostrarError('No pude guardar tu negocio: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Entrada rápida para probar el panel sin llenar el formulario.
  /// Si ya hay un negocio registrado, no lo pisa.
  Future<void> _entrarDemo() async {
    setState(() => _guardando = true);
    try {
      final yaExiste = await ref.read(perfilNegocioProvider.notifier).existe();
      if (!yaExiste) {
        await ref.read(perfilNegocioProvider.notifier).guardar(
              nombre: 'Mi tienda demo',
              tipo: 'Miscelánea',
              whatsapp: '',
              direccion: '',
              tieneReservas: false,
            );
      }
      if (!mounted) return;
      _irATienda();
    } catch (e) {
      if (mounted) _mostrarError('No pude abrir la tienda demo: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _irATienda() {
    ref.read(modoTiendaProvider.notifier).setTienda();
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.homeTienda,
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            const RegisterBusinessHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BusinessForm(
                          nombreController: _nombreController,
                          whatsappController: _whatsappController,
                          direccionController: _direccionController,
                          tipoSeleccionado: _tipoSeleccionado,
                          onTipoChanged: (tipo) => setState(() => _tipoSeleccionado = tipo),
                          onGetLocation: _ubicacionCargando ? null : _getLocationAddress,
                          ubicacionCargando: _ubicacionCargando,
                        ),
                        const SizedBox(height: 20),
                        ReservasPregunta(
                          respuesta: _tieneReservas,
                          onCambio: (valor) => setState(() => _tieneReservas = valor),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _BarraAcciones(
              guardando: _guardando,
              onEntrar: _guardando ? null : _guardarYEntrar,
              onDemo: _guardando ? null : _entrarDemo,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarraAcciones extends StatelessWidget {
  final bool guardando;
  final VoidCallback? onEntrar;
  final VoidCallback? onDemo;

  const _BarraAcciones({
    required this.guardando,
    required this.onEntrar,
    required this.onDemo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: XoloyColors.desertBloom,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onEntrar,
                child: guardando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: XoloyColors.desertBloom,
                        ),
                      )
                    : const Text(
                        'Entrar a mi tienda',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onDemo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: XoloyColors.paintedMesa,
                  side: const BorderSide(color: XoloyColors.paintedMesa, width: 1.5),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: const Text('Probar la Tienda Demo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
