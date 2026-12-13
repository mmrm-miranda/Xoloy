/// Validación de teléfono mexicano para el flujo de registro.
///
/// Acepta 10 dígitos, con o sin el prefijo +52 (también acepta 52 pegado
/// cuando el número completo tiene 12 dígitos). Espacios, guiones y
/// paréntesis se ignoran.
///
/// Devuelve el mensaje de error o null si el valor es válido.
/// Un valor vacío se considera válido: quien pide un campo obligatorio
/// revisa eso por separado.
String? validarTelefono(String valor) {
  var limpio = valor.replaceAll(RegExp(r'[\s\-().]'), '');
  if (limpio.isEmpty) return null;

  if (limpio.startsWith('+52')) {
    limpio = limpio.substring(3);
  } else if (limpio.startsWith('52') && limpio.length == 12) {
    limpio = limpio.substring(2);
  }

  final esNumerico = int.tryParse(limpio) != null;
  if (limpio.length != 10 || !esNumerico) {
    return 'Revisa el número: necesita 10 dígitos, con o sin +52';
  }
  return null;
}
