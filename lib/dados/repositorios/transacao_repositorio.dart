import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/transacao_model.dart';

class TransacaoRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(TransacaoModel transacao) async {
    await _supabase.table('transacoes').insert(transacao.toMap());
  }

  Future<List<TransacaoModel>> listarPorCarteira(String carteiraId) async {
    final data = await _supabase
        .table('transacoes')
        .select()
        .eq('carteira_id', carteiraId)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => TransacaoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
