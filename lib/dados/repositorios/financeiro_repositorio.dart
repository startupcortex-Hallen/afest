import 'package:afest/dados/modelos/financeiro_model.dart';
import 'package:afest/dados/supabase_client.dart';

class FinanceiroRepositorio {
  final _supabase = SupabaseService();

  Future<List<FinanceiroModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_financeiro_mensal')
          .select()
          .eq('evento_id', eventoId)
          .order('mes', ascending: true),
      nome: 'financeiro_evento',
    );
    return data.map((row) {
      final mes = (row['mes'] ?? '') as String;
      return FinanceiroModel(
        eventoId: eventoId,
        totalVendas: (row['total_vendas'] as num?)?.toDouble() ?? 0,
        totalGastos: (row['total_gastos'] as num?)?.toDouble() ?? 0,
        lucro: (row['lucro'] as num?)?.toDouble() ?? 0,
        mesAno: mes,
      );
    }).toList();
  }

  Future<Map<String, double>> obterTotais(String organizadorId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_organizador_totais')
          .select()
          .eq('organizador_id', organizadorId)
          .maybeSingle(),
      nome: 'totais_financeiro',
    );
    return {
      'total_receita': (data?['total_receita'] as num?)?.toDouble() ?? 0,
      'total_gastos': (data?['total_gastos'] as num?)?.toDouble() ?? 0,
      'total_lucro': (data?['total_lucro'] as num?)?.toDouble() ?? 0,
    };
  }

  Future<List<FinanceiroModel>> listarTodosPorOrganizador(
    String organizadorId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_financeiro_mensal')
          .select()
          .eq('organizador_id', organizadorId)
          .order('mes', ascending: true),
      nome: 'financeiro_organizador',
    );
    return data.map((row) {
      final mes = (row['mes'] ?? '') as String;
      return FinanceiroModel(
        eventoId: (row['evento_id'] ?? '') as String,
        totalVendas: (row['total_vendas'] as num?)?.toDouble() ?? 0,
        totalGastos: (row['total_gastos'] as num?)?.toDouble() ?? 0,
        lucro: (row['lucro'] as num?)?.toDouble() ?? 0,
        mesAno: mes,
      );
    }).toList();
  }

  Future<List<FinanceiroModel>> listarTodos() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_financeiro_mensal')
          .select()
          .order('mes', ascending: true),
      nome: 'financeiro_admin',
    );
    return data.map((row) {
      final mes = (row['mes'] ?? '') as String;
      return FinanceiroModel(
        eventoId: (row['evento_id'] ?? '') as String,
        totalVendas: (row['total_vendas'] as num?)?.toDouble() ?? 0,
        totalGastos: (row['total_gastos'] as num?)?.toDouble() ?? 0,
        lucro: (row['lucro'] as num?)?.toDouble() ?? 0,
        mesAno: mes,
      );
    }).toList();
  }

  Future<double> calcularTotalVendas(String eventoId) async {
    final registros = await listarPorEvento(eventoId);
    return registros.fold<double>(0, (soma, item) => soma + item.totalVendas);
  }
}
