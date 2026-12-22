import 'package:afest/dados/modelos/categoria_profissional_model.dart';
import 'package:afest/dados/supabase_client.dart';

class CategoriaProfissionalRepositorio {
  final _supabase = SupabaseService();

  Future<List<CategoriaProfissionalModel>> listarAtivas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('categorias_profissionais')
          .select()
          .eq('ativo', true)
          .order('ordem')
          .order('nome'),
      nome: 'categorias_profissionais_ativas',
    );
    return CategoriaProfissionalModel.fromMapList(data);
  }

  Future<List<CategoriaProfissionalModel>> listarTodas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('categorias_profissionais')
          .select()
          .order('ordem')
          .order('nome'),
      nome: 'categorias_profissionais',
    );
    return CategoriaProfissionalModel.fromMapList(data);
  }

  Future<Map<String, dynamic>> salvarAdmin({
    String? id,
    required String nome,
    String? icone,
    String? descricao,
    required bool ativo,
    required int ordem,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_categoria_profissional',
        params: {
          'p_id': id,
          'p_nome': nome,
          'p_icone': icone,
          'p_descricao': descricao,
          'p_ativo': ativo,
          'p_ordem': ordem,
        },
      ),
      nome: 'salvar_categoria_profissional',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirAdmin(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_categoria_profissional',
        params: {'p_id': id},
      ),
      nome: 'excluir_categoria_profissional',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
