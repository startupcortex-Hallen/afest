import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/supabase_client.dart';

class UsuarioRepositorio {
  final _supabase = SupabaseService();

  Future<UsuarioModel?> buscarPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.table('profiles').select().eq('id', id).maybeSingle(),
      nome: 'perfil',
    );
    return data == null ? null : UsuarioModel.fromMap(data);
  }

  Future<UsuarioModel?> buscarPorEmail(String email) async {
    final data = await _supabase.consulta(
      () =>
          _supabase.table('profiles').select().eq('email', email).maybeSingle(),
      nome: 'perfil_email',
    );
    return data == null ? null : UsuarioModel.fromMap(data);
  }

  Future<Map<String, dynamic>?> buscarPerfilPublico(String id) async {
    return _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'perfil_publico',
    );
  }

  Future<List<UsuarioModel>> listarTodos() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('profiles')
          .select()
          .order('criado_em', ascending: false),
      nome: 'perfis_admin',
    );
    return UsuarioModel.fromMapList(data);
  }

  Future<List<UsuarioModel>> listarPorCargo(String cargo) async {
    final data = await _supabase.consulta(
      () => _supabase.table('profiles').select().eq('tipo_usuario', cargo),
      nome: 'perfis_cargo',
    );
    return UsuarioModel.fromMapList(data);
  }

  Future<void> atualizar(UsuarioModel usuario) async {
    if (usuario.id == null) return;
    await _supabase.consulta(
      () => _supabase
          .table('profiles')
          .update(usuario.toMap())
          .eq('id', usuario.id!),
      nome: 'atualizar_perfil',
    );
  }

  Future<List<Map<String, dynamic>>> listarOrganizadores() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('organizadores')
          .select()
          .order('criado_em', ascending: false),
      nome: 'organizadores',
    );
    return data.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>?> buscarOrganizadorDoPerfil(
    String profileId,
  ) async {
    return _supabase.consulta(
      () => _supabase
          .table('organizadores')
          .select()
          .eq('profile_id', profileId)
          .maybeSingle(),
      nome: 'organizador_perfil',
    );
  }

  Future<void> aprovarOrganizador(
    String profileId,
    bool aprovar, {
    String? motivo,
  }) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_aprovar_organizador',
        params: {
          'p_profile_id': profileId,
          'p_aprovar': aprovar,
          'p_motivo': motivo,
        },
      ),
      nome: 'aprovar_organizador',
    );
  }

  Future<void> alterarTipoUsuario(String userId, String tipo) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_alterar_tipo_usuario',
        params: {'p_user_id': userId, 'p_tipo': tipo},
      ),
      nome: 'alterar_tipo_usuario',
    );
  }

  Future<void> anonimizarContaAdmin(String userId) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_anonimizar_conta',
        params: {'p_user_id': userId},
      ),
      nome: 'anonimizar_conta',
    );
  }

  Future<List<Map<String, dynamic>>> listarFuncoes() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('usuario_funcoes')
          .select('profile_id,funcao,status')
          .order('criado_em'),
      nome: 'usuario_funcoes',
    );
    return data;
  }

  Future<Map<String, dynamic>> alterarStatusUsuario(
    String userId,
    String status, {
    String? motivo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_alterar_status_usuario',
        params: {
          'p_user_id': userId,
          'p_status': status,
          'p_motivo': motivo,
        },
      ),
      nome: 'alterar_status_usuario',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> atribuirFuncao(
    String userId,
    String funcao, {
    String status = 'ativo',
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_atribuir_funcao',
        params: {
          'p_user_id': userId,
          'p_funcao': funcao,
          'p_status': status,
        },
      ),
      nome: 'atribuir_funcao',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> removerFuncao(
    String userId,
    String funcao,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_remover_funcao',
        params: {'p_user_id': userId, 'p_funcao': funcao},
      ),
      nome: 'remover_funcao',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> moderarOrganizador(
    String profileId,
    String status, {
    String? motivo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_moderar_organizador',
        params: {
          'p_profile_id': profileId,
          'p_status': status,
          'p_motivo': motivo,
        },
      ),
      nome: 'moderar_organizador',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
