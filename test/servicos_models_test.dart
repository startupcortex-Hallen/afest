import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:afest/dados/modelos/auditoria_log_model.dart';
import 'package:afest/dados/modelos/categoria_profissional_model.dart';
import 'package:afest/dados/modelos/lojista_model.dart';
import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/dados/modelos/servico_model.dart';
import 'package:afest/provedores/tema_provedor.dart';

void main() {
  group('Modelos de serviços e profissionais', () {
    test('CategoriaProfissionalModel lê ativo como bool ou int', () {
      final boolMap = CategoriaProfissionalModel.fromMap({
        'id': 'c1',
        'nome': 'Garçom',
        'ativo': true,
        'ordem': 2,
      });
      expect(boolMap.nome, 'Garçom');
      expect(boolMap.ativo, isTrue);
      expect(boolMap.ordem, 2);

      final intMap = CategoriaProfissionalModel.fromMap({
        'id': 'c2',
        'nome': 'Barman',
        'ativo': 0,
      });
      expect(intMap.ativo, isFalse);
    });

    test('ProfissionalModel usa nome profissional ou nome da conta', () {
      final profissional = ProfissionalModel.fromMap({
        'id': 'p1',
        'profile_id': 'u1',
        'nome': 'Ana Silva',
        'nome_profissional': 'Ana Buffet',
        'categoria_id': 'c1',
        'categoria_nome': 'Garçom',
        'cidade_nome': 'Barreiras',
        'cidade_uf': 'BA',
        'disponivel': true,
        'status_aprovacao': 'aprovado',
      });
      expect(profissional.nomeExibicao, 'Ana Buffet');
      expect(profissional.aprovado, isTrue);
      expect(profissional.cidadeNome, 'Barreiras');

      final semNome = ProfissionalModel.fromMap({
        'id': 'p2',
        'profile_id': 'u2',
        'nome': 'Bruno',
        'nome_profissional': '',
        'status_aprovacao': 'pendente',
      });
      expect(semNome.nomeExibicao, 'Bruno');
      expect(semNome.pendente, isTrue);
      expect(semNome.disponivel, isTrue);
    });

    test('LojistaModel e AuditoriaLogModel preservam campos', () {
      final lojista = LojistaModel.fromMap({
        'id': 'l1',
        'profile_id': 'u1',
        'nome_loja': 'Loja Festa',
        'cidade_nome': 'Barreiras',
        'cidade_uf': 'BA',
        'status_aprovacao': 'aprovado',
      });
      expect(lojista.nomeLoja, 'Loja Festa');
      expect(lojista.statusAprovacao, 'aprovado');

      final log = AuditoriaLogModel.fromMap({
        'id': 'a1',
        'usuario_id': 'admin1',
        'acao': 'cidade_criada',
        'tabela': 'cidades',
        'registro_id': 'c1',
        'informacoes': {'nome': 'Barreiras'},
        'criado_em': '2026-12-22T12:00:00Z',
      });
      expect(log.acao, 'cidade_criada');
      expect(log.informacoes?['nome'], 'Barreiras');
    });

    test('ServicoModel separa campos editáveis da aprovação', () {
      final servico = ServicoModel.fromMap({
        'id': 's1',
        'prestador_id': 'u1',
        'nome': 'Buffet completo',
        'preco': 500,
        'categoria': 'Garçom',
        'status_aprovacao': 'aprovado',
        'disponivel': 1,
        'cidade_id': 'cid1',
      });
      expect(servico.aprovado, isTrue);
      expect(servico.ativoPublico, isTrue);

      final insert = servico.toInsertMap();
      expect(insert.containsKey('status_aprovacao'), isFalse);
      expect(insert.containsKey('id'), isFalse);
      expect(insert['cidade_id'], 'cid1');

      final update = servico.toUpdateMap();
      expect(update.containsKey('status_aprovacao'), isFalse);
      expect(update['nome'], 'Buffet completo');
    });
  });

  group('TemaProvedor', () {
    test('inicia no modo claro por padrão', () async {
      SharedPreferences.setMockInitialValues({});
      final provedor = TemaProvedor();
      await Future<void>.delayed(Duration.zero);
      expect(provedor.modoNoturno, isFalse);
    });

    test('carrega preferência de modo escuro salva', () async {
      SharedPreferences.setMockInitialValues({'modo_noturno': true});
      final provedor = TemaProvedor();
      await Future<void>.delayed(Duration.zero);
      expect(provedor.modoNoturno, isTrue);
    });
  });
}
