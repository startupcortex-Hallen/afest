import 'package:afest/dados/modelos/talento_model.dart';
import 'package:afest/dados/supabase_client.dart';

class TalentoRepositorio {
  final _supabase = SupabaseService();

  Future<TalentoModel?> buscarPorPerfil(String profileId) async {
    if (profileId.isEmpty) return null;
    final talento = await _supabase.consulta(
      () => _supabase
          .table('talentos')
          .select()
          .eq('profile_id', profileId)
          .maybeSingle(),
      nome: 'talento_perfil',
    );
    if (talento == null) return null;
    final perfil = await _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select('id,nome,avatar_url,tipo_usuario')
          .eq('id', profileId)
          .maybeSingle(),
      nome: 'talento_perfil_publico',
    );
    return TalentoModel.fromMap({...talento, ...?perfil});
  }

  Future<List<TalentoModel>> listarPorPerfis(List<String> profileIds) async {
    if (profileIds.isEmpty) return [];
    final dados = await _supabase.consulta(
      () => _supabase
          .table('talentos')
          .select()
          .inFilter('profile_id', profileIds),
      nome: 'talentos_por_perfis',
    );
    final perfis = await _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select('id,nome,avatar_url,tipo_usuario')
          .inFilter('id', profileIds),
      nome: 'perfis_talentos',
    );
    final mapa = <String, Map<String, dynamic>>{
      for (final perfil in perfis) perfil['id'] as String: perfil,
    };
    return dados
        .map(
          (talento) => TalentoModel.fromMap({
            ...talento,
            ...?mapa[talento['profile_id']?.toString()],
          }),
        )
        .toList();
  }

  Future<void> salvar(TalentoModel talento) async {
    await _supabase.consulta(
      () => _supabase
          .table('talentos')
          .upsert(talento.toUpsertMap(), onConflict: 'profile_id'),
      nome: 'salvar_talento',
    );
  }
}
