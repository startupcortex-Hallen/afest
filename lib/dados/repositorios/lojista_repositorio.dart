import 'package:afest/dados/modelos/lojista_model.dart';
import 'package:afest/dados/supabase_client.dart';

class LojistaRepositorio {
  final _supabase = SupabaseService();

  Future<List<LojistaModel>> listarAdmin() async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('admin_listar_lojistas'),
      nome: 'lojistas_admin',
    );
    final lista = (data as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    return LojistaModel.fromMapList(lista);
  }

  Future<Map<String, dynamic>> salvarAdmin({
    required String profileId,
    required String nomeLoja,
    String? descricao,
    String? documento,
    String? cidadeId,
    String? telefone,
    String? whatsapp,
    String? instagram,
    String? site,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_lojista',
        params: {
          'p_profile_id': profileId,
          'p_nome_loja': nomeLoja,
          'p_descricao': descricao,
          'p_documento': documento,
          'p_cidade_id': cidadeId,
          'p_telefone': telefone,
          'p_whatsapp': whatsapp,
          'p_instagram': instagram,
          'p_site': site,
        },
      ),
      nome: 'salvar_lojista',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> moderarAdmin(
    String profileId,
    String status, {
    String? motivo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_moderar_lojista',
        params: {
          'p_profile_id': profileId,
          'p_status': status,
          'p_motivo': motivo,
        },
      ),
      nome: 'moderar_lojista',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
