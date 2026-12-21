import 'package:afest/dados/modelos/organizador_model.dart';
import 'package:afest/dados/supabase_client.dart';

class OrganizadorRepositorio {
  final _supabase = SupabaseService();

  Future<OrganizadorModel?> buscarPublico(String profileId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_organizadores_publicos')
          .select()
          .eq('id', profileId)
          .maybeSingle(),
      nome: 'organizador_publico',
    );
    return data == null ? null : OrganizadorModel.fromMap(data);
  }

  Future<OrganizadorModel?> buscarMeu(String profileId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('organizadores')
          .select()
          .eq('profile_id', profileId)
          .maybeSingle(),
      nome: 'meu_organizador',
    );
    if (data == null) return null;
    return OrganizadorModel(
      id: (data['profile_id'] ?? '') as String,
      nome: (data['nome_empresa'] ?? 'Organizador') as String,
      nomeEmpresa: data['nome_empresa'] as String?,
      descricao: data['descricao'] as String?,
      logoUrl: data['logo_url'] as String?,
      instagram: data['instagram'] as String?,
      whatsapp: data['whatsapp'] as String?,
      site: data['site'] as String?,
      emailContato: data['email_contato'] as String?,
      telefoneContato: data['telefone_contato'] as String?,
      statusAprovacao: (data['status_aprovacao'] ?? 'pendente') as String,
    );
  }

  Future<void> atualizarPerfil({
    required String profileId,
    required String nomeEmpresa,
    String? descricao,
    String? instagram,
    String? whatsapp,
    String? site,
    String? logoUrl,
  }) async {
    await _supabase.consulta(
      () => _supabase
          .table('organizadores')
          .update({
            'nome_empresa': nomeEmpresa.trim(),
            'descricao': _limpar(descricao),
            'instagram': _limpar(instagram),
            'whatsapp': _limpar(whatsapp),
            'site': _limpar(site),
            'logo_url': _limpar(logoUrl),
          })
          .eq('profile_id', profileId),
      nome: 'atualizar_organizador',
    );
  }

  Future<OrganizadorModel> solicitar({
    required String nomeEmpresa,
    String? documento,
    String? descricao,
    String? whatsapp,
    String? instagram,
  }) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'solicitar_organizador',
        params: {
          'p_nome_empresa': nomeEmpresa.trim(),
          'p_documento': _limpar(documento),
          'p_descricao': _limpar(descricao),
          'p_whatsapp': _limpar(whatsapp),
          'p_instagram': _limpar(instagram),
        },
      ),
      nome: 'solicitar_organizador',
    );
    final atual = await buscarMeu(_supabase.usuarioId ?? '');
    return atual ??
        OrganizadorModel(
          id: _supabase.usuarioId ?? '',
          nome: nomeEmpresa,
          nomeEmpresa: nomeEmpresa,
          statusAprovacao: 'pendente',
        );
  }

  Future<List<OrganizadorModel>> listarAdmin() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('organizadores')
          .select()
          .order('criado_em', ascending: false),
      nome: 'organizadores_admin',
    );
    if (data.isEmpty) return [];
    final ids = data
        .map((row) => row['profile_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    final perfis = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase.consulta(
            () => _supabase
                .table('profiles')
                .select('id,nome,avatar_url')
                .inFilter('id', ids),
            nome: 'perfis_organizadores_admin',
          );
    final porId = {
      for (final perfil in perfis) perfil['id']?.toString() ?? '': perfil,
    };
    return data.map((row) {
      final perfil = porId[row['profile_id']?.toString() ?? ''];
      return OrganizadorModel(
        id: (row['profile_id'] ?? '') as String,
        nome:
            (perfil?['nome'] ?? row['nome_empresa'] ?? 'Organizador') as String,
        avatarUrl: perfil?['avatar_url'] as String?,
        nomeEmpresa: row['nome_empresa'] as String?,
        descricao: row['descricao'] as String?,
        logoUrl: row['logo_url'] as String?,
        instagram: row['instagram'] as String?,
        whatsapp: row['whatsapp'] as String?,
        site: row['site'] as String?,
        emailContato: row['email_contato'] as String?,
        telefoneContato: row['telefone_contato'] as String?,
        statusAprovacao: (row['status_aprovacao'] ?? 'pendente') as String,
      );
    }).toList();
  }

  String? _limpar(String? valor) {
    final texto = (valor ?? '').trim();
    return texto.isEmpty ? null : texto;
  }
}
