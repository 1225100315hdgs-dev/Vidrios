/// Búsqueda del buscador universal (funciones puras, probadas).
class Buscador {
  Buscador._();

  static const _acentos = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n'};

  /// Minúsculas, sin acentos y sin espacios repetidos.
  static String normalizar(String texto) {
    final b = StringBuffer();
    for (final ch in texto.toLowerCase().trim().split('')) {
      b.write(_acentos[ch] ?? ch);
    }
    return b.toString().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// true si cada palabra de [consulta] aparece en alguno de los [campos]
  /// ("lopez vent" encuentra "Ventana sala · Sra. López"). Los teléfonos
  /// se comparan solo por dígitos.
  static bool coincide(List<String> campos, String consulta) {
    final q = normalizar(consulta);
    if (q.isEmpty) return true;
    final texto = normalizar(campos.join(' '));
    final digitos = campos.join(' ').replaceAll(RegExp(r'\D'), '');
    for (final palabra in q.split(' ')) {
      final soloDigitos = RegExp(r'^\d{3,}$').hasMatch(palabra);
      if (!texto.contains(palabra) && !(soloDigitos && digitos.contains(palabra))) {
        return false;
      }
    }
    return true;
  }

  /// true si la consulta parece una pregunta o petición para Vidrín y no
  /// un nombre o folio ("¿qué vidrio…", "cuánto cuesta…", "redacta…").
  static bool parecePregunta(String consulta) {
    final q = normalizar(consulta);
    if (q.contains('?') || q.contains('¿')) return true;
    const inicios = [
      'que ',
      'cual',
      'cuanto',
      'como ',
      'por que',
      'dame',
      'redacta',
      'escribe',
      'ayudame',
      'recomienda',
      'explica',
      'calcula',
      'sugiere',
      'necesito',
    ];
    return q.split(' ').length >= 3 && inicios.any(q.startsWith);
  }
}
