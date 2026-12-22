import 'package:flutter/foundation.dart';
import 'package:afest/core/barreiras360_util.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/repositorios/estabelecimento_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/supabase_client.dart';

class Barreiras360Provedor extends ChangeNotifier {
  final EstabelecimentoRepositorio _estabRepo = EstabelecimentoRepositorio();
  final EventoRepositorio _eventoRepo = EventoRepositorio();

  static const int _tamanhoPagina = 60;

  List<CategoriaEstabelecimentoModel> _categorias = [];
  List<EstabelecimentoModel> _estabelecimentos = [];
  List<EventoModel> _eventos = [];
  Map<String, List<EstabelecimentoHorarioModel>> _horarios = {};
  Map<String, List<EstabelecimentoHorarioEspecialModel>> _especiais = {};
  Set<String> _favoritos = {};
  bool _carregando = true;
  bool _carregado = false;
  bool _carregandoMais = false;
  bool _temMaisEstabelecimentos = false;
  String? _erro;

  List<CategoriaEstabelecimentoModel> get categorias => _categorias;
  List<EstabelecimentoModel> get estabelecimentos => _estabelecimentos;
  List<EventoModel> get eventos => _eventos;
  Set<String> get favoritos => _favoritos;
  bool get carregando => _carregando;
  bool get carregandoMais => _carregandoMais;
  bool get temMaisEstabelecimentos => _temMaisEstabelecimentos;
  String? get erro => _erro;

  Future<void> carregar({bool forcar = false}) async {
    if (_carregando && !forcar) return;
    if (_carregado && !forcar) return;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final resultados = await Future.wait([
        _estabRepo.listarCategoriasAtivas(),
        _estabRepo.listarPublicos(limite: _tamanhoPagina),
        _estabRepo.listarHorariosPublicos(),
        _estabRepo.listarHorariosEspeciaisPublicos(),
        _eventoRepo.listar360Publicos(limite: _tamanhoPagina),
      ]);
      final categorias = resultados[0] as List<CategoriaEstabelecimentoModel>;
      final estabelecimentos =
          resultados[1] as List<EstabelecimentoModel>;
      final horarios = resultados[2] as List<EstabelecimentoHorarioModel>;
      final especiais =
          resultados[3] as List<EstabelecimentoHorarioEspecialModel>;
      final eventos = resultados[4] as List<EventoModel>;

      final mapaHorarios = <String, List<EstabelecimentoHorarioModel>>{};
      for (final h in horarios) {
        mapaHorarios.putIfAbsent(h.estabelecimentoId, () => []).add(h);
      }
      final mapaEspeciais =
          <String, List<EstabelecimentoHorarioEspecialModel>>{};
      for (final h in especiais) {
        mapaEspeciais.putIfAbsent(h.estabelecimentoId, () => []).add(h);
      }
      Set<String> favoritos = {};
      if (SupabaseService().temSessao) {
        try {
          favoritos = await _estabRepo.listarFavoritosIds();
        } catch (_) {
          favoritos = {};
        }
      }
      _categorias = categorias;
      _estabelecimentos = estabelecimentos;
      _horarios = mapaHorarios;
      _especiais = mapaEspeciais;
      _eventos = eventos;
      _favoritos = favoritos;
      _temMaisEstabelecimentos =
          estabelecimentos.length >= _tamanhoPagina;
      _erro = null;
    } catch (e) {
      _erro = Erros.mensagem(
        e,
        fallback: 'Não foi possível carregar o Barreiras 360°.',
      );
      AppLog.erro('barreiras360_carregar', e);
    } finally {
      _carregando = false;
      _carregado = true;
      notifyListeners();
    }
  }

  Future<void> carregarMaisEstabelecimentos() async {
    if (_carregandoMais || !_temMaisEstabelecimentos) return;
    _carregandoMais = true;
    notifyListeners();
    try {
      final novos = await _estabRepo.listarPublicos(
        limite: _tamanhoPagina,
        deslocamento: _estabelecimentos.length,
      );
      final existentes = _estabelecimentos.map((e) => e.id).toSet();
      final adicionais = novos.where((e) => !existentes.contains(e.id)).toList();
      _estabelecimentos = [..._estabelecimentos, ...adicionais];
      _temMaisEstabelecimentos = novos.length >= _tamanhoPagina;
    } catch (e) {
      AppLog.erro('barreiras360_carregar_mais', e);
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  bool ehFavoritoEstab(String id) => _favoritos.contains(id);

  Future<bool> alternarFavoritoEstab(String id) async {
    final favorito = await _estabRepo.alternarFavorito(id);
    if (favorito) {
      _favoritos = {..._favoritos, id};
    } else {
      _favoritos = _favoritos.where((f) => f != id).toSet();
    }
    notifyListeners();
    return favorito;
  }

  List<EstabelecimentoHorarioModel> horariosDoEstab(String id) =>
      _horarios[id] ?? const [];

  List<EstabelecimentoHorarioEspecialModel> especiaisDoEstab(String id) =>
      _especiais[id] ?? const [];

  ResultadoStatusEstabelecimento statusDoEstab(EstabelecimentoModel estab) {
    return calcularStatusEstabelecimento(
      semanais: horariosDoEstab(estab.id),
      especiais: especiaisDoEstab(estab.id),
    );
  }

  CategoriaEstabelecimentoModel? categoriaPorSlug(String? slug) {
    if (slug == null) return null;
    for (final c in _categorias) {
      if (c.slug == slug) return c;
    }
    return null;
  }

  List<EstabelecimentoModel> porCategoriaSlugs(Set<String> slugs) {
    return _estabelecimentos
        .where((e) => slugs.contains(e.categoriaSlug))
        .toList();
  }

  void limpar() {
    _categorias = [];
    _estabelecimentos = [];
    _eventos = [];
    _horarios = {};
    _especiais = {};
    _favoritos = {};
    _carregado = false;
    _erro = null;
    _carregando = true;
    notifyListeners();
  }
}
