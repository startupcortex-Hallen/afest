import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/supabase_client.dart';

class PresencaRepositorio {
  final _supabase = SupabaseService();

  Future<Map<String, int>> contar(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_evento_presencas_contagem')
          .select()
          .eq('evento_id', eventoId)
          .maybeSingle(),
      nome: 'presencas_contagem',
    );
    return {
      'confirmados': (data?['confirmados'] as num?)?.toInt() ?? 0,
      'interessados': (data?['interessados'] as num?)?.toInt() ?? 0,
    };
  }

  Future<List<PresencaModel>> participantesPublicos(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_evento_participantes_publicos')
          .select()
          .eq('evento_id', eventoId)
          .order('criado_em'),
      nome: 'participantes_publicos',
    );
    return PresencaModel.fromMapList(data);
  }

  Future<PresencaModel?> minhaPresenca(
    String eventoId,
    String usuarioId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('evento_presencas')
          .select()
          .eq('evento_id', eventoId)
          .eq('usuario_id', usuarioId)
          .maybeSingle(),
      nome: 'minha_presenca',
    );
    return data == null ? null : PresencaModel.fromMap(data);
  }

  Future<void> definirPresenca(
    String eventoId,
    String usuarioId,
    String status,
  ) async {
    await _supabase.consulta(
      () => _supabase.table('evento_presencas').upsert({
        'evento_id': eventoId,
        'usuario_id': usuarioId,
        'status': status,
      }, onConflict: 'evento_id,usuario_id'),
      nome: 'definir_presenca',
    );
  }

  Future<void> cancelarPresenca(String eventoId, String usuarioId) async {
    await _supabase.consulta(
      () => _supabase
          .table('evento_presencas')
          .delete()
          .eq('evento_id', eventoId)
          .eq('usuario_id', usuarioId),
      nome: 'cancelar_presenca',
    );
  }

  Future<bool> temIngresso(String eventoId, String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('ingressos')
          .select('id')
          .eq('evento_id', eventoId)
          .eq('usuario_id', usuarioId)
          .limit(1),
      nome: 'ingresso_evento_usuario',
    );
    return data.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> listarAdminPresencas() async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('admin_listar_presencas_360'),
      nome: 'presencas_admin',
    );
    return (data as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }
}
