import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/supabase_client.dart';

class CidadeRepositorio {
  final _supabase = SupabaseService();

  Future<List<CidadeModel>> listarAtivas() async {
    final data = await _supabase.consulta(
      () => _supabase.table('cidades').select().eq('ativo', true).order('nome'),
      nome: 'cidades',
    );
    return CidadeModel.fromMapList(data);
  }

  Future<List<CidadeModel>> listarTodas() async {
    final data = await _supabase.consulta(
      () => _supabase.table('cidades').select().order('nome'),
      nome: 'cidades_todas',
    );
    return CidadeModel.fromMapList(data);
  }

  Future<CidadeModel?> buscarPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.table('cidades').select().eq('id', id).maybeSingle(),
      nome: 'cidade',
    );
    return data == null ? null : CidadeModel.fromMap(data);
  }

  Future<void> inserir(CidadeModel cidade) async {
    await salvarAdmin(
      nome: cidade.nome,
      estado: cidade.estado,
      uf: cidade.uf,
      ativo: cidade.ativo == 1,
    );
  }

  Future<void> atualizar(CidadeModel cidade) async {
    await salvarAdmin(
      id: cidade.id,
      nome: cidade.nome,
      estado: cidade.estado,
      uf: cidade.uf,
      ativo: cidade.ativo == 1,
    );
  }

  Future<void> deletar(String id) async {
    await excluirAdmin(id);
  }

  Future<Map<String, dynamic>> salvarAdmin({
    String? id,
    required String nome,
    required String estado,
    required String uf,
    required bool ativo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_cidade',
        params: {
          'p_id': id,
          'p_nome': nome,
          'p_estado': estado,
          'p_uf': uf,
          'p_ativo': ativo,
        },
      ),
      nome: 'salvar_cidade',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirAdmin(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_cidade',
        params: {'p_id': id},
      ),
      nome: 'excluir_cidade',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
