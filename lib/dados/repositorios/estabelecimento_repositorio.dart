import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/supabase_client.dart';

class EstabelecimentoRepositorio {
  final _supabase = SupabaseService();

  Future<List<CategoriaEstabelecimentoModel>> listarCategoriasAtivas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_categorias')
          .select()
          .eq('ativo', true)
          .order('ordem')
          .order('nome'),
      nome: 'estabelecimento_categorias_ativas',
    );
    return CategoriaEstabelecimentoModel.fromMapList(data);
  }

  Future<List<CategoriaEstabelecimentoModel>> listarCategoriasTodas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_categorias')
          .select()
          .order('ordem')
          .order('nome'),
      nome: 'estabelecimento_categorias_admin',
    );
    return CategoriaEstabelecimentoModel.fromMapList(data);
  }

  Future<List<EstabelecimentoModel>> listarPublicos({
    int limite = 60,
    int deslocamento = 0,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_estabelecimentos_publicos')
          .select()
          .order('destaque', ascending: false)
          .order('nome')
          .range(deslocamento, deslocamento + limite - 1),
      nome: 'estabelecimentos_publicos',
    );
    return EstabelecimentoModel.fromMapList(data);
  }

  Future<EstabelecimentoModel?> buscarPublicoPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_estabelecimentos_publicos')
          .select()
          .eq('id', id)
          .maybeSingle(),
      nome: 'estabelecimento_publico',
    );
    return data == null ? null : EstabelecimentoModel.fromMap(data);
  }

  Future<List<EstabelecimentoFotoModel>> listarFotosPublicas(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_estabelecimento_fotos_publicas')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('principal', ascending: false)
          .order('ordem'),
      nome: 'estabelecimento_fotos',
    );
    return EstabelecimentoFotoModel.fromMapList(data);
  }

  Future<List<EstabelecimentoHorarioModel>> listarHorariosPublicos({
    String? estabelecimentoId,
  }) async {
    final data = await _supabase.consulta(
      () {
        var query = _supabase
            .table('vw_estabelecimento_horarios_publicos')
            .select();
        if (estabelecimentoId != null) {
          query = query.eq('estabelecimento_id', estabelecimentoId);
        }
        return query.order('dia_semana');
      },
      nome: 'estabelecimento_horarios',
    );
    return EstabelecimentoHorarioModel.fromMapList(data);
  }

  Future<List<EstabelecimentoHorarioEspecialModel>>
  listarHorariosEspeciaisPublicos({String? estabelecimentoId}) async {
    final data = await _supabase.consulta(
      () {
        var query = _supabase
            .table('vw_estabelecimento_horarios_especiais_publicos')
            .select();
        if (estabelecimentoId != null) {
          query = query.eq('estabelecimento_id', estabelecimentoId);
        }
        return query.order('data');
      },
      nome: 'estabelecimento_horarios_especiais',
    );
    return EstabelecimentoHorarioEspecialModel.fromMapList(data);
  }

  Future<List<EstabelecimentoLinkModel>> listarLinksPublicos(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_estabelecimento_links_publicos')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('ordem'),
      nome: 'estabelecimento_links',
    );
    return EstabelecimentoLinkModel.fromMapList(data);
  }

  Future<List<EstabelecimentoFonteModel>> listarFontesPublicas(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_estabelecimento_fontes_publicas')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('verificado_em', ascending: false),
      nome: 'estabelecimento_fontes',
    );
    return EstabelecimentoFonteModel.fromMapList(data);
  }

  Future<Set<String>> listarFavoritosIds() async {
    final uid = _supabase.usuarioId;
    if (uid == null) return {};
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_favoritos')
          .select('estabelecimento_id')
          .eq('usuario_id', uid),
      nome: 'estabelecimento_favoritos',
    );
    return data
        .map((row) => row['estabelecimento_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<bool> alternarFavorito(String estabelecimentoId) async {
    final uid = _supabase.usuarioId;
    if (uid == null) throw StateError('Entre para salvar seus lugares.');
    final existente = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_favoritos')
          .select('id')
          .eq('estabelecimento_id', estabelecimentoId)
          .eq('usuario_id', uid)
          .maybeSingle(),
      nome: 'favorito_estabelecimento',
    );
    if (existente != null) {
      await _supabase.consulta(
        () => _supabase
            .table('estabelecimento_favoritos')
            .delete()
            .eq('id', existente['id']),
        nome: 'remover_favorito_estabelecimento',
      );
      return false;
    }
    await _supabase.consulta(
      () => _supabase.table('estabelecimento_favoritos').insert({
        'estabelecimento_id': estabelecimentoId,
        'usuario_id': uid,
      }),
      nome: 'adicionar_favorito_estabelecimento',
    );
    return true;
  }

  Future<EstabelecimentoModel?> buscarMeu(String profileId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimentos')
          .select()
          .eq('profile_id', profileId)
          .maybeSingle(),
      nome: 'meu_estabelecimento',
    );
    return data == null ? null : EstabelecimentoModel.fromMap(data);
  }

  Future<void> salvarMeu({
    required String profileId,
    required String categoriaId,
    required String nome,
    required String slug,
    String? descricao,
    String? endereco,
    String? bairro,
    double? latitude,
    double? longitude,
    String? telefone,
    String? whatsapp,
    int? faixaPreco,
    required bool existente,
  }) async {
    final dados = {
      'categoria_id': categoriaId,
      'nome': nome.trim(),
      'slug': slug.trim(),
      'descricao': _limpar(descricao),
      'endereco': _limpar(endereco),
      'bairro': _limpar(bairro),
      'cidade_nome': 'Barreiras',
      'estado': 'BA',
      'latitude': latitude,
      'longitude': longitude,
      'telefone': _limpar(telefone),
      'whatsapp': _limpar(whatsapp),
      'faixa_preco': faixaPreco,
    };
    if (existente) {
      await _supabase.consulta(
        () => _supabase
            .table('estabelecimentos')
            .update(dados)
            .eq('profile_id', profileId),
        nome: 'atualizar_meu_estabelecimento',
      );
    } else {
      await _supabase.consulta(
        () => _supabase.table('estabelecimentos').insert({
          'profile_id': profileId,
          ...dados,
        }),
        nome: 'criar_meu_estabelecimento',
      );
    }
  }

  Future<List<EstabelecimentoModel>> listarAdmin() async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc('admin_listar_estabelecimentos'),
      nome: 'estabelecimentos_admin',
    );
    final lista = (data as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    return EstabelecimentoModel.fromMapList(lista);
  }

  Future<Map<String, dynamic>> salvarAdmin({
    String? id,
    String? profileId,
    required String categoriaId,
    required String nome,
    String? slug,
    String? descricao,
    String? endereco,
    String? bairro,
    double? latitude,
    double? longitude,
    String? telefone,
    String? whatsapp,
    int? faixaPreco,
    String? fonteNome,
    String? fonteUrl,
    String? statusVerificacao,
    bool? verificado,
    bool? destaque,
    String? statusAprovacao,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_estabelecimento',
        params: {
          'p_id': id,
          'p_profile_id': profileId,
          'p_categoria_id': categoriaId,
          'p_nome': nome,
          'p_slug': slug,
          'p_descricao': descricao,
          'p_endereco': endereco,
          'p_bairro': bairro,
          'p_latitude': latitude,
          'p_longitude': longitude,
          'p_telefone': telefone,
          'p_whatsapp': whatsapp,
          'p_faixa_preco': faixaPreco,
          'p_fonte_nome': fonteNome,
          'p_fonte_url': fonteUrl,
          'p_status_verificacao': statusVerificacao,
          'p_verificado': verificado,
          'p_destaque': destaque,
          'p_status_aprovacao': statusAprovacao,
        },
      ),
      nome: 'salvar_estabelecimento_admin',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirAdmin(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_estabelecimento',
        params: {'p_id': id},
      ),
      nome: 'excluir_estabelecimento_admin',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> moderarAdmin(
    String id,
    String status, {
    String? motivo,
    bool? verificado,
    bool? destaque,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_moderar_estabelecimento',
        params: {
          'p_id': id,
          'p_status': status,
          'p_motivo': motivo,
          'p_verificado': verificado,
          'p_destaque': destaque,
        },
      ),
      nome: 'moderar_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> definirDestaqueAdmin(
    String id,
    bool destaque,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_definir_destaque_estabelecimento',
        params: {'p_id': id, 'p_destaque': destaque},
      ),
      nome: 'destaque_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<List<EstabelecimentoFotoModel>> listarFotosAdmin(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_fotos')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('principal', ascending: false)
          .order('ordem'),
      nome: 'fotos_estabelecimento_admin',
    );
    return EstabelecimentoFotoModel.fromMapList(data);
  }

  Future<List<EstabelecimentoHorarioModel>> listarHorariosAdmin(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_horarios')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('dia_semana'),
      nome: 'horarios_estabelecimento_admin',
    );
    return EstabelecimentoHorarioModel.fromMapList(data);
  }

  Future<List<EstabelecimentoLinkModel>> listarLinksAdmin(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_links')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('ordem'),
      nome: 'links_estabelecimento_admin',
    );
    return EstabelecimentoLinkModel.fromMapList(data);
  }

  Future<List<EstabelecimentoFonteModel>> listarFontesAdmin(
    String estabelecimentoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('estabelecimento_fontes')
          .select()
          .eq('estabelecimento_id', estabelecimentoId)
          .order('criado_em', ascending: false),
      nome: 'fontes_estabelecimento_admin',
    );
    return EstabelecimentoFonteModel.fromMapList(data);
  }

  Future<Map<String, dynamic>> salvarHorariosAdmin(
    String estabelecimentoId,
    List<Map<String, dynamic>> horarios,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_horarios_estabelecimento',
        params: {
          'p_estabelecimento_id': estabelecimentoId,
          'p_horarios': horarios,
        },
      ),
      nome: 'salvar_horarios_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> adicionarFotoAdmin({
    required String estabelecimentoId,
    required String url,
    String? legenda,
    bool principal = false,
    String? fonteUrl,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_adicionar_foto_estabelecimento',
        params: {
          'p_estabelecimento_id': estabelecimentoId,
          'p_url': url,
          'p_legenda': legenda,
          'p_principal': principal,
          'p_fonte_url': fonteUrl,
        },
      ),
      nome: 'adicionar_foto_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirFotoAdmin(String fotoId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_foto_estabelecimento',
        params: {'p_foto_id': fotoId},
      ),
      nome: 'excluir_foto_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> salvarLinkAdmin({
    required String estabelecimentoId,
    required String tipo,
    required String valor,
    String? url,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_link_estabelecimento',
        params: {
          'p_estabelecimento_id': estabelecimentoId,
          'p_tipo': tipo,
          'p_valor': valor,
          'p_url': url,
          'p_ordem': 0,
        },
      ),
      nome: 'salvar_link_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirLinkAdmin(String linkId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_link_estabelecimento',
        params: {'p_link_id': linkId},
      ),
      nome: 'excluir_link_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> adicionarFonteAdmin({
    required String estabelecimentoId,
    required String fonteNome,
    String? fonteUrl,
    String tipoFonte = 'pesquisa',
    String statusVerificacao = 'verificado',
    String? observacao,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_adicionar_fonte_estabelecimento',
        params: {
          'p_estabelecimento_id': estabelecimentoId,
          'p_fonte_nome': fonteNome,
          'p_fonte_url': fonteUrl,
          'p_tipo_fonte': tipoFonte,
          'p_status_verificacao': statusVerificacao,
          'p_observacao': observacao,
        },
      ),
      nome: 'adicionar_fonte_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> salvarCategoriaAdmin({
    String? id,
    required String nome,
    String? slug,
    String? icone,
    int ordem = 0,
    bool ativo = true,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_salvar_categoria_estabelecimento',
        params: {
          'p_id': id,
          'p_nome': nome,
          'p_slug': slug,
          'p_icone': icone,
          'p_ordem': ordem,
          'p_ativo': ativo,
        },
      ),
      nome: 'salvar_categoria_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> excluirCategoriaAdmin(String id) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_excluir_categoria_estabelecimento',
        params: {'p_id': id},
      ),
      nome: 'excluir_categoria_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, String>> listarVinculosAdmin() async {
    final data = await _supabase.consulta(
      () => _supabase.table('estabelecimento_eventos').select(),
      nome: 'vinculos_estabelecimento_evento',
    );
    return {
      for (final row in data)
        if ((row['evento_id'] ?? '').toString().isNotEmpty)
          row['evento_id'].toString():
              (row['estabelecimento_id'] ?? '').toString(),
    };
  }

  Future<Map<String, dynamic>> vincularEventoAdmin(
    String estabelecimentoId,
    String eventoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_vincular_evento_estabelecimento',
        params: {
          'p_estabelecimento_id': estabelecimentoId,
          'p_evento_id': eventoId,
        },
      ),
      nome: 'vincular_evento_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> desvincularEventoAdmin(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'admin_desvincular_evento_estabelecimento',
        params: {'p_evento_id': eventoId},
      ),
      nome: 'desvincular_evento_estabelecimento',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  String? _limpar(String? valor) {
    final texto = (valor ?? '').trim();
    return texto.isEmpty ? null : texto;
  }
}
