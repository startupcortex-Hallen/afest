import 'package:flutter/foundation.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/dados/modelos/categoria_model.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/repositorios/categoria_repositorio.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/favorito_repositorio.dart';
import 'package:afest/dados/supabase_client.dart';

class ConteudoProvedor extends ChangeNotifier {
  final EventoRepositorio _eventoRepo = EventoRepositorio();
  final CategoriaRepositorio _categoriaRepo = CategoriaRepositorio();
  final FavoritoRepositorio _favoritoRepo = FavoritoRepositorio();
  final CidadeRepositorio _cidadeRepo = CidadeRepositorio();

  List<EventoModel> _eventos = [];
  List<CategoriaModel> _categorias = [];
  List<CidadeModel> _cidades = [];
  CidadeModel? _cidadeAtual;
  Set<String> _favoritos = {};
  bool _carregando = true;
  bool _carregado = false;
  String? _erro;

  List<EventoModel> get eventos => _eventos;
  List<CategoriaModel> get categorias => _categorias;
  List<CidadeModel> get cidades => _cidades;
  CidadeModel? get cidadeAtual => _cidadeAtual;
  Set<String> get favoritos => _favoritos;
  bool get carregando => _carregando;
  String? get erro => _erro;
  String get cidade => _cidadeAtual?.nome ?? 'Sua cidade';

  Future<void> definirCidade(CidadeModel cidade) async {
    _cidadeAtual = cidade;
    if (cidade.id != null) {
      await AppPreferencias.salvarCidade(
        id: cidade.id!,
        nome: cidade.nome,
        uf: cidade.uf,
      );
    }
    notifyListeners();
  }

  Future<void> _ajustarCidadeSelecionada() async {
    if (_cidades.isEmpty) {
      _cidadeAtual = null;
      return;
    }
    CidadeModel? encontrada;
    final atual = _cidadeAtual;
    if (atual != null) {
      for (final cidade in _cidades) {
        if ((atual.id != null && cidade.id == atual.id) ||
            Constantes.normalizarCidade(cidade.nome) ==
                Constantes.normalizarCidade(atual.nome)) {
          encontrada = cidade;
          break;
        }
      }
    }
    final idSalvo = AppPreferencias.cidadeId;
    if (encontrada == null && idSalvo != null && idSalvo.isNotEmpty) {
      for (final cidade in _cidades) {
        if (cidade.id == idSalvo) {
          encontrada = cidade;
          break;
        }
      }
    }
    final nomeSalvo = AppPreferencias.cidadeNome;
    if (encontrada == null && nomeSalvo != null && nomeSalvo.isNotEmpty) {
      for (final cidade in _cidades) {
        if (Constantes.normalizarCidade(cidade.nome) ==
            Constantes.normalizarCidade(nomeSalvo)) {
          encontrada = cidade;
          break;
        }
      }
    }
    encontrada ??= _cidades.first;
    _cidadeAtual = encontrada;
    if (encontrada.id != null) {
      await AppPreferencias.salvarCidade(
        id: encontrada.id!,
        nome: encontrada.nome,
        uf: encontrada.uf,
      );
    }
  }

  List<EventoModel> get eventosCidade {
    final atual = _cidadeAtual;
    if (atual == null) return [];
    final cidadeNormalizada = Constantes.normalizarCidade(atual.nome);
    return _eventos.where((evento) {
      return Constantes.normalizarCidade(evento.cidade) == cidadeNormalizada;
    }).toList();
  }

  List<EventoModel> get eventosFuturos {
    final agora = agoraBrasilia();
    final futuros = eventosCidade.where((e) {
      final data = e.dataInicio;
      return data != null && data.isAfter(agora);
    }).toList();
    futuros.sort((a, b) {
      final dataA = a.dataInicio ?? DateTime(2100);
      final dataB = b.dataInicio ?? DateTime(2100);
      return dataA.compareTo(dataB);
    });
    return futuros;
  }

  List<EventoModel> get destaques {
    return eventosFuturos
        .where((e) => (e.bannerUrl ?? '').isNotEmpty)
        .take(6)
        .toList();
  }

  List<EventoModel> get eventosAcontecendo {
    final agora = agoraBrasilia();
    return eventosCidade.where((e) {
      final inicio = e.dataInicio;
      if (inicio == null || inicio.isAfter(agora)) return false;
      final fim = e.dataFim ?? inicio.add(const Duration(hours: 5));
      return !fim.isBefore(agora);
    }).toList();
  }

  List<EventoModel> get eventosFimDeSemana {
    final agora = agoraBrasilia();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final diaSemana = agora.weekday;
    final sexta = diaSemana >= DateTime.friday && diaSemana <= DateTime.sunday
        ? hoje.subtract(Duration(days: diaSemana - DateTime.friday))
        : hoje.add(Duration(days: DateTime.friday - diaSemana));
    final fimDomingo = sexta.add(
      const Duration(days: 2, hours: 23, minutes: 59),
    );
    return eventosCidade.where((e) {
      final inicio = e.dataInicio;
      return inicio != null &&
          !inicio.isBefore(sexta) &&
          !inicio.isAfter(fimDomingo);
    }).toList()..sort((a, b) {
      final dataA = a.dataInicio ?? DateTime(2100);
      final dataB = b.dataInicio ?? DateTime(2100);
      return dataA.compareTo(dataB);
    });
  }

  List<EventoModel> get eventosGratuitos {
    return eventosCidade.where((e) => e.preco <= 0).toList();
  }

  List<EventoModel> get eventosPopulares {
    return eventosCidade.where((e) {
      final categoria = (e.categoriaNome ?? '').toLowerCase();
      return categoria.contains('show') ||
          categoria.contains('festa') ||
          categoria.contains('balada');
    }).toList();
  }

  List<EventoModel> get ultimosIngressos {
    return eventosCidade.where((e) {
      return e.ingressosDisponiveis > 0 && e.ingressosDisponiveis <= 50;
    }).toList()..sort(
      (a, b) => a.ingressosDisponiveis.compareTo(b.ingressosDisponiveis),
    );
  }

  bool ehFavorito(String? eventoId) =>
      eventoId != null && _favoritos.contains(eventoId);

  Future<void> carregar({bool forcar = false}) async {
    if (_carregando && !forcar) return;
    if (_carregado && !forcar) return;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final resultados = await Future.wait([
        _eventoRepo.listarPublicos(limite: 100),
        _categoriaRepo.listarAtivas(),
        _cidadeRepo.listarAtivas(),
      ]);
      _eventos = resultados[0] as List<EventoModel>;
      _categorias = resultados[1] as List<CategoriaModel>;
      _cidades = resultados[2] as List<CidadeModel>;
      await _ajustarCidadeSelecionada();
      if (SupabaseService().temSessao) {
        final ids = await _favoritoRepo.listarEventosFavoritos();
        _favoritos = ids.toSet();
      } else {
        _favoritos = {};
      }
      _erro = null;
    } catch (e) {
      _erro = Erros.mensagem(
        e,
        fallback: 'Não foi possível carregar os eventos.',
      );
      AppLog.erro('conteudo_carregar', e);
    } finally {
      _carregando = false;
      _carregado = true;
      notifyListeners();
    }
  }

  Future<bool> alternarFavorito(String eventoId) async {
    try {
      final favorito = await _favoritoRepo.alternar(eventoId);
      if (favorito) {
        _favoritos = {..._favoritos, eventoId};
      } else {
        _favoritos = _favoritos.where((id) => id != eventoId).toSet();
      }
      notifyListeners();
      return favorito;
    } catch (e) {
      AppLog.erro('alternar_favorito', e);
      rethrow;
    }
  }

  List<EventoModel> filtrarPorCategoria(String? categoriaId) {
    if (categoriaId == null || categoriaId.isEmpty) return eventosFuturos;
    return eventosFuturos.where((e) => e.categoriaId == categoriaId).toList();
  }

  void limpar() {
    _eventos = [];
    _categorias = [];
    _cidades = [];
    _cidadeAtual = null;
    _favoritos = {};
    _carregado = false;
    _erro = null;
    _carregando = true;
    notifyListeners();
  }
}
