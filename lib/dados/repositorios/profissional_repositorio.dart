import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/dados/modelos/servico_model.dart';
import 'package:afest/dados/supabase_client.dart';

class ProfissionalRepositorio {
  final _supabase = SupabaseService();

  Future<List<ProfissionalModel>> listarPublicos() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_profissionais_publicos')
          .select()
          .order('criado_em', ascending: false),
      nome: 'profissionais_publicos',
    );
    final lista = data
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    return ProfissionalModel.fromMapList(lista);
  }

  Future<ProfissionalModel?> buscarPublicoPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_profissionais_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'profissional_publico',
    );
    return data == null ? null : ProfissionalModel.fromMap(data);
  }

  Future<ProfissionalModel?> buscarPorProfileId(String profileId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('profissionais')
          .select()
          .eq('profile_id', profileId)
          .maybeSingle(),
      nome: 'meu_profissional',
    );
    return data == null ? null : ProfissionalModel.fromMap(data);
  }

  Future<void> salvarMeu({
    required String profileId,
    required String categoriaId,
    required String nomeProfissional,
    String? descricao,
    String? cidadeId,
    String? telefone,
    String? whatsapp,
    String? instagram,
    String? site,
    required bool disponivel,
    required bool existente,
  }) async {
    final dados = {
      'categoria_id': categoriaId,
      'nome_profissional': nomeProfissional.trim(),
      'descricao': _limpar(descricao),
      'cidade_id': cidadeId,
      'telefone': _limpar(telefone),
      'whatsapp': _limpar(whatsapp),
      'instagram': _limpar(instagram),
      'site': _limpar(site),
      'disponivel': disponivel,
    };
    if (existente) {
      await _supabase.consulta(
        () => _supabase
            .table('profissionais')
            .update(dados)
            .eq('profile_id', profileId),
        nome: 'atualizar_profissional',
      );
    } else {
      await _supabase.consulta(
        () => _supabase.table('profissionais').insert({
          'profile_id': profileId,
          ...dados,
        }),
        nome: 'criar_profissional',
      );
    }
  }

  Future<void> deletarMeu(String profileId) async {
    await _supabase.consulta(
      () => _supabase
          .table('profissionais')
          .delete()
          .eq('profile_id', profileId),
      nome: 'excluir_profissional',
    );
  }

  Future<List<ServicoModel>> listarServicosPublicos(String prestadorId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_servicos_publicos')
          .select()
          .eq('prestador_id', prestadorId)
          .order('criado_em', ascending: false),
      nome: 'servicos_publicos_profissional',
    );
    return ServicoModel.fromMapList(data);
  }

  Future<List<ProfissionalModel>> listarAdmin() async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('admin_listar_profissionais'),
      nome: 'profissionais_admin',
    );
    final lista = (data as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    return ProfissionalModel.fromMapList(lista);
  }

  Future<Map<String, dynamic>> salvarAdmin({
    required String id,
    required String categoriaId,
    required String nomeProfissional,
    String? descricao,
    String? cidadeId,
    String? telefone,
    String? whatsapp,
    String? instagram,
    String? site,
    required bool disponivel,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_profissional',
        params: {
          'p_id': id,
          'p_categoria_id': categoriaId,
          'p_nome_profissional': nomeProfissional,
          'p_descricao': descricao,
          'p_cidade_id': cidadeId,
          'p_telefone': telefone,
          'p_whatsapp': whatsapp,
          'p_instagram': instagram,
          'p_site': site,
          'p_disponivel': disponivel,
        },
      ),
      nome: 'salvar_profissional_admin',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirAdmin(String profissionalId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_profissional',
        params: {'p_id': profissionalId},
      ),
      nome: 'excluir_profissional_admin',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> moderarAdmin(
    String profissionalId,
    String status, {
    String? motivo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_moderar_profissional',
        params: {
          'p_profissional_id': profissionalId,
          'p_status': status,
          'p_motivo': motivo,
        },
      ),
      nome: 'moderar_profissional',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  String? _limpar(String? valor) {
    final texto = (valor ?? '').trim();
    return texto.isEmpty ? null : texto;
  }
}
