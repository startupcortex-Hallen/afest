bool ehErroRede(Object erro) {
  final texto = erro.toString().toLowerCase();
  return texto.contains('socketexception') ||
      texto.contains('failed host lookup') ||
      texto.contains('clientexception') ||
      texto.contains('xmlhttprequest error') ||
      texto.contains('failed to fetch') ||
      texto.contains('networkerror');
}
