import 'package:afest/core/ajudantes.dart';
import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/item_aluguel_model.dart';

class ItemAluguelRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(ItemAluguelModel item) async {
    await _supabase.table('itens_aluguel').insert(item.toMap());
  }

  Future<void> atualizar(ItemAluguelModel item) async {
    await _supabase
        .table('itens_aluguel')
        .update(item.toMap())
        .eq('id', item.id!);
  }

  Future<void> deletar(String id) async {
    await _supabase.table('itens_aluguel').delete().eq('id', id);
  }

  Future<ItemAluguelModel?> buscarPorId(String id) async {
    final data = await _supabase
        .table('itens_aluguel')
        .select()
        .eq('id', id)
        .maybeSingle();
    return data != null ? ItemAluguelModel.fromMap(data) : null;
  }

  Future<List<ItemAluguelModel>> listarDisponiveis() async {
    final data = await _supabase
        .table('itens_aluguel')
        .select()
        .eq('disponivel', 1)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => ItemAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ItemAluguelModel>> listarPorPrestador(String prestadorId) async {
    final data = await _supabase
        .table('itens_aluguel')
        .select()
        .eq('prestador_id', prestadorId)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => ItemAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ItemAluguelModel>> listarPorCategoria(String categoria) async {
    final data = await _supabase
        .table('itens_aluguel')
        .select()
        .eq('categoria', categoria)
        .eq('disponivel', 1)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => ItemAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ItemAluguelModel>> buscar(String termo) async {
    final data = await _supabase
        .table('itens_aluguel')
        .select()
        .or(
          '${filtroIlikePostgrest('nome', termo)},'
          '${filtroIlikePostgrest('descricao', termo)},'
          '${filtroIlikePostgrest('categoria', termo)}',
        )
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => ItemAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
