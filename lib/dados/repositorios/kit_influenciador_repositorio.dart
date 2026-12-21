import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/kit_influenciador_model.dart';

class KitInfluenciadorRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(KitInfluenciadorModel kit) async {
    await _supabase.table('kits_influenciador').insert(kit.toMap());
  }

  Future<void> atualizar(KitInfluenciadorModel kit) async {
    await _supabase
        .table('kits_influenciador')
        .update(kit.toMap())
        .eq('id', kit.id!);
  }

  Future<void> deletar(String id) async {
    await _supabase.table('kits_influenciador').delete().eq('id', id);
  }

  Future<List<KitInfluenciadorModel>> listarPorTalento(String talentoId) async {
    final data = await _supabase
        .table('kits_influenciador')
        .select()
        .eq('talento_id', talentoId);
    return (data as List)
        .map((e) => KitInfluenciadorModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<KitInfluenciadorModel>> listarTodos() async {
    final data = await _supabase.table('kits_influenciador').select();
    return (data as List)
        .map((e) => KitInfluenciadorModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
