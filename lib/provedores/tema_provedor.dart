import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TemaProvedor extends ChangeNotifier {
  bool _modoNoturno = true;
  bool get modoNoturno => _modoNoturno;

  TemaProvedor() {
    _carregarTema();
  }

  Future<void> _carregarTema() async {
    final prefs = await SharedPreferences.getInstance();
    _modoNoturno = prefs.getBool('modo_noturno') ?? true;
    notifyListeners();
  }

  Future<void> alternarTema() async {
    _modoNoturno = !_modoNoturno;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modo_noturno', _modoNoturno);
    notifyListeners();
  }
}
