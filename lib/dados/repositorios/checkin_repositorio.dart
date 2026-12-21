import 'package:afest/dados/modelos/checkin_model.dart';
import 'package:afest/dados/supabase_client.dart';

class CheckinRepositorio {
  final _supabase = SupabaseService();

  Future<List<CheckinModel>> listarTodos({int limite = 1000}) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('checkins')
          .select()
          .order('data_checkin', ascending: false)
          .limit(limite),
      nome: 'checkins_operacao',
    );
    return CheckinModel.fromMapList(data);
  }

  Future<List<CheckinModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('checkins')
          .select()
          .eq('evento_id', eventoId)
          .order('data_checkin', ascending: false),
      nome: 'checkins_evento',
    );
    return CheckinModel.fromMapList(data);
  }

  Future<bool> jaFezCheckin(String ingressoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('checkins')
          .select('id')
          .eq('ingresso_id', ingressoId)
          .eq('resultado', 'aprovado')
          .limit(1),
      nome: 'checkin_existente',
    );
    return data.isNotEmpty;
  }

  Future<Map<String, dynamic>> realizarCheckin(String token) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('realizar_checkin', params: {'p_qr': token}),
      nome: 'realizar_checkin',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
