import 'package:afest/core/ajudantes.dart';
import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/servico_model.dart';

class ServicoRepositorio {
  final _supabase = SupabaseService();

  Future<void> inserir(ServicoModel servico) async {
    await _supabase.table('servicos').insert(servico.toMap());
  }

  Future<void> atualizar(ServicoModel servico) async {
    await _supabase
        .table('servicos')
        .update(servico.toMap())
        .eq('id', servico.id!);
  }

  Future<void> deletar(String id) async {
    await _supabase.table('servicos').delete().eq('id', id);
  }

  Future<ServicoModel?> buscarPorId(String id) async {
    final data = await _supabase
        .table('servicos')
        .select()
        .eq('id', id)
        .maybeSingle();
    return data != null ? ServicoModel.fromMap(data) : null;
  }

  Future<List<ServicoModel>> listarTodos() async {
    final data = await _supabase
        .table('servicos')
        .select()
        .order('avaliacao', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ServicoModel>> listarDisponiveis() async {
    final data = await _supabase
        .table('servicos')
        .select()
        .eq('disponivel', 1)
        .order('avaliacao', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ServicoModel>> listarPorCategoria(String categoria) async {
    final data = await _supabase
        .table('servicos')
        .select()
        .eq('categoria', categoria)
        .eq('disponivel', 1)
        .order('avaliacao', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ServicoModel>> listarPorSubcategoria(String subcategoria) async {
    final data = await _supabase
        .table('servicos')
        .select()
        .eq('subcategoria', subcategoria)
        .eq('disponivel', 1)
        .order('avaliacao', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ServicoModel>> listarPorPrestador(String prestadorId) async {
    final data = await _supabase
        .table('servicos')
        .select()
        .eq('prestador_id', prestadorId)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ServicoModel>> buscar(
    String termo, {
    String? categoria,
    String? subcategoria,
  }) async {
    var query = _supabase.table('servicos').select().eq('disponivel', 1);
    if (termo.isNotEmpty) {
      query = query.or(
        '${filtroIlikePostgrest('nome', termo)},'
        '${filtroIlikePostgrest('descricao', termo)}',
      );
    }
    if (categoria != null) {
      query = query.eq('categoria', categoria);
    }
    if (subcategoria != null) {
      query = query.eq('subcategoria', subcategoria);
    }
    final data = await query.order('avaliacao', ascending: false);
    return (data as List)
        .map((e) => ServicoModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
