import 'package:flutter/foundation.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/dados/repositorios/ingresso_repositorio.dart';
import 'package:afest/dados/supabase_client.dart';

class IngressosProvedor extends ChangeNotifier {
  final IngressoRepositorio _repo = IngressoRepositorio();

  List<IngressoModel> _ingressos = [];
  bool _carregando = false;
  bool _carregado = false;
  String? _erro;
  String? _usuarioId;

  List<IngressoModel> get ingressos => _ingressos;
  bool get carregando => _carregando;
  String? get erro => _erro;

  List<IngressoModel> get ativos => _ingressos.where((i) => i.ativo).toList();
  List<IngressoModel> get usados => _ingressos.where((i) => i.usado).toList();
  List<IngressoModel> get cancelados =>
      _ingressos.where((i) => i.cancelado).toList();

  Future<void> carregar({bool forcar = false}) async {
    final uid = SupabaseService().usuarioId;
    if (uid == null) {
      _ingressos = [];
      _usuarioId = null;
      _carregado = false;
      notifyListeners();
      return;
    }
    if (_carregando && !forcar) return;
    if (_carregado && !forcar && _usuarioId == uid) return;
    if (_usuarioId != null && _usuarioId != uid) {
      _ingressos = [];
    }
    _usuarioId = uid;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _ingressos = await _repo.listarPorUsuario(uid);
      _erro = null;
    } catch (e) {
      _erro = Erros.mensagem(
        e,
        fallback: 'Não foi possível carregar seus ingressos.',
      );
      AppLog.erro('carregar_ingressos', e);
    } finally {
      _carregando = false;
      _carregado = true;
      notifyListeners();
    }
  }

  Future<IngressoModel?> buscar(String id) async {
    try {
      return await _repo.buscarPorId(id);
    } catch (e) {
      AppLog.erro('buscar_ingresso', e);
      return null;
    }
  }

  void limpar() {
    _ingressos = [];
    _erro = null;
    _carregado = false;
    _usuarioId = null;
    notifyListeners();
  }
}
