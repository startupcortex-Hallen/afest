import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/supabase_client.dart';

class TipoIngressoRepositorio {
  final _supabase = SupabaseService();

  Future<List<TipoIngressoModel>> listarPorEvento(
    String eventoId, {
    bool somenteDisponiveis = false,
  }) async {
    var query = _supabase
        .table('ingressos_tipos')
        .select()
        .eq('evento_id', eventoId);
    if (somenteDisponiveis) {
      query = query.eq('status', 'ativo');
    }
    final data = await _supabase.consulta(
      () =>
          query.order('ordem', ascending: true).order('preco', ascending: true),
      nome: 'lotes_evento',
    );
    return TipoIngressoModel.fromMapList(data);
  }

  Future<TipoIngressoModel?> buscarPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('ingressos_tipos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'lote',
    );
    return data == null ? null : TipoIngressoModel.fromMap(data);
  }

  Future<TipoIngressoModel> inserir(TipoIngressoModel tipo) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('ingressos_tipos')
          .insert({
            'evento_id': tipo.eventoId,
            'nome': tipo.nome,
            'descricao': tipo.descricao,
            'preco': tipo.preco,
            'quantidade_disponivel': tipo.quantidadeDisponivel,
            'vendas_inicio': tipo.vendasInicio,
            'vendas_fim': tipo.vendasFim,
            'status': tipo.status,
            'ordem': tipo.ordem,
          })
          .select()
          .single(),
      nome: 'criar_lote',
    );
    return TipoIngressoModel.fromMap(data);
  }

  Future<TipoIngressoModel> atualizar(TipoIngressoModel tipo) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('ingressos_tipos')
          .update({
            'nome': tipo.nome,
            'descricao': tipo.descricao,
            'preco': tipo.preco,
            'quantidade_disponivel': tipo.quantidadeDisponivel,
            'vendas_inicio': tipo.vendasInicio,
            'vendas_fim': tipo.vendasFim,
            'status': tipo.status,
            'ordem': tipo.ordem,
          })
          .eq('id', tipo.id!)
          .select()
          .single(),
      nome: 'atualizar_lote',
    );
    return TipoIngressoModel.fromMap(data);
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('ingressos_tipos').delete().eq('id', id),
      nome: 'excluir_lote',
    );
  }
}
