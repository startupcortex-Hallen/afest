import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/repositorios/estabelecimento_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class MeuEstabelecimentoScreen extends StatefulWidget {
  const MeuEstabelecimentoScreen({super.key});

  @override
  State<MeuEstabelecimentoScreen> createState() =>
      _MeuEstabelecimentoScreenState();
}

class _MeuEstabelecimentoScreenState extends State<MeuEstabelecimentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = EstabelecimentoRepositorio();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _endereco = TextEditingController();
  final _bairro = TextEditingController();
  final _telefone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();

  List<CategoriaEstabelecimentoModel> _categorias = [];
  EstabelecimentoModel? _meu;
  String? _categoriaId;
  int? _faixaPreco;
  bool _carregando = true;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _endereco.dispose();
    _bairro.dispose();
    _telefone.dispose();
    _whatsapp.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final auth = context.read<AuthProvedor>();
    final profileId = auth.usuarioAtual?.id;
    if (profileId == null) {
      setState(() {
        _carregando = false;
        _erro = 'Entre para cadastrar seu estabelecimento.';
      });
      return;
    }
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resultados = await Future.wait([
        _repo.listarCategoriasAtivas(),
        _repo.buscarMeu(profileId),
      ]);
      if (!mounted) return;
      final categorias = resultados[0] as List<CategoriaEstabelecimentoModel>;
      final meu = resultados[1] as EstabelecimentoModel?;
      _categorias = categorias;
      _meu = meu;
      if (meu != null) {
        _nome.text = meu.nome;
        _descricao.text = meu.descricao ?? '';
        _endereco.text = meu.endereco ?? '';
        _bairro.text = meu.bairro ?? '';
        _telefone.text = meu.telefone ?? '';
        _whatsapp.text = meu.whatsapp ?? '';
        _latitude.text = meu.latitude?.toString() ?? '';
        _longitude.text = meu.longitude?.toString() ?? '';
        _categoriaId = meu.categoriaId;
        _faixaPreco = meu.faixaPreco;
      } else {
        _categoriaId = categorias.isNotEmpty ? categorias.first.id : null;
      }
      setState(() => _carregando = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar seu estabelecimento. $e';
        _carregando = false;
      });
    }
  }

  String _slugificar(String texto) {
    final base = Constantes.normalizarCidade(texto)
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return base.isEmpty ? 'estabelecimento' : base;
  }

  double? _parseCoord(String texto) {
    final valor = texto.trim().replaceAll(',', '.');
    if (valor.isEmpty) return null;
    return double.tryParse(valor);
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvedor>();
    final profileId = auth.usuarioAtual?.id;
    if (profileId == null) return;
    if (_categoriaId == null) {
      setState(() => _erro = 'Selecione a categoria do estabelecimento.');
      return;
    }
    final lat = _parseCoord(_latitude.text);
    final lng = _parseCoord(_longitude.text);
    if (_latitude.text.trim().isNotEmpty &&
        (lat == null || lat < -90 || lat > 90)) {
      setState(() => _erro = 'Latitude inválida.');
      return;
    }
    if (_longitude.text.trim().isNotEmpty &&
        (lng == null || lng < -180 || lng > 180)) {
      setState(() => _erro = 'Longitude inválida.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final existente = _meu != null;
      final slug = existente
          ? (_meu!.slug.isNotEmpty
                ? _meu!.slug
                : '${_slugificar(_nome.text)}-${profileId.substring(0, 8)}')
          : '${_slugificar(_nome.text)}-${profileId.substring(0, 8)}';
      await _repo.salvarMeu(
        profileId: profileId,
        categoriaId: _categoriaId!,
        nome: _nome.text,
        slug: slug,
        descricao: _descricao.text,
        endereco: _endereco.text,
        bairro: _bairro.text,
        latitude: lat,
        longitude: lng,
        telefone: _telefone.text,
        whatsapp: _whatsapp.text,
        faixaPreco: _faixaPreco,
        existente: existente,
      );
      await _carregar();
      if (!mounted) return;
      final status = _meu?.statusAprovacao ?? 'pendente';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'aprovado'
                ? 'Estabelecimento salvo. Alterações relevantes passam por nova análise.'
                : 'Estabelecimento enviado! Aguarde a aprovação da administração.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = Erros.mensagem(
          e,
          fallback: 'Não foi possível salvar o estabelecimento.',
        );
      });
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'aprovado':
        return AfestCores.success;
      case 'rejeitado':
      case 'suspenso':
        return AfestCores.danger;
      default:
        return AfestCores.amber;
    }
  }

  String _rotuloStatus(String status) {
    switch (status) {
      case 'aprovado':
        return 'Aprovado e visível no Barreiras 360°';
      case 'rejeitado':
        return 'Cadastro rejeitado';
      case 'suspenso':
        return 'Estabelecimento suspenso';
      default:
        return 'Cadastro em análise pela administração';
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final meu = _meu;
    return Scaffold(
      appBar: AppBar(title: const Text('Meu estabelecimento')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                children: [
                  if (meu != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _corStatus(meu.statusAprovacao).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _corStatus(meu.statusAprovacao).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                meu.verificado
                                    ? Icons.verified_rounded
                                    : Icons.hourglass_top_rounded,
                                color: _corStatus(meu.statusAprovacao),
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _rotuloStatus(meu.statusAprovacao),
                                  style: TextStyle(
                                    color: _corStatus(meu.statusAprovacao),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if ((meu.motivoStatus ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              meu.motivoStatus!,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                          if (meu.verificado)
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Dados verificados pela administração.',
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AfestCores.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AfestCores.primary,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Cada estabelecimento fica vinculado à conta que o cadastrou e só aparece no Barreiras 360° depois da aprovação administrativa. Não publique dados inventados.',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          key: ValueKey('cat-${_categoriaId ?? ''}'),
                          initialValue: _categoriaId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Categoria',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: [
                            ..._categorias.map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.nome),
                              ),
                            ),
                            if (_categoriaId != null &&
                                !_categorias.any((c) => c.id == _categoriaId))
                              DropdownMenuItem(
                                value: _categoriaId,
                                child: Text(
                                  meu?.categoriaNome ?? 'Categoria atual',
                                ),
                              ),
                          ],
                          validator: (v) =>
                              v == null ? 'Selecione uma categoria' : null,
                          onChanged: (v) => setState(() => _categoriaId = v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nome,
                          validator: (v) =>
                              (v == null || v.trim().length < 2)
                              ? 'Informe o nome do estabelecimento'
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Nome do estabelecimento',
                            prefixIcon: Icon(Icons.storefront_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descricao,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Descrição (opcional)',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _endereco,
                          decoration: const InputDecoration(
                            labelText: 'Endereço (opcional)',
                            prefixIcon: Icon(Icons.place_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _bairro,
                          decoration: const InputDecoration(
                            labelText: 'Bairro (opcional)',
                            prefixIcon: Icon(Icons.map_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefone,
                          keyboardType: TextInputType.phone,
                          validator: validarTelefone,
                          decoration: const InputDecoration(
                            labelText: 'Telefone (opcional)',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _whatsapp,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'WhatsApp (opcional)',
                            prefixIcon: Icon(Icons.chat_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int?>(
                          initialValue: _faixaPreco,
                          decoration: const InputDecoration(
                            labelText: 'Faixa de preço (opcional)',
                            prefixIcon: Icon(Icons.payments_outlined),
                          ),
                          items: const [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Não informado'),
                            ),
                            DropdownMenuItem<int?>(
                              value: 1,
                              child: Text(r'R$ - Econômico'),
                            ),
                            DropdownMenuItem<int?>(
                              value: 2,
                              child: Text(r'R$$ - Moderado'),
                            ),
                            DropdownMenuItem<int?>(
                              value: 3,
                              child: Text(r'R$$$ - Caro'),
                            ),
                            DropdownMenuItem<int?>(
                              value: 4,
                              child: Text(r'R$$$$ - Premium'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _faixaPreco = v),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _latitude,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Latitude (opcional)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _longitude,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Longitude (opcional)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cidade: Barreiras - BA (lançamento atual do módulo). Use apenas coordenadas reais; deixe vazio se não souber.',
                          style: TextStyle(
                            fontSize: 10,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                        if (_erro != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AfestCores.danger.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _erro!,
                              style: const TextStyle(
                                color: AfestCores.danger,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        BotaoGradiente(
                          texto: meu == null
                              ? 'Enviar para aprovação'
                              : 'Salvar alterações',
                          icone: Icons.save_rounded,
                          carregando: _salvando,
                          onPressed: _salvar,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
