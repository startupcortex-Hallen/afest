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
    await _supabase.consulta(
      () => _supabase.table('cidades').insert(cidade.toMap()..remove('id')),
      nome: 'criar_cidade',
    );
  }

  Future<void> atualizar(CidadeModel cidade) async {
    await _supabase.consulta(
      () => _supabase
          .table('cidades')
          .update(cidade.toMap()..remove('id'))
          .eq('id', cidade.id!),
      nome: 'atualizar_cidade',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('cidades').delete().eq('id', id),
      nome: 'excluir_cidade',
    );
  }
}
