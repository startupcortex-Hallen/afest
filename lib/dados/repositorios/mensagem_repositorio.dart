import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/dados/modelos/conversa_model.dart';
import 'package:afest/dados/modelos/mensagem_model.dart';
import 'package:afest/dados/supabase_client.dart';

class MensagemRepositorio {
  final _supabase = SupabaseService();

  Future<List<ConversaResumoModel>> listarConversas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_conversas_usuario')
          .select()
          .order('ultima_mensagem_em', ascending: false, nullsFirst: false),
      nome: 'conversas',
    );
    return ConversaResumoModel.fromMapList(data);
  }

  Future<String> obterOuCriarConversa(
    String outroUsuarioId, {
    String? eventoId,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'obter_ou_criar_conversa',
        params: {'p_outro_usuario': outroUsuarioId, 'p_evento_id': eventoId},
      ),
      nome: 'criar_conversa',
    );
    return data.toString();
  }

  Future<List<MensagemModel>> listarMensagens(
    String conversaId, {
    required String meuUsuarioId,
    String? outroUsuarioId,
    DateTime? antesDe,
    int limite = 50,
  }) async {
    var query = _supabase
        .table('mensagens')
        .select()
        .eq('conversa_id', conversaId);
    if (antesDe != null) {
      query = query.lt('criado_em', antesDe.toUtc().toIso8601String());
    }
    final data = await _supabase.consulta(
      () => query.order('criado_em', ascending: false).limit(limite),
      nome: 'mensagens',
    );
    final mensagens = data
        .map(
          (m) => MensagemModel.fromMap(
            m,
            meuUsuarioId: meuUsuarioId,
            outroUsuarioId: outroUsuarioId,
          ),
        )
        .toList();
    return mensagens.reversed.toList();
  }

  Future<String?> enviar({
    required String conversaId,
    required String conteudo,
    String tipo = 'texto',
    String? arquivoUrl,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'enviar_mensagem',
        params: {
          'p_conversa_id': conversaId,
          'p_conteudo': conteudo,
          'p_tipo': tipo,
          'p_arquivo_url': arquivoUrl,
        },
      ),
      nome: 'enviar_mensagem',
    );
    return data?.toString();
  }

  Future<int> marcarLidas(String conversaId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'marcar_mensagens_lidas',
        params: {'p_conversa_id': conversaId},
      ),
      nome: 'marcar_mensagens',
    );
    return (data as num?)?.toInt() ?? 0;
  }

  Future<void> ocultarConversa(String conversaId) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'ocultar_conversa',
        params: {'p_conversa_id': conversaId},
      ),
      nome: 'ocultar_conversa',
    );
  }

  SupabaseStreamBuilder streamMensagens(String conversaId) {
    return _supabase
        .table('mensagens')
        .stream(primaryKey: ['id'])
        .eq('conversa_id', conversaId)
        .order('criado_em');
  }

  Future<Map<String, dynamic>?> buscarPerfilPublico(String id) async {
    return _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'perfil_publico_chat',
    );
  }
}
