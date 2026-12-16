import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/screens/login/login_screen.dart';
import 'package:xoloy/screens/login/widgets/login_form.dart';
import 'package:xoloy/screens/login/widgets/voice_login_button.dart';
import 'package:xoloy/screens/register/register_screen.dart';
import 'package:xoloy/screens/register/widgets/panel_ilustracion.dart';

import 'support/xoloy_test_harness.dart';

/// Login en panel dividido, con la misma estética que `RegisterScreen`.
///
/// Estos tests blindan el marco visual: el panel de ilustración a la
/// izquierda, el formulario de acceso a la derecha, el apilado en pantalla
/// angosta y el enlace a registro (que debe seguir abriendo `RegisterScreen`
/// en modo usuario). La lógica de login no se toca.
void main() {
  /// Asset que el panel de ilustración está pintando ahora.
  String assetIlustracion(WidgetTester tester) {
    final imagen = tester.widget<Image>(
      find.descendant(
        of: find.byType(PanelIlustracion),
        matching: find.byType(Image),
      ),
    );
    return (imagen.image as AssetImage).assetName;
  }

  /// Interruptor de modo del registro (por su `Semantics`, como en los tests
  /// de RegisterScreen).
  Finder switchModoTienda() => find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Registrarme como tienda',
        ),
        matching: find.byType(Switch),
      );

  Future<List<String>> montar(WidgetTester tester, Size size) async {
    await fijarViewport(tester, size);
    return montarCapturandoErrores(
      tester,
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
  }

  testWidgets(
    '1440x900: panel de ilustración a la izquierda y formulario de acceso '
    'a la derecha',
    (tester) async {
      final errores = await montar(tester, const Size(1440, 900));

      expect(
        errores,
        isEmpty,
        reason: 'LoginScreen debe montar sin errores de layout; se '
            'reportaron: $errores',
      );

      // Panel izquierdo con la ilustración fija del login.
      expect(
        find.byType(PanelIlustracion),
        findsOneWidget,
        reason: 'El login debe mostrar el panel de ilustración compartido.',
      );
      expect(
        assetIlustracion(tester),
        'assets/principal_u.png',
        reason: 'El login no tiene switch de modo: la ilustración es siempre '
            'la del usuario (principal_u.png).',
      );

      // Encabezado con el mismo componente que el registro.
      expect(
        find.text('Bienvenido de vuelta'),
        findsOneWidget,
        reason: 'El encabezado debe dar la bienvenida.',
      );
      expect(
        find.text('Inicia sesión en tu cuenta'),
        findsOneWidget,
        reason: 'El subtítulo del encabezado debe estar en pantalla.',
      );

      // Formulario de acceso completo.
      expect(find.byType(LoginForm), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, 'Iniciar sesión'),
        findsOneWidget,
        reason: 'El botón de acceso debe estar montado.',
      );
      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
      expect(find.text('Regístrate gratis'), findsOneWidget);
      expect(
        find.byType(VoiceLoginButton),
        findsOneWidget,
        reason: 'El botón de voz sigue siendo parte del login.',
      );

      // En pantalla ancha van uno al lado del otro, panel a la izquierda.
      final panel = tester.getRect(find.byType(PanelIlustracion));
      final formulario = tester.getRect(find.byType(LoginForm));
      expect(
        panel.right,
        lessThanOrEqualTo(formulario.left + 1),
        reason: 'El panel debe quedar a la izquierda del formulario '
            '(panel.right=${panel.right}, formulario.left=${formulario.left}).',
      );

      // El botón de voz comparte columna con los campos: si vuelve a traer su
      // propio padding horizontal, se desalinea respecto del correo.
      final campo = tester.getRect(find.byType(TextField).first);
      final voz = tester.getRect(
        find.descendant(
          of: find.byType(VoiceLoginButton),
          matching: find.byType(GestureDetector),
        ),
      );
      expect(
        voz.left,
        closeTo(campo.left, 1),
        reason: 'El botón de voz debe alinearse con el borde izquierdo de los '
            'campos (voz.left=${voz.left}, campo.left=${campo.left}).',
      );
      expect(
        voz.right,
        closeTo(campo.right, 1),
        reason: 'El botón de voz debe alinearse con el borde derecho de los '
            'campos (voz.right=${voz.right}, campo.right=${campo.right}).',
      );
    },
  );

  testWidgets(
    '480x800: el panel se apila arriba y el formulario sigue completo',
    (tester) async {
      final errores = await montar(tester, const Size(480, 800));

      expect(
        errores,
        isEmpty,
        reason: 'En pantalla angosta el login no debe desbordar; se '
            'reportaron: $errores',
      );
      expect(
        find.byType(PanelIlustracion),
        findsOneWidget,
        reason: 'El panel se oculta/apila, no desaparece.',
      );
      expect(find.byType(LoginForm), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, 'Iniciar sesión'),
        findsOneWidget,
      );

      final panel = tester.getRect(find.byType(PanelIlustracion));
      final formulario = tester.getRect(find.byType(LoginForm));
      expect(
        panel.bottom,
        lessThanOrEqualTo(formulario.top + 1),
        reason: 'Apilado: el panel debe quedar arriba del formulario '
            '(panel.bottom=${panel.bottom}, formulario.top=${formulario.top}).',
      );
    },
  );

  testWidgets(
    '"Regístrate gratis" abre RegisterScreen en modo usuario (switch apagado)',
    (tester) async {
      await montar(tester, const Size(1440, 900));

      final enlace = find.text('Regístrate gratis');
      await tester.ensureVisible(enlace);
      await tester.pumpAndSettle();
      await tester.tap(enlace);
      await tester.pumpAndSettle();

      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'El enlace debe llevar al panel dividido de registro.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'Por defecto el registro desde Login abre en modo usuario.',
      );
      expect(
        find.text('Crea tu perfil'),
        findsOneWidget,
        reason: 'Debe montarse el formulario de usuario.',
      );
    },
  );
}
