import 'package:intl/intl.dart';

String? validarEmail(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'O e-mail é obrigatório';
  }
  final emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  if (!emailRegex.hasMatch(value.trim())) {
    return 'Digite um e-mail válido';
  }
  return null;
}

String? validarSenha(String? value) {
  if (value == null || value.isEmpty) {
    return 'A senha é obrigatória';
  }
  if (value.length < 8) {
    return 'A senha deve ter no mínimo 8 caracteres';
  }
  return null;
}

String? validarSenhaForte(String? value) {
  final basico = validarSenha(value);
  if (basico != null) return basico;
  if (!RegExp(r'[A-Za-z]').hasMatch(value!)) {
    return 'Inclua ao menos uma letra';
  }
  if (!RegExp(r'\d').hasMatch(value)) {
    return 'Inclua ao menos um número';
  }
  return null;
}

String? validarTelefone(String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }
  final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
  if (digitsOnly.length < 10 || digitsOnly.length > 13) {
    return 'Digite um telefone válido com DDD';
  }
  return null;
}

/// Datas sem horário devem ser exibidas exatamente como vieram do banco.
/// Datas com horário são normalizadas para America/Sao_Paulo (UTC-3, sem DST).
bool _dataSemHorario(String valor) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(valor.trim());

DateTime? paraHorarioBrasilia(String? iso) {
  if (iso == null || iso.trim().isEmpty) return null;
  final texto = iso.trim();
  if (_dataSemHorario(texto)) return DateTime.tryParse(texto);
  final parsed = DateTime.tryParse(texto);
  if (parsed == null) return null;
  return parsed.toUtc().subtract(const Duration(hours: 3));
}

DateTime agoraBrasilia() =>
    DateTime.now().toUtc().subtract(const Duration(hours: 3));

String formatarData(String data) {
  if (data.isEmpty) return '';
  try {
    final parsed = paraHorarioBrasilia(data);
    if (parsed == null) return data;
    return DateFormat('dd/MM/yyyy').format(parsed);
  } catch (_) {
    return data;
  }
}

String formatarDataHora(String? data) {
  if (data == null || data.isEmpty) return '';
  try {
    final parsed = paraHorarioBrasilia(data);
    if (parsed == null) return data;
    return DateFormat("dd/MM/yyyy 'às' HH:mm").format(parsed);
  } catch (_) {
    return data;
  }
}

String formatarHora(String? data) {
  if (data == null || data.isEmpty) return '';
  try {
    final parsed = paraHorarioBrasilia(data);
    if (parsed == null) return '';
    return DateFormat('HH:mm').format(parsed);
  } catch (_) {
    return '';
  }
}

String formatarPreco(double valor) {
  final format = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );
  return format.format(valor);
}

String formatarPrecoCompacto(double valor) {
  if (valor >= 1000000) {
    return 'R\$ ${(valor / 1000000).toStringAsFixed(1)}M';
  }
  if (valor >= 1000) {
    return 'R\$ ${(valor / 1000).toStringAsFixed(1)}k';
  }
  return formatarPreco(valor);
}

String formatarDistancia(double km) {
  if (km < 1) {
    return '${(km * 1000).toStringAsFixed(0)}m';
  }
  return '${km.toStringAsFixed(1)}km';
}

String iniciaisDe(String nome) {
  final partes = nome
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .take(2);
  return partes.map((p) => p[0].toUpperCase()).join();
}

String tempoRelativo(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  try {
    final data = paraHorarioBrasilia(iso);
    if (data == null) return '';
    final diferenca = agoraBrasilia().difference(data);
    if (diferenca.inSeconds < 60) return 'agora';
    if (diferenca.inMinutes < 60) return 'há ${diferenca.inMinutes} min';
    if (diferenca.inHours < 24) return 'há ${diferenca.inHours} h';
    if (diferenca.inDays == 1) return 'ontem';
    if (diferenca.inDays < 7) return 'há ${diferenca.inDays} dias';
    return DateFormat('dd/MM/yyyy').format(data);
  } catch (_) {
    return '';
  }
}

String formatarMes(String mesIso) {
  try {
    final data = DateTime.parse(mesIso);
    return DateFormat('MMM/yy', 'pt_BR').format(data);
  } catch (_) {
    return mesIso;
  }
}

/// Monta uma condição `ilike` para o operador `or` do PostgREST.
///
/// Valores digitados pelo usuário podem conter vírgula, parênteses ou aspas,
/// que são separadores da sintaxe de filtros. O valor é colocado entre aspas
/// duplas e tem os caracteres reservados escapados.
String filtroIlikePostgrest(String coluna, String termo) {
  final escapado = termo.trim().replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  return '$coluna.ilike."%$escapado%"';
}
