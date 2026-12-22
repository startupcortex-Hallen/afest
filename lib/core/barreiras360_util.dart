import 'package:afest/dados/modelos/estabelecimento_model.dart';

enum StatusEstabelecimento { aberto, fechado, naoInformado }

class ResultadoStatusEstabelecimento {
  final StatusEstabelecimento status;
  final String? fechaAs;
  final bool fechaDepoisDaMeiaNoite;

  const ResultadoStatusEstabelecimento({
    required this.status,
    this.fechaAs,
    this.fechaDepoisDaMeiaNoite = false,
  });

  String get rotulo {
    switch (status) {
      case StatusEstabelecimento.aberto:
        return fechaAs == null
            ? 'Aberto agora'
            : 'Aberto agora • fecha às $fechaAs';
      case StatusEstabelecimento.fechado:
        return 'Fechado agora';
      case StatusEstabelecimento.naoInformado:
        return 'Horário não informado';
    }
  }
}

int? _minutos(String? hora) {
  if (hora == null) return null;
  final partes = hora.trim().split(':');
  if (partes.length < 2) return null;
  final h = int.tryParse(partes[0]);
  final m = int.tryParse(partes[1]);
  if (h == null || m == null) return null;
  if (h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

DateTime agoraBahia() => DateTime.now().toUtc().subtract(const Duration(hours: 3));

String _isoData(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

bool _abertoNoDia(
  String? abre,
  String? fecha,
  int minutosAgora,
) {
  final a = _minutos(abre);
  final f = _minutos(fecha);
  if (a == null || f == null) return false;
  if (f > a) return minutosAgora >= a && minutosAgora < f;
  if (f < a) return minutosAgora >= a;
  return false;
}

ResultadoStatusEstabelecimento calcularStatusEstabelecimento({
  required List<EstabelecimentoHorarioModel> semanais,
  required List<EstabelecimentoHorarioEspecialModel> especiais,
  DateTime? agora,
}) {
  final ref = agora ?? agoraBahia();
  final minutos = ref.hour * 60 + ref.minute;
  final hojeIso = _isoData(ref);

  EstabelecimentoHorarioEspecialModel? especialHoje;
  for (final e in especiais) {
    final dataCurta = e.data.length >= 10 ? e.data.substring(0, 10) : e.data;
    if (dataCurta.isNotEmpty && dataCurta == hojeIso) {
      especialHoje = e;
      break;
    }
  }
  if (especialHoje != null) {
    if (especialHoje.fechado) {
      return const ResultadoStatusEstabelecimento(
        status: StatusEstabelecimento.fechado,
      );
    }
    final aberto = _abertoNoDia(
      especialHoje.abre,
      especialHoje.fecha,
      minutos,
    );
    final a = _minutos(especialHoje.abre);
    final f = _minutos(especialHoje.fecha);
    return ResultadoStatusEstabelecimento(
      status: aberto
          ? StatusEstabelecimento.aberto
          : StatusEstabelecimento.fechado,
      fechaAs: aberto ? especialHoje.fecha : null,
      fechaDepoisDaMeiaNoite: aberto && a != null && f != null && f < a,
    );
  }

  if (semanais.isEmpty) {
    return const ResultadoStatusEstabelecimento(
      status: StatusEstabelecimento.naoInformado,
    );
  }

  EstabelecimentoHorarioModel? hoje;
  EstabelecimentoHorarioModel? ontem;
  final diaHoje = ref.weekday; // 1=segunda ... 7=domingo
  final diaOntem = diaHoje == 1 ? 7 : diaHoje - 1;
  for (final h in semanais) {
    if (h.diaSemana == diaHoje) hoje = h;
    if (h.diaSemana == diaOntem) ontem = h;
  }

  if (hoje != null && !hoje.fechado) {
    if (_abertoNoDia(hoje.abre, hoje.fecha, minutos)) {
      final a = _minutos(hoje.abre);
      final f = _minutos(hoje.fecha);
      if (f != null && a != null && f < a && minutos < f) {
        // madrugada pertencente ao dia anterior
      } else {
        return ResultadoStatusEstabelecimento(
          status: StatusEstabelecimento.aberto,
          fechaAs: hoje.fecha,
          fechaDepoisDaMeiaNoite: a != null && f != null && f < a,
        );
      }
    }
  }

  if (ontem != null && !ontem.fechado) {
    final a = _minutos(ontem.abre);
    final f = _minutos(ontem.fecha);
    if (a != null && f != null && f < a && minutos < f) {
      return ResultadoStatusEstabelecimento(
        status: StatusEstabelecimento.aberto,
        fechaAs: ontem.fecha,
        fechaDepoisDaMeiaNoite: true,
      );
    }
  }

  if (hoje == null) {
    return const ResultadoStatusEstabelecimento(
      status: StatusEstabelecimento.naoInformado,
    );
  }
  return const ResultadoStatusEstabelecimento(
    status: StatusEstabelecimento.fechado,
  );
}

String rotuloDiaSemana(int dia) {
  switch (dia) {
    case 1:
      return 'Segunda';
    case 2:
      return 'Terça';
    case 3:
      return 'Quarta';
    case 4:
      return 'Quinta';
    case 5:
      return 'Sexta';
    case 6:
      return 'Sábado';
    case 7:
      return 'Domingo';
    default:
      return 'Dia';
  }
}

String? rotuloFaixaPreco(int? faixa) {
  if (faixa == null || faixa < 1 || faixa > 4) return null;
  return 'R\$' * faixa;
}
