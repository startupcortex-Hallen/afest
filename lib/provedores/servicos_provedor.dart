import 'package:flutter/foundation.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/modelos/categoria_profissional_model.dart';
import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/dados/repositorios/categoria_profissional_repositorio.dart';
import 'package:afest/dados/repositorios/profissional_repositorio.dart';

class ServicosProvedor extends ChangeNotifier {
  final CategoriaProfissionalRepositorio _categoriaRepo =
      CategoriaProfissionalRepositorio();
  final ProfissionalRepositorio _profissionalRepo = ProfissionalRepositorio();

  List<CategoriaProfissionalModel> _categorias = [];
  List<ProfissionalModel> _profissionais = [];
  bool _carregando = true;
  bool _carregado = false;
  String? _erro;

  List<CategoriaProfissionalModel> get categorias => _categorias;
  List<ProfissionalModel> get profissionais => _profissionais;
  bool get carregando => _carregando;
  String? get erro => _erro;

  Future<void> carregar({bool forcar = false}) async {
    if (_carregando && !forcar) return;
    if (_carregado && !forcar) return;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final resultados = await Future.wait([
        _categoriaRepo.listarAtivas(),
        _profissionalRepo.listarPublicos(),
      ]);
      _categorias = resultados[0] as List<CategoriaProfissionalModel>;
      _profissionais = resultados[1] as List<ProfissionalModel>;
      _erro = null;
    } catch (e) {
      _erro = Erros.mensagem(
        e,
        fallback: 'Não foi possível carregar os profissionais.',
      );
      AppLog.erro('servicos_carregar', e);
    } finally {
      _carregando = false;
      _carregado = true;
      notifyListeners();
    }
  }
}
