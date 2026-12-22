import 'package:flutter_test/flutter_test.dart';
import 'package:afest/core/barreiras360_util.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';

EstabelecimentoHorarioModel h(int dia, String? abre, String? fecha,
        {bool fechado = false}) =>
    EstabelecimentoHorarioModel(
      id: 'h$dia',
      estabelecimentoId: 'e1',
      diaSemana: dia,
      fechado: fechado,
      abre: abre,
      fecha: fecha,
    );

void main() {
  group('Barreiras 360 — horários', () {
    test('sem horário cadastrado retorna não informado, não fechado', () {
      final r = calcularStatusEstabelecimento(
        semanais: const [],
        especiais: const [],
        agora: DateTime(2026, 12, 22, 20),
      );
      expect(r.status, StatusEstabelecimento.naoInformado);
      expect(r.rotulo, 'Horário não informado');
    });

    test('horário normal aberto e fechado', () {
      final semana = [
        for (var d = 1; d <= 7; d++) h(d, '11:00', '23:30'),
      ];
      final aberto = calcularStatusEstabelecimento(
        semanais: semana,
        especiais: const [],
        agora: DateTime(2026, 12, 22, 15),
      );
      expect(aberto.status, StatusEstabelecimento.aberto);
      expect(aberto.fechaAs, '23:30');

      final fechado = calcularStatusEstabelecimento(
        semanais: semana,
        especiais: const [],
        agora: DateTime(2026, 12, 22, 23, 45),
      );
      expect(fechado.status, StatusEstabelecimento.fechado);
    });

    test('horário após meia-noite funciona na madrugada do dia seguinte', () {
      final semana = [
        for (var d = 1; d <= 7; d++) h(d, '22:00', '04:00'),
      ];
      final madrugada = calcularStatusEstabelecimento(
        semanais: semana,
        especiais: const [],
        agora: DateTime(2026, 12, 22, 2),
      );
      expect(madrugada.status, StatusEstabelecimento.aberto);
      expect(madrugada.fechaDepoisDaMeiaNoite, isTrue);

      final noite = calcularStatusEstabelecimento(
        semanais: semana,
        especiais: const [],
        agora: DateTime(2026, 12, 22, 23),
      );
      expect(noite.status, StatusEstabelecimento.aberto);
    });

    test('horário especial fechado tem prioridade sobre o horário semanal', () {
      final semana = [
        for (var d = 1; d <= 7; d++) h(d, '11:00', '23:30'),
      ];
      final especial = EstabelecimentoHorarioEspecialModel(
        id: 'esp',
        estabelecimentoId: 'e1',
        data: '2026-12-25',
        fechado: true,
      );
      final r = calcularStatusEstabelecimento(
        semanais: semana,
        especiais: [especial],
        agora: DateTime(2026, 12, 25, 15),
      );
      expect(r.status, StatusEstabelecimento.fechado);
    });
  });

  group('Barreiras 360 — modelos', () {
    test('mapeia estabelecimento público', () {
      final e = EstabelecimentoModel.fromMap({
        'id': 'e1',
        'profile_id': 'p1',
        'categoria_id': 'c1',
        'categoria_nome': 'Bar e Pub',
        'categoria_slug': 'bar-pub',
        'nome': 'Boteco do Bira',
        'slug': 'boteco-do-bira',
        'endereco': 'Av. José Bonifácio, 575',
        'bairro': 'Centro',
        'cidade_nome': 'Barreiras',
        'estado': 'BA',
        'latitude': -12.1380426,
        'longitude': -44.9840077,
        'verificado': true,
        'destaque': true,
        'favoritos_count': 2,
        'eventos_proximos_count': 1,
      });
      expect(e.temCoordenadas, isTrue);
      expect(e.enderecoCompleto, contains('Centro'));
      expect(e.categoriaSlug, 'bar-pub');
      expect(e.favoritosCount, 2);
    });

    test('evento verificado com metadados do 360', () {
      final ev = EventoModel.fromMap({
        'id': 'ev1',
        'organizador_id': 'o1',
        'organizador_nome': 'Prefeitura de Barreiras',
        'nome': 'Réveillon 2027',
        'data_inicio': '2027-01-01T00:00:00+00:00',
        'data_fim': '2027-01-01T06:00:00+00:00',
        'preco': 0,
        'status': 'publicado',
        'status_verificacao': 'verificado',
        'informacao_ingresso': 'Não informado pela fonte oficial',
        'informacao_data': '31/12/2026 das 21h às 3h',
        'estabelecimento_id': 'e1',
        'estabelecimento_nome': 'Praça Landulfo Alves',
        'estabelecimento_latitude': -12.1463257,
        'estabelecimento_longitude': -44.9997382,
      });
      expect(ev.statusVerificacao, 'verificado');
      expect(ev.precoTexto360, 'Não informado pela fonte oficial');
      expect(ev.rotuloPrecoCard, 'Valor não informado');
      expect(ev.dataTexto360, '31/12/2026 das 21h às 3h');
      expect(ev.temCoordenadas360, isTrue);
      expect(ev.latitude360, -12.1463257);
      expect(ev.local360, 'Praça Landulfo Alves');
    });
  });
}
