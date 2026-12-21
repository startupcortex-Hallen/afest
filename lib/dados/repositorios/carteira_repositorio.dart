import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/carteira_model.dart';

class CarteiraRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(CarteiraModel carteira) async {
    await _supabase.table('carteiras').insert(carteira.toMap());
  }

  Future<CarteiraModel?> buscarPorUsuario(String usuarioId) async {
    final data = await _supabase
        .table('carteiras')
        .select()
        .eq('usuario_id', usuarioId)
        .maybeSingle();
    return data != null ? CarteiraModel.fromMap(data) : null;
  }

  Future<void> atualizarSaldo(String carteiraId, double saldo) async {
    await _supabase
        .table('carteiras')
        .update({
          'saldo': saldo,
          'atualizado_em': DateTime.now().toIso8601String(),
        })
        .eq('id', carteiraId);
  }
}
