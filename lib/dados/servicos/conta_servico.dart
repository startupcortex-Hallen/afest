import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/supabase_client.dart';

class ContaServico {
  final _supabase = SupabaseService();

  Future<void> excluirMinhaConta() async {
    try {
      final resposta = await comTimeout(
        _supabase.functions.invoke('excluir-conta', body: const {}),
        timeout: const Duration(seconds: 40),
        operacao: 'excluir_conta',
      );
      final dados = resposta.data;
      if (dados is Map && dados['error'] != null) {
        throw AppException(
          (dados['error'] ?? 'EXCLUSAO_FALHOU').toString(),
          (dados['message'] ?? 'Não foi possível excluir a conta.').toString(),
        );
      }
      await _supabase.auth.signOut();
    } on FunctionException catch (e) {
      final detalhes = e.details;
      if (detalhes is Map) {
        throw AppException(
          (detalhes['error'] ?? 'EXCLUSAO_FALHOU').toString(),
          (detalhes['message'] ?? 'Não foi possível excluir a conta.')
              .toString(),
          e,
        );
      }
      throw AppException(
        'EXCLUSAO_FALHOU',
        'Não foi possível excluir a conta.',
        e,
      );
    } catch (e) {
      throw Erros.tratar(e, fallback: 'Não foi possível excluir a conta.');
    }
  }

  Future<void> excluirContaDeUsuario(String usuarioId) async {
    try {
      final resposta = await comTimeout(
        _supabase.functions.invoke(
          'excluir-conta',
          body: {'usuario_id': usuarioId},
        ),
        timeout: const Duration(seconds: 40),
        operacao: 'admin_excluir_conta',
      );
      final dados = resposta.data;
      if (dados is Map && dados['error'] != null) {
        throw AppException(
          (dados['error'] ?? 'EXCLUSAO_FALHOU').toString(),
          (dados['message'] ?? 'Não foi possível excluir a conta.').toString(),
        );
      }
    } on FunctionException catch (e) {
      final detalhes = e.details;
      if (detalhes is Map) {
        throw AppException(
          (detalhes['error'] ?? 'EXCLUSAO_FALHOU').toString(),
          (detalhes['message'] ?? 'Não foi possível excluir a conta.')
              .toString(),
          e,
        );
      }
      throw AppException(
        'EXCLUSAO_FALHOU',
        'Não foi possível excluir a conta.',
        e,
      );
    } catch (e) {
      throw Erros.tratar(e, fallback: 'Não foi possível excluir a conta.');
    }
  }
}
