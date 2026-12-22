import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/categoria_model.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/repositorios/categoria_repositorio.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/servicos/storage_servico.dart';
import 'package:afest/widgets/botao_gradiente.dart';
import 'package:afest/widgets/imagem_evento.dart';
import 'package:afest/widgets/preview_imagem_arquivo.dart';

class EditarEventoScreen extends StatefulWidget {
  final String eventoId;

  const EditarEventoScreen({super.key, required this.eventoId});

  @override
  State<EditarEventoScreen> createState() => _EditarEventoScreenState();
}

class _EditarEventoScreenState extends State<EditarEventoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _endereco = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _capacidade = TextEditingController();
  final _regras = TextEditingController();
  final _cancelamento = TextEditingController();
  final _acessibilidade = TextEditingController();
  final _eventoRepo = EventoRepositorio();
  final _categoriaRepo = CategoriaRepositorio();
  final _cidadeRepo = CidadeRepositorio();
  final _storage = StorageService();
  EventoModel? _evento;
  List<CategoriaModel> _categorias = [];
  List<CidadeModel> _cidades = [];
  String? _categoriaId;
  String _cidade = '';
  String _estado = 'BA';
  String _classificacao = 'Livre';
  DateTime _inicio = DateTime.now().add(const Duration(days: 7));
  DateTime? _fim;
  String? _bannerUrl;
  XFile? _bannerArquivo;
  bool _carregando = true;
  bool _enviando = false;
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
    _latitude.dispose();
    _longitude.dispose();
    _capacidade.dispose();
    _regras.dispose();
    _cancelamento.dispose();
    _acessibilidade.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final evento = await _eventoRepo.buscarPorId(widget.eventoId);
      final categorias = await _categoriaRepo.listarAtivas();
      final cidades = await _cidadeRepo.listarAtivas();
      if (!mounted) return;
      if (evento == null) {
        setState(() {
          _carregando = false;
          _erro = 'Evento não encontrado.';
        });
        return;
      }
      _nome.text = evento.titulo;
      _descricao.text = evento.descricao ?? '';
      _endereco.text = evento.local ?? '';
      _latitude.text = evento.latitude?.toString() ?? '';
      _longitude.text = evento.longitude?.toString() ?? '';
      _capacidade.text = '${evento.capacidade ?? ''}';
      _regras.text = evento.regrasEvento ?? '';
      _cancelamento.text = evento.politicaCancelamento ?? '';
      _acessibilidade.text = evento.acessibilidade ?? '';
      _categoriaId = evento.categoriaId;
      _cidade = evento.cidade ?? (cidades.isNotEmpty ? cidades.first.nome : '');
      _estado = evento.estado ?? 'BA';
      _classificacao = evento.classificacaoEtaria;
      _inicio = evento.dataInicio ?? _inicio;
      _fim = evento.dataFim;
      _bannerUrl = evento.bannerUrl;
      setState(() {
        _evento = evento;
        _categorias = categorias;
        _cidades = cidades;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar o evento. $e';
      });
    }
  }

  Future<void> _escolherDataHora() async {
    final agora = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _inicio.isAfter(agora) ? _inicio : agora,
      firstDate: agora.subtract(const Duration(days: 1)),
      lastDate: agora.add(const Duration(days: 365 * 3)),
      locale: const Locale('pt', 'BR'),
    );
    if (data == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_inicio),
    );
    if (hora == null || !mounted) return;
    setState(() {
      _inicio = DateTime(
        data.year,
        data.month,
        data.day,
        hora.hour,
        hora.minute,
      );
    });
  }

  Future<void> _escolherBanner() async {
    final picker = ImagePicker();
    final arquivo = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (arquivo == null || !mounted) return;
    setState(() => _bannerArquivo = arquivo);
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final evento = _evento;
    if (evento == null) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      String? banner = _bannerUrl;
      if (_bannerArquivo != null) {
        banner = await _storage.enviarBanner(_bannerArquivo!);
      }
      final capacidade = int.tryParse(_capacidade.text.trim());
      final latitude = double.tryParse(
        _latitude.text.trim().replaceAll(',', '.'),
      );
      final longitude = double.tryParse(
        _longitude.text.trim().replaceAll(',', '.'),
      );
      final fim = _fim != null && _fim!.isAfter(_inicio)
          ? _fim!
          : _inicio.add(const Duration(hours: 4));
      final atualizado = EventoModel(
        id: evento.id,
        organizadorId: evento.organizadorId,
        titulo: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        categoriaId: _categoriaId,
        categoriaNome: evento.categoriaNome,
        data: DateFormat('yyyy-MM-dd').format(_inicio),
        horario: DateFormat('HH:mm').format(_inicio),
        local: _endereco.text.trim(),
        cidade: _cidade,
        estado: _estado,
        latitude: latitude,
        longitude: longitude,
        preco: evento.preco,
        bannerUrl: banner,
        status: evento.status,
        criadoEm: evento.criadoEm,
        dataInicioIso: _inicio.toUtc().toIso8601String(),
        dataFimIso: fim.toUtc().toIso8601String(),
        capacidade: capacidade,
        classificacaoEtaria: _classificacao,
        organizadorNome: evento.organizadorNome,
        ingressosDisponiveis: evento.ingressosDisponiveis,
        politicaCancelamento: _cancelamento.text.trim(),
        regrasEvento: _regras.text.trim(),
        acessibilidade: _acessibilidade.text.trim(),
      );
      await _eventoRepo.atualizar(atualizado);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Evento atualizado.')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível salvar o evento. $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final evento = _evento;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar evento')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : evento == null
            ? Center(child: Text(_erro ?? 'Evento não encontrado.'))
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    GestureDetector(
                      onTap: _escolherBanner,
                      child: Container(
                        height: 160,
                        decoration: BoxDecoration(
                          color: escuro ? AfestCores.cardDark : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _bannerArquivo != null
                            ? PreviewImagemArquivo(_bannerArquivo!)
                            : ImagemEvento(url: _bannerUrl, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Toque no banner para alterar a imagem',
                      style: TextStyle(
                        fontSize: 10,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nome,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Informe o nome do evento'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nome do evento',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descricao,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categoriaId,
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: _categorias
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.nome),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _categoriaId = v),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_month_rounded),
                      title: const Text('Data e hora'),
                      subtitle: Text(
                        DateFormat("dd/MM/yyyy 'às' HH:mm").format(_inicio),
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: _escolherDataHora,
                    ),
                    const Divider(),
                    DropdownButtonFormField<String>(
                      initialValue: _cidade,
                      decoration: const InputDecoration(
                        labelText: 'Cidade',
                        prefixIcon: Icon(Icons.location_city_rounded),
                      ),
                      items: [
                        ..._cidades.map(
                          (c) => DropdownMenuItem(
                            value: c.nome,
                            child: Text('${c.nome} (${c.uf})'),
                          ),
                        ),
                        if (_cidade.isNotEmpty &&
                            !_cidades.any((c) => c.nome == _cidade))
                          DropdownMenuItem(
                            value: _cidade,
                            child: Text(_cidade),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        CidadeModel? modelo;
                        for (final c in _cidades) {
                          if (c.nome == v) {
                            modelo = c;
                            break;
                          }
                        }
                        setState(() {
                          _cidade = v;
                          if (modelo != null) _estado = modelo.uf;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _endereco,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Informe o endereço'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Endereço completo',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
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
                              prefixIcon: Icon(Icons.my_location_rounded),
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
                              prefixIcon: Icon(Icons.pin_drop_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Use as coordenadas reais do local. Deixe vazio se o evento não tiver localização exata.',
                      style: TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _capacidade,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Capacidade',
                              prefixIcon: Icon(Icons.groups_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _classificacao,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Classificação',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Livre',
                                child: Text('Livre'),
                              ),
                              DropdownMenuItem(
                                value: '12 anos',
                                child: Text('12 anos'),
                              ),
                              DropdownMenuItem(
                                value: '14 anos',
                                child: Text('14 anos'),
                              ),
                              DropdownMenuItem(
                                value: '16 anos',
                                child: Text('16 anos'),
                              ),
                              DropdownMenuItem(
                                value: '18 anos',
                                child: Text('18 anos'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _classificacao = v ?? 'Livre'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Informações para o participante',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _regras,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Regras do evento (opcional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cancelamento,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Política de cancelamento (opcional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _acessibilidade,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Acessibilidade (opcional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erro!,
                        style: const TextStyle(
                          color: AfestCores.danger,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    BotaoGradiente(
                      texto: 'Salvar alterações',
                      icone: Icons.save_rounded,
                      carregando: _enviando,
                      onPressed: _salvar,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
