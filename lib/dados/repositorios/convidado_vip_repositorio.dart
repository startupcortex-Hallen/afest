import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/convidado_vip_model.dart';

class ConvidadoVipRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(ConvidadoVipModel convidado) async {
    await _supabase.table('convidados_vip').insert(convidado.toMap());
  }

  Future<void> atualizar(ConvidadoVipModel convidado) async {
    await _supabase
        .table('convidados_vip')
        .update({
          'nome': convidado.nome,
          'funcao': convidado.funcao,
          'foto_url': convidado.fotoUrl,
        })
        .eq('id', convidado.id!);
  }

  Future<List<ConvidadoVipModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase
        .table('convidados_vip')
        .select()
        .eq('evento_id', eventoId);
    return (data as List)
        .map((e) => ConvidadoVipModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deletar(String id) async {
    await _supabase.table('convidados_vip').delete().eq('id', id);
  }
}
