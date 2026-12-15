import 'package:flutter/material.dart';
import 'xoloy_colors.dart';

class XoloyTheme {
  /// Tema de Modo Usuario: acento canyonRust (terracota cálido).
  static ThemeData get light => _build(
        primario: XoloyColors.canyonRust,
        secundario: XoloyColors.paintedMesa,
      );

  /// Tema de Modo Tienda: mismo fondo y estructura que [light], pero el
  /// acento (botones, FAB) pasa a paintedMesa (verde azulado), el color que
  /// ya domina el resto de las pantallas de Tienda (header, sidebar,
  /// resumen del día) — así los modos se distinguen de un vistazo sin
  /// rediseñar nada más. canyonRust pasa a secundario.
  static ThemeData get tienda => _build(
        primario: XoloyColors.paintedMesa,
        secundario: XoloyColors.canyonRust,
      );

  static ThemeData _build({
    required Color primario,
    required Color secundario,
  }) =>
      ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme(
          brightness: Brightness.light,

          // ── Primario — Acciones principales: comprar, pagar QR, cobrar ───────
          primary: primario,
          onPrimary: XoloyColors.desertBloom,
          primaryContainer: XoloyColors.sunbakedClay, // #F1AE94 — chip/badge suave
          onPrimaryContainer: XoloyColors.textoOscuro,

          // ── Secundario — Filtros, chips, etiquetas ────────────────────────────
          secondary: secundario,
          onSecondary: XoloyColors.desertBloom,
          secondaryContainer: XoloyColors.desertOasis, // #A8BFBD — chip seleccionado
          onSecondaryContainer: XoloyColors.textoOscuro,

          // ── Terciario — Pago confirmado / CoDi OK ────────────────────────────
          tertiary: XoloyColors.sagebrush,         // #868A6D — estado éxito
          onTertiary: XoloyColors.desertBloom,
          tertiaryContainer: XoloyColors.desertLichen, // #D2D3BE — fondo sección éxito
          onTertiaryContainer: XoloyColors.textoOscuro,

          // ── Superficie — Cards y contenedores ────────────────────────────────
          surface: XoloyColors.tarjetaClara,       // Blanco — máximo contraste en cards
          onSurface: XoloyColors.textoOscuro,
          surfaceContainerHighest: XoloyColors.desertLichen,

          // ── Fondo principal ───────────────────────────────────────────────────
          surfaceTint: XoloyColors.desertBloom,    // Reemplaza 'background' deprecado

          // ── Error ─────────────────────────────────────────────────────────────
          error: const Color(0xFFB3261E),
          onError: Colors.white,
          errorContainer: const Color(0xFFF9DEDC),
          onErrorContainer: const Color(0xFF410E0B),

          // ── Contornos ─────────────────────────────────────────────────────────
          outline: XoloyColors.adobeRidge,         // #967258 — bordes de sección
          outlineVariant: XoloyColors.desertLichen, // #D2D3BE — bordes suaves
        ),

        // Fondo de Scaffold: Desert Bloom cálido — igual en ambos modos.
        scaffoldBackgroundColor: XoloyColors.desertBloom,

        // ── AppBar ────────────────────────────────────────────────────────────
        // Painted Mesa (#426567) da buen contraste con texto Desert Bloom
        appBarTheme: const AppBarTheme(
          backgroundColor: XoloyColors.paintedMesa,
          foregroundColor: XoloyColors.desertBloom,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: XoloyColors.desertBloom,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          iconTheme: IconThemeData(color: XoloyColors.desertBloom),
        ),

        // ── Botones primarios — Comprar / Pagar QR / Cobrar ──────────────────
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primario,
            foregroundColor: XoloyColors.desertBloom,
            minimumSize: const Size.fromHeight(52),   // Más alto para adultos mayores
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),

        // ── Botones de contorno — Acciones secundarias ────────────────────────
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: XoloyColors.paintedMesa, // #426567 — legible sobre fondo claro
            side: const BorderSide(color: XoloyColors.paintedMesa, width: 1.5),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // ── Botones de texto ──────────────────────────────────────────────────
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: XoloyColors.paintedMesa,
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // ── Cards ─────────────────────────────────────────────────────────────
        cardTheme: CardThemeData(
          color: XoloyColors.tarjetaClara,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: XoloyColors.desertLichen, width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
        ),

        // ── Chips — Filtros y etiquetas ───────────────────────────────────────
        // Desert Lichen base, Desert Oasis cuando seleccionado
        // Texto siempre textoOscuro (#263B3C) para contraste garantizado
        chipTheme: const ChipThemeData(
          backgroundColor: XoloyColors.desertLichen,  // #D2D3BE — sin seleccionar
          selectedColor: XoloyColors.desertOasis,     // #A8BFBD — seleccionado
          secondarySelectedColor: XoloyColors.sunbakedClay, // #F1AE94 — alternativo
          labelStyle: TextStyle(
            color: XoloyColors.textoOscuro,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          secondaryLabelStyle: TextStyle(color: XoloyColors.textoOscuro),
          side: BorderSide.none,
          shape: StadiumBorder(),
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),

        // ── Inputs ────────────────────────────────────────────────────────────
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: XoloyColors.tarjetaClara,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: XoloyColors.desertLichen),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: XoloyColors.adobeRidge, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: XoloyColors.paintedMesa, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5),
          ),
          labelStyle: const TextStyle(color: XoloyColors.paintedMesa, fontWeight: FontWeight.w500),
          hintStyle: const TextStyle(color: XoloyColors.grisXolo),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),

        // ── FAB — Bot asistente ───────────────────────────────────────────────
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primario,
          foregroundColor: XoloyColors.desertBloom,
          elevation: 3,
          shape: const CircleBorder(),
        ),

        // ── Íconos ────────────────────────────────────────────────────────────
        // Primarios: Painted Mesa; secundarios: Gris Xolo (asignado por widget)
        iconTheme: const IconThemeData(color: XoloyColors.paintedMesa, size: 24),

        // ── Divisores ────────────────────────────────────────────────────────
        dividerTheme: const DividerThemeData(
          color: XoloyColors.desertLichen,
          thickness: 1,
          space: 1,
        ),

        // ── Tipografía ────────────────────────────────────────────────────────
        // Encabezados: Painted Mesa (#426567) — contraste 4.6:1 sobre desertBloom
        // Cuerpo: textoOscuro (#263B3C) — contraste máximo
        // Secundario: grisXolo (#898695) — metadatos, hints
        textTheme: const TextTheme(
          displayLarge:  TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.bold, fontSize: 32),
          displayMedium: TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.bold, fontSize: 28),
          headlineLarge: TextStyle(color: XoloyColors.paintedMesa, fontWeight: FontWeight.bold, fontSize: 24),
          headlineMedium:TextStyle(color: XoloyColors.paintedMesa, fontWeight: FontWeight.w600, fontSize: 20),
          headlineSmall: TextStyle(color: XoloyColors.paintedMesa, fontWeight: FontWeight.w600, fontSize: 18),
          titleLarge:    TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.w600, fontSize: 16),
          titleMedium:   TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.w500, fontSize: 15),
          titleSmall:    TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.w500, fontSize: 14),
          bodyLarge:     TextStyle(color: XoloyColors.textoOscuro, fontSize: 16, height: 1.5),
          bodyMedium:    TextStyle(color: XoloyColors.textoOscuro, fontSize: 14, height: 1.5),
          bodySmall:     TextStyle(color: XoloyColors.grisXolo,    fontSize: 12, height: 1.4),
          labelLarge:    TextStyle(color: XoloyColors.desertBloom, fontWeight: FontWeight.w700, fontSize: 16),
          labelMedium:   TextStyle(color: XoloyColors.textoOscuro, fontWeight: FontWeight.w500, fontSize: 13),
          labelSmall:    TextStyle(color: XoloyColors.grisXolo,    fontWeight: FontWeight.w500, fontSize: 11),
        ),
      );
}
