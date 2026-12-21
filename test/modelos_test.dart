import 'package:flutter_test/flutter_test.dart';
import 'package:afest/dados/modelos/artista_lineup_model.dart';
import 'package:afest/dados/modelos/convidado_vip_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/dados/modelos/item_aluguel_model.dart';
import 'package:afest/dados/modelos/pedido_aluguel_model.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/modelos/servico_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/modelos/usuario_model.dart';

void main() {
  test('mapeia perfil sem expor campos administrativos no update', () {
    final usuario = UsuarioModel.fromMap({
      'id': 'u1',
      'nome': 'Ana',
      'email': 'ana@afest.app',
      'tipo_usuario': 'organizador',
      'status': 'ativo',
      'criado_em': '2026-01-01T00:00:00Z',
    });
    expect(usuario.cargo, 'organizador');
    expect(usuario.toMap().containsKey('tipo_usuario'), isFalse);
    expect(usuario.toMap().containsKey('status'), isFalse);
  });

  test('mapeia evento canônico e view pública', () {
    final evento = EventoModel.fromMap({
      'id': 'e1',
      'organizador_id': 'o1',
      'nome': 'Festival',
      'data_inicio': '2026-12-01T22:00:00Z',
      'data_fim': '2026-12-02T02:00:00Z',
      'preco': 120.5,
      'status': 'publicado',
      'endereco': 'Praça Central',
      'categoria_nome': 'Show ao Vivo',
    });
    expect(evento.titulo, 'Festival');
    expect(evento.publicado, isTrue);
    expect(evento.preco, 120.5);
    expect(evento.data, '2026-12-01');
    expect(evento.categoriaNome, 'Show ao Vivo');
  });

  test('mapeia ingresso da view detalhada', () {
    final ingresso = IngressoModel.fromMap({
      'ingresso_id': 'i1',
      'pedido_id': 'p1',
      'evento_id': 'e1',
      'usuario_id': 'u1',
      'qr_code': 'AFEST:abc',
      'status': 'ativo',
      'evento_nome': 'Festival',
      'tipo_nome': 'VIP',
      'preco': 150,
      'emitido_em': '2026-11-01T10:00:00Z',
    });
    expect(ingresso.id, 'i1');
    expect(ingresso.tipo, 'VIP');
    expect(ingresso.ativo, isTrue);
    expect(ingresso.statusExibicao, 'Ativo');
  });

  test('lote calcula disponibilidade real', () {
    final lote = TipoIngressoModel.fromMap({
      'id': 't1',
      'evento_id': 'e1',
      'nome': 'Lote 1',
      'preco': 50,
      'quantidade_disponivel': 10,
      'quantidade_vendida': 7,
      'quantidade_reservada': 2,
      'status': 'ativo',
    });
    expect(lote.quantidadeRestante, 1);
    expect(lote.disponivelParaVenda, isTrue);
  });

  test('evento e ingresso exibem data/hora de Brasília', () {
    final evento = EventoModel.fromMap({
      'id': 'e1',
      'organizador_id': 'o1',
      'nome': 'Festival',
      'data_inicio': '2026-12-02T01:00:00Z',
      'data_fim': '2026-12-02T04:00:00Z',
      'status': 'publicado',
    });
    expect(evento.data, '2026-12-01');
    expect(evento.horario, '22:00');

    final ingresso = IngressoModel.fromMap({
      'ingresso_id': 'i1',
      'evento_id': 'e1',
      'usuario_id': 'u1',
      'data_inicio': '2026-12-02T01:00:00Z',
      'status': 'ativo',
    });
    expect(ingresso.dataEvento, '01/12/2026 22:00');
  });

  test('modelos de catálogo não enviam id nulo no insert', () {
    final servico = ServicoModel(
      prestadorId: 'p1',
      nome: 'Buffet',
      preco: 100,
      criadoEm: '2026-01-01T00:00:00Z',
    );
    final item = ItemAluguelModel(
      prestadorId: 'p1',
      nome: 'Caixa de som',
      categoria: 'Som',
      precoDiaria: 50,
      criadoEm: '2026-01-01T00:00:00Z',
    );
    final pedido = PedidoAluguelModel(
      itemId: 'i1',
      locatarioId: 'u1',
      dataInicio: '2026-12-01',
      dataFim: '2026-12-02',
      valorTotal: 50,
      criadoEm: '2026-01-01T00:00:00Z',
    );
    final convidado = ConvidadoVipModel(eventoId: 'e1', nome: 'Ana');

    expect(servico.toMap().containsKey('id'), isFalse);
    expect(item.toMap().containsKey('id'), isFalse);
    expect(pedido.toMap().containsKey('id'), isFalse);
    expect(convidado.toMap().containsKey('id'), isFalse);
  });

  test('mapeia lineup público do evento', () {
    final artista = ArtistaLineupModel.fromMap({
      'evento_id': 'e1',
      'artista_id': 'a1',
      'nome': 'Marina Costa',
      'avatar_url': 'https://example.com/marina.jpg',
      'tipo_usuario': 'artista',
      'funcao': 'Atração principal',
      'ordem': 1,
    });
    expect(artista.nome, 'Marina Costa');
    expect(artista.tipoUsuario, 'artista');
    expect(artista.funcao, 'Atração principal');
    expect(artista.ordem, 1);
  });

  test('checkout usa sandbox fora de produção e cai no init_point', () {
    final comSandbox = PagamentoIniciadoModel(
      pedidoId: 'p1',
      tipo: 'cartao',
      status: 'pendente',
      initPoint: 'https://mp/prod',
      sandboxInitPoint: 'https://mp/sandbox',
    );
    expect(comSandbox.urlCheckout, 'https://mp/sandbox');

    final semSandbox = PagamentoIniciadoModel(
      pedidoId: 'p1',
      tipo: 'cartao',
      status: 'pendente',
      initPoint: 'https://mp/prod',
    );
    expect(semSandbox.urlCheckout, 'https://mp/prod');
  });

  test('pedido pago não requer pagamento e expõe itens', () {
    final pedido = PedidoModel.fromMap({
      'pedido_id': 'p1',
      'evento_id': 'e1',
      'status': 'pago',
      'valor_total': 100,
      'metodo_pagamento': 'pix',
      'requer_pagamento': false,
      'itens': [
        {
          'ingresso_tipo_id': 't1',
          'nome': 'Lote 1',
          'quantidade': 2,
          'preco_unitario': 50,
          'subtotal': 100,
        },
      ],
    });
    expect(pedido.pago, isTrue);
    expect(pedido.requerPagamento, isFalse);
    expect(pedido.itens.single.quantidade, 2);
  });
}
