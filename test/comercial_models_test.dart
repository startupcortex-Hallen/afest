import 'package:flutter_test/flutter_test.dart';

import 'package:afest/dados/modelos/cupom_model.dart';
import 'package:afest/dados/modelos/despesa_model.dart';
import 'package:afest/dados/modelos/evento_imagem_model.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/modelos/promotor_model.dart';
import 'package:afest/dados/modelos/recarga_model.dart';

void main() {
  group('CupomModel', () {
    test('mapeia campos e normaliza o código no insert', () {
      final cupom = CupomModel(
        eventoId: 'evento-1',
        codigo: ' festa10 ',
        descricao: '  ',
        tipo: 'percentual',
        valor: 10,
        valorMinimo: 50,
        quantidadeMaxima: 100,
      );
      final mapa = cupom.toInsertMap();
      expect(mapa['codigo'], 'FESTA10');
      expect(mapa['evento_id'], 'evento-1');
      expect(mapa['descricao'], isNull);
      expect(mapa['tipo'], 'percentual');
      expect(mapa['valor'], 10);
      expect(mapa['valor_minimo'], 50);
      expect(mapa['quantidade_maxima'], 100);
      expect(mapa['ativo'], true);
    });

    test('lê cupom do banco e detecta esgotado', () {
      final cupom = CupomModel.fromMap({
        'id': 'c1',
        'evento_id': null,
        'codigo': 'AFEST10',
        'tipo': 'percentual',
        'valor': 10,
        'valor_minimo': 0,
        'quantidade_maxima': 5,
        'quantidade_usada': 5,
        'ativo': true,
      });
      expect(cupom.eventoId, isNull);
      expect(cupom.rotuloValor, '10%');
      expect(cupom.esgotado, isTrue);
      expect(cupom.percentual, isTrue);
    });
  });

  group('DespesaModel', () {
    test('omite descrição vazia e mantém data sem horário', () {
      final despesa = DespesaModel(
        organizadorId: 'org-1',
        eventoId: 'ev-1',
        categoria: 'Som',
        descricao: '  ',
        valor: 1500,
        dataDespesa: '2026-11-18',
      );
      final mapa = despesa.toInsertMap();
      expect(mapa['descricao'], isNull);
      expect(mapa['data_despesa'], '2026-11-18');
      expect(mapa['valor'], 1500);
    });

    test('lê despesa do banco', () {
      final despesa = DespesaModel.fromMap({
        'id': 'd1',
        'organizador_id': 'org-1',
        'evento_id': 'ev-1',
        'categoria': 'Estrutura',
        'valor': 320.5,
        'data_despesa': '2026-11-01',
      });
      expect(despesa.organizadorId, 'org-1');
      expect(despesa.valor, 320.5);
      expect(despesa.eventoId, 'ev-1');
    });
  });

  group('PromotorModel e ComissaoModel', () {
    test('normaliza código do promotor', () {
      final promotor = PromotorModel(
        profileId: 'u1',
        codigo: ' comprador5 ',
        comissaoPercentual: 5,
      );
      expect(promotor.toInsertMap()['codigo'], 'COMPRADOR5');
      expect(promotor.toInsertMap()['profile_id'], 'u1');
    });

    test('mapeia comissão', () {
      final comissao = ComissaoModel.fromMap({
        'id': 'c1',
        'promotor_id': 'p1',
        'pedido_id': 'ped1',
        'percentual': 5,
        'valor_base': 360,
        'valor_comissao': 18,
        'status': 'pendente',
      });
      expect(comissao.valorComissao, 18);
      expect(comissao.status, 'pendente');
    });
  });

  group('RecargaModel', () {
    test('sempre cria recarga pendente', () {
      final recarga = RecargaModel(usuarioId: 'u1', valor: 100, metodo: 'pix');
      final mapa = recarga.toInsertMap();
      expect(mapa['status'], 'pendente');
      expect(mapa['metodo'], 'pix');
      expect(mapa['usuario_id'], 'u1');
    });

    test('lê status da recarga', () {
      final recarga = RecargaModel.fromMap({
        'id': 'r1',
        'usuario_id': 'u1',
        'valor': 50,
        'metodo': 'cartao',
        'status': 'pago',
      });
      expect(recarga.paga, isTrue);
      expect(recarga.cancelada, isFalse);
    });
  });

  group('EventoImagemModel', () {
    test('mantém legenda e ordem no update', () {
      final imagem = EventoImagemModel(
        eventoId: 'ev-1',
        url: 'https://exemplo/foto.jpg',
        legenda: '  Palco  ',
        ordem: 3,
      );
      final mapa = imagem.toUpdateMap();
      expect(mapa['legenda'], 'Palco');
      expect(mapa['ordem'], 3);
    });
  });

  group('PedidoModel', () {
    test('expõe comprador e data de criação para o admin', () {
      final pedido = PedidoModel.fromMap({
        'id': 'ped-1',
        'evento_id': 'ev-1',
        'usuario_id': 'u1',
        'status': 'pago',
        'valor_total': 200,
        'metodo_pagamento': 'pix',
        'criado_em': '2026-11-18T12:00:00Z',
        'itens': [
          {
            'ingresso_tipo_id': 't1',
            'nome': 'Pista',
            'quantidade': 2,
            'preco_unitario': 100,
            'subtotal': 200,
          },
        ],
      });
      expect(pedido.usuarioId, 'u1');
      expect(pedido.criadoEm, isNotNull);
      expect(pedido.itens, hasLength(1));
      expect(pedido.pago, isTrue);
    });
  });
}
