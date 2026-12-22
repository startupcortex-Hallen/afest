import 'package:afest/core/ajudantes.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/supabase_client.dart';

class EventoRepositorio {
  final _supabase = SupabaseService();

  Future<List<EventoModel>> listarPublicos({
    String? cidade,
    String? categoriaId,
    String? termo,
    int limite = 60,
  }) async {
    var query = _supabase.table('vw_eventos_publicos').select();
    if (cidade != null && cidade.trim().isNotEmpty) {
      query = query.ilike('cidade', '%${cidade.trim()}%');
    }
    if (categoriaId != null && categoriaId.isNotEmpty) {
      query = query.eq('categoria_id', categoriaId);
    }
    if (termo != null && termo.trim().isNotEmpty) {
      query = query.or(
        '${filtroIlikePostgrest('nome', termo)},'
        '${filtroIlikePostgrest('descricao', termo)}',
      );
    }
    final data = await _supabase.consulta(
      () => query.order('data_inicio', ascending: true).limit(limite),
      nome: 'eventos_publicos',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listarPopulares({int limite = 20}) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_populares')
          .select()
          .order('ingressos_vendidos', ascending: false)
          .limit(limite),
      nome: 'eventos_populares',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listar360Publicos({
    String? estabelecimentoId,
    int limite = 60,
    int deslocamento = 0,
  }) async {
    final data = await _supabase.consulta(
      () {
        var query = _supabase
            .table('vw_eventos_360_publicos')
            .select();
        if (estabelecimentoId != null && estabelecimentoId.isNotEmpty) {
          query = query.eq('estabelecimento_id', estabelecimentoId);
        }
        return query
            .order('data_inicio', ascending: true)
            .range(deslocamento, deslocamento + limite - 1);
      },
      nome: 'eventos_360_publicos',
    );
    return EventoModel.fromMapList(data);
  }

  Future<EventoModel?> buscar360PorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_360_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'evento_360_publico',
    );
    return data == null ? null : EventoModel.fromMap(data);
  }

  Future<Map<String, dynamic>> verificar360(
    String eventoId, {
    String statusVerificacao = 'verificado',
    String? fonteNome,
    String? fonteUrl,
    String? informacaoIngresso,
    String? atracoes,
    bool? destaque,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_verificar_evento',
        params: {
          'p_evento_id': eventoId,
          'p_status_verificacao': statusVerificacao,
          'p_fonte_nome': fonteNome,
          'p_fonte_url': fonteUrl,
          'p_informacao_ingresso': informacaoIngresso,
          'p_atracoes': atracoes,
          'p_destaque': destaque,
        },
      ),
      nome: 'verificar_evento_360',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> definirDestaque360(
    String eventoId,
    bool destaque,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_definir_destaque_evento',
        params: {'p_evento_id': eventoId, 'p_destaque': destaque},
      ),
      nome: 'destaque_evento_360',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<List<EventoModel>> listarTodos() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('eventos')
          .select()
          .order('criado_em', ascending: false),
      nome: 'eventos_admin',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listarPorOrganizador(String organizadorId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('eventos')
          .select()
          .eq('organizador_id', organizadorId)
          .order('data_inicio', ascending: false),
      nome: 'eventos_organizador',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listarPorCidade(String cidade) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('eventos')
          .select()
          .ilike('cidade', cidade)
          .order('data_inicio', ascending: true),
      nome: 'eventos_cidade',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listarPorCategoria(String categoriaId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_publicos')
          .select()
          .eq('categoria_id', categoriaId)
          .order('data_inicio', ascending: true),
      nome: 'eventos_categoria',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> buscar(String termo) async {
    if (termo.trim().isEmpty) return listarPublicos();
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_publicos')
          .select()
          .or(
            '${filtroIlikePostgrest('nome', termo)},'
            '${filtroIlikePostgrest('descricao', termo)},'
            '${filtroIlikePostgrest('endereco', termo)}',
          )
          .order('data_inicio', ascending: true),
      nome: 'buscar_eventos',
    );
    return EventoModel.fromMapList(data);
  }

  Future<List<EventoModel>> listarPorIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_publicos')
          .select()
          .inFilter('id', ids)
          .order('data_inicio', ascending: true),
      nome: 'eventos_favoritos',
    );
    return EventoModel.fromMapList(data);
  }

  Future<EventoModel?> buscarPorId(String id) async {
    if (id.trim().isEmpty) return null;

    // A view pública traz categoria, organizador, preço mínimo e estoque.
    final publico = await _supabase.consulta(
      () => _supabase
          .table('vw_eventos_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'evento_publico',
    );
    if (publico != null) {
      final extra = await _supabase.consulta(
        () => _supabase
            .table('eventos')
            .select('politica_cancelamento,regras_evento,acessibilidade')
            .eq('id', id)
            .maybeSingle(),
        nome: 'evento_detalhes_extras',
      );
      return EventoModel.fromMap({...publico, if (extra != null) ...extra});
    }

    final data = await _supabase.consulta(
      () => _supabase.table('eventos').select().eq('id', id).maybeSingle(),
      nome: 'evento',
    );
    return data == null ? null : EventoModel.fromMap(data);
  }

  Future<EventoModel> inserir(EventoModel evento) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('eventos')
          .insert(evento.toInsertMap())
          .select()
          .single(),
      nome: 'criar_evento',
    );
    return EventoModel.fromMap(data);
  }

  Future<EventoModel> atualizar(EventoModel evento) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('eventos')
          .update(evento.toUpdateMap())
          .eq('id', evento.id!)
          .select()
          .single(),
      nome: 'atualizar_evento',
    );
    return EventoModel.fromMap(data);
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('eventos').delete().eq('id', id),
      nome: 'excluir_evento',
    );
  }

  Future<String> publicar(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'publicar_evento',
        params: {'p_evento_id': eventoId},
      ),
      nome: 'publicar_evento',
    );
    if (data is Map && data['status'] != null) return data['status'] as String;
    return 'pendente';
  }

  Future<void> cancelar(String eventoId, {String? motivo}) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'cancelar_evento',
        params: {'p_evento_id': eventoId, 'p_motivo': motivo},
      ),
      nome: 'cancelar_evento',
    );
  }

  Future<void> moderar(String eventoId, bool aprovar, {String? motivo}) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_moderar_evento',
        params: {
          'p_evento_id': eventoId,
          'p_aprovar': aprovar,
          'p_motivo': motivo,
        },
      ),
      nome: 'moderar_evento',
    );
  }

  Future<Map<String, dynamic>> dashboardOrganizador() async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('obter_dashboard_organizador'),
      nome: 'dashboard_organizador',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
