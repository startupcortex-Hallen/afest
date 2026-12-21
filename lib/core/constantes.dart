class Constantes {
  Constantes._();

  static const String appName = 'Afest 1.0';
  static const String emailSuporte = 'suporte@afest.app';
  static const String whatsappSuporte = '';

  static const List<String> categorias = [
    'Show ao Vivo',
    'Exposição de Arte',
    'Workshop',
    'Torneio',
    'Festa',
    'Teatro',
    'Cinema',
    'Gastronomia',
  ];

  /// Operação inicial do Afest 1.0: somente o oeste baiano.
  static const List<Map<String, String>> cidades = [
    {'nome': 'Barreiras', 'estado': 'Bahia', 'uf': 'BA'},
    {'nome': 'Luís Eduardo Magalhães', 'estado': 'Bahia', 'uf': 'BA'},
  ];

  static const List<String> nomesCidades = [
    'Barreiras',
    'Luís Eduardo Magalhães',
  ];

  static String normalizarCidade(String? cidade) {
    final texto = (cidade ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\s+'), ' ');
    return texto;
  }

  static bool cidadePermitida(String? cidade) {
    final normalizada = normalizarCidade(cidade);
    return normalizada == 'barreiras' ||
        normalizada == 'luis eduardo magalhaes';
  }

  static String cidadeOficial(String? cidade) {
    final normalizada = normalizarCidade(cidade);
    if (normalizada == 'barreiras') return 'Barreiras';
    if (normalizada == 'luis eduardo magalhaes') {
      return 'Luís Eduardo Magalhães';
    }
    return (cidade ?? '').trim();
  }
}
