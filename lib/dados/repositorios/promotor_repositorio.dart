import 'package:afest/core/ajudantes.dart';
import 'package:afest/dados/modelos/promotor_model.dart';
import 'package:afest/dados/supabase_client.dart';

class PromotorRepositorio {
  final _supabase = SupabaseService();

  Future<List<PromotorModel>> listar() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('promotores')
          .select()
          .order('criado_em', ascending: false),
      nome: 'promotores',
    );
    final promotores = PromotorModel.fromMapList(data);
    if (promotores.isEmpty) return promotores;

    final ids = promotores
        .map((p) => p.profileId)
        .where((id) => id.isNotEmpty)
        .toList();
    final perfis = await _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select('id,nome,avatar_url')
          .inFilter('id', ids),
      nome: 'perfis_promotores',
    );
    final mapa = <String, Map<String, dynamic>>{
      for (final perfil in perfis.cast<Map<String, dynamic>>())
        perfil['id'] as String: perfil,
    };
    return promotores
        .map(
          (promotor) => PromotorModel(
            id: promotor.id,
            profileId: promotor.profileId,
            codigo: promotor.codigo,
            comissaoPercentual: promotor.comissaoPercentual,
            ativo: promotor.ativo,
            criadoEm: promotor.criadoEm,
            nome: mapa[promotor.profileId]?['nome'] as String?,
            avatarUrl: mapa[promotor.profileId]?['avatar_url'] as String?,
          ),
        )
        .toList();
  }

  Future<List<ComissaoModel>> listarComissoes() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('comissoes')
          .select()
          .order('criado_em', ascending: false)
          .limit(200),
      nome: 'comissoes',
    );
    return ComissaoModel.fromMapList(data);
  }

  Future<List<Map<String, dynamic>>> buscarUsuarios(String termo) async {
    var query = _supabase
        .table('perfis_publicos')
        .select('id,nome,avatar_url,tipo_usuario');
    if (termo.trim().isNotEmpty) {
      query = query.ilike('nome', '%${termo.trim()}%');
    }
    final data = await _supabase.consulta(
      () => query.order('nome').limit(30),
      nome: 'usuarios_promotores',
    );
    return data.cast<Map<String, dynamic>>();
  }

  Future<void> inserir(PromotorModel promotor) async {
    await _supabase.consulta(
      () => _supabase.table('promotores').insert(promotor.toInsertMap()),
      nome: 'criar_promotor',
    );
  }

  Future<void> atualizar(PromotorModel promotor) async {
    await _supabase.consulta(
      () => _supabase
          .table('promotores')
          .update(promotor.toUpdateMap())
          .eq('id', promotor.id!),
      nome: 'atualizar_promotor',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('promotores').delete().eq('id', id),
      nome: 'excluir_promotor',
    );
  }

  static String normalizarTermo(String termo) =>
      filtroIlikePostgrest('nome', termo);
}
