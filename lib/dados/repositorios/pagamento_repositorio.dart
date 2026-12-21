import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/supabase_client.dart';

class PagamentoServico {
  final _supabase = SupabaseService();

  Map<String, dynamic>? _decodificarDetalhes(Object? detalhes) {
    if (detalhes is Map<String, dynamic>) return detalhes;
    if (detalhes is Map) return detalhes.cast<String, dynamic>();
    if (detalhes is String && detalhes.trim().isNotEmpty) {
      try {
        final decodificado = jsonDecode(detalhes);
        if (decodificado is Map<String, dynamic>) return decodificado;
        if (decodificado is Map) return decodificado.cast<String, dynamic>();
      } catch (_) {}
    }
    return null;
  }

  Future<PagamentoIniciadoModel> iniciar({
    required String pedidoId,
    required String metodo,
  }) async {
    try {
      final resposta = await comTimeout(
        _supabase.functions.invoke(
          'criar-pagamento',
          body: {'pedido_id': pedidoId, 'metodo': metodo},
        ),
        timeout: const Duration(seconds: 40),
        operacao: 'criar_pagamento',
      );

      final dados = resposta.data;
      if (dados is Map<String, dynamic>) {
        if (dados['error'] != null) {
          throw AppException(
            (dados['error'] ?? 'GATEWAY_ERRO').toString(),
            (dados['message'] ?? 'Falha ao iniciar pagamento.').toString(),
          );
        }
        return PagamentoIniciadoModel.fromMap(dados);
      }
      throw const AppException(
        'GATEWAY_ERRO',
        'Resposta inválida do gateway de pagamento.',
      );
    } on FunctionException catch (e) {
      final detalhes = _decodificarDetalhes(e.details);
      if (detalhes != null) {
        throw AppException(
          (detalhes['error'] ?? 'GATEWAY_ERRO').toString(),
          (detalhes['message'] ?? 'Falha ao iniciar pagamento.').toString(),
          e,
        );
      }
      throw AppException(
        'GATEWAY_ERRO',
        'Não foi possível iniciar o pagamento.',
        e,
      );
    } catch (e) {
      throw Erros.tratar(e, fallback: 'Não foi possível iniciar o pagamento.');
    }
  }
}
