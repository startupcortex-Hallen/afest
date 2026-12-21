import 'package:afest/dados/modelos/categoria_model.dart';
import 'package:afest/dados/supabase_client.dart';

class CategoriaRepositorio {
  final _supabase = SupabaseService();

  Future<List<CategoriaModel>> listarTodas() async {
    final data = await _supabase.consulta(
      () => _supabase.table('categorias').select().order('ordem').order('nome'),
      nome: 'categorias',
    );
    return CategoriaModel.fromMapList(data);
  }

  Future<List<CategoriaModel>> listarAtivas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('categorias')
          .select()
          .eq('status', 'ativo')
          .order('ordem')
          .order('nome'),
      nome: 'categorias_ativas',
    );
    return CategoriaModel.fromMapList(data);
  }

  Future<CategoriaModel?> buscarPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.table('categorias').select().eq('id', id).maybeSingle(),
      nome: 'categoria',
    );
    return data == null ? null : CategoriaModel.fromMap(data);
  }

  Future<void> inserir(CategoriaModel categoria) async {
    await _supabase.consulta(
      () => _supabase.table('categorias').insert({
        'nome': categoria.nome,
        'icone': categoria.icone,
        'status': categoria.status,
        'ordem': categoria.ordem,
      }),
      nome: 'criar_categoria',
    );
  }

  Future<void> atualizar(CategoriaModel categoria) async {
    await _supabase.consulta(
      () => _supabase
          .table('categorias')
          .update({
            'nome': categoria.nome,
            'icone': categoria.icone,
            'status': categoria.status,
            'ordem': categoria.ordem,
          })
          .eq('id', categoria.id!),
      nome: 'atualizar_categoria',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('categorias').delete().eq('id', id),
      nome: 'excluir_categoria',
    );
  }
}
