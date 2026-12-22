import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/categoria_model.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/categoria_repositorio.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';
import 'package:afest/dados/servicos/storage_servico.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';
import 'package:afest/widgets/preview_imagem_arquivo.dart';

class CriarEventoScreen extends StatefulWidget {
  const CriarEventoScreen({super.key});

  @override
  State<CriarEventoScreen> createState() => _CriarEventoScreenState();
}

class _CriarEventoScreenState extends State<CriarEventoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _endereco = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _capacidade = TextEditingController(text: '200');
  final _preco = TextEditingController(text: '50,00');
  final _quantidade = TextEditingController(text: '200');
  String? _cidadeSelecionada;
  String _estadoSelecionado = 'BA';

  final EventoRepositorio _eventoRepo = EventoRepositorio();
  final TipoIngressoRepositorio _tipoRepo = TipoIngressoRepositorio();
  final CategoriaRepositorio _categoriaRepo = CategoriaRepositorio();
  final CidadeRepositorio _cidadeRepo = CidadeRepositorio();
  final StorageService _storage = StorageService();

  List<CategoriaModel> _categorias = [];
  List<CidadeModel> _cidades = [];
  String? _categoriaId;
  String _classificacao = 'Livre';
  DateTime _inicio = DateTime.now().add(const Duration(days: 7, hours: 2));
  XFile? _banner;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final data = _inicio;
    _inicio = DateTime(data.year, data.month, data.day, 20, 0);
    _carregarCategorias();
    _carregarCidades();
  }

  Future<void> _carregarCidades() async {
    try {
      final cidades = await _cidadeRepo.listarAtivas();
      if (!mounted) return;
      final idSalvo = AppPreferencias.cidadeId;
      final nomeSalvo = AppPreferencias.cidadeNome;
      CidadeModel? selecionada;
      for (final cidade in cidades) {
        if ((idSalvo != null && cidade.id == idSalvo) ||
            (nomeSalvo != null &&
                Constantes.normalizarCidade(cidade.nome) ==
                    Constantes.normalizarCidade(nomeSalvo))) {
          selecionada = cidade;
          break;
        }
      }
      selecionada ??= cidades.isNotEmpty ? cidades.first : null;
      setState(() {
        _cidades = cidades;
        _cidadeSelecionada = selecionada?.nome;
        _estadoSelecionado = selecionada?.uf ?? 'BA';
      });
    } catch (_) {}
  }

  Future<void> _carregarCategorias() async {
    try {
      final categorias = await _categoriaRepo.listarAtivas();
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        _categoriaId ??= categorias.isNotEmpty ? categorias.first.id : null;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _endereco.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _capacidade.dispose();
    _preco.dispose();
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _escolherDataHora() async {
    final agora = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _inicio,
      firstDate: agora,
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
    setState(() => _banner = arquivo);
  }

  double _parsePreco() {
    final texto = _preco.text.trim().replaceAll('R\$', '').replaceAll('.', '');
    return double.tryParse(texto.replaceAll(',', '.')) ?? 0;
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvedor>();
    final usuario = auth.usuarioAtual;
    if (usuario?.id == null) return;
    if (_inicio.isBefore(DateTime.now())) {
      setState(() => _erro = 'A data do evento precisa estar no futuro.');
      return;
    }
    if (_cidadeSelecionada == null || _cidadeSelecionada!.isEmpty) {
      setState(() => _erro = 'Selecione a cidade do evento.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      String? bannerUrl;
      if (_banner != null) {
        bannerUrl = await _storage.enviarBanner(_banner!);
      }
      final preco = _parsePreco();
      final quantidade = int.tryParse(_quantidade.text.trim()) ?? 0;
      final capacidade = int.tryParse(_capacidade.text.trim());
      final latitude = double.tryParse(
        _latitude.text.trim().replaceAll(',', '.'),
      );
      final longitude = double.tryParse(
        _longitude.text.trim().replaceAll(',', '.'),
      );
      final fim = _inicio.add(const Duration(hours: 4));

      final evento = EventoModel(
        organizadorId: usuario!.id!,
        titulo: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        categoriaId: _categoriaId,
        data: DateFormat('yyyy-MM-dd').format(_inicio),
        horario: DateFormat('HH:mm').format(_inicio),
        local: _endereco.text.trim(),
        cidade: _cidadeSelecionada,
        estado: _estadoSelecionado,
        latitude: latitude,
        longitude: longitude,
        preco: preco,
        bannerUrl: bannerUrl,
        status: 'rascunho',
        criadoEm: DateTime.now().toIso8601String(),
        dataInicioIso: _inicio.toUtc().toIso8601String(),
        dataFimIso: fim.toUtc().toIso8601String(),
        capacidade: capacidade,
        classificacaoEtaria: _classificacao,
      );
      final criado = await _eventoRepo.inserir(evento);
      if (criado.id == null) {
        throw StateError('Evento criado sem identificador.');
      }
      if (quantidade > 0) {
        await _tipoRepo.inserir(
          TipoIngressoModel(
            eventoId: criado.id!,
            nome: 'Lote 1',
            descricao: 'Ingresso geral',
            preco: preco,
            quantidadeDisponivel: quantidade,
            status: 'ativo',
            ordem: 1,
            vendasInicio: DateTime.now().toUtc().toIso8601String(),
            vendasFim: _inicio.toUtc().toIso8601String(),
          ),
        );
      }
      var status = 'rascunho';
      try {
        status = await _eventoRepo.publicar(criado.id!);
      } catch (_) {
        status = 'rascunho';
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            status == 'publicado' ? 'Evento publicado!' : 'Evento criado!',
          ),
          content: Text(
            status == 'publicado'
                ? 'O evento já está visível na vitrine do Afest.'
                : 'O evento foi salvo com status "$status" e passará pela moderação antes de aparecer na vitrine.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível criar o evento. $e';
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Criar evento')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
            children: [
              GestureDetector(
                onTap: _escolherBanner,
                child: Container(
                  height: 170,
                  decoration: BoxDecoration(
                    color: escuro ? AfestCores.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: escuro
                          ? AfestCores.borderDark
                          : AfestCores.borderLight,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _banner == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 44,
                              color: AfestCores.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Adicionar banner do evento',
                              style: TextStyle(
                                fontSize: 12,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            ),
                          ],
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            PreviewImagemArquivo(_banner!),
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),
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
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.nome)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _categoriaId = v),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_rounded),
                title: const Text('Data e hora de início'),
                subtitle: Text(
                  DateFormat("dd/MM/yyyy 'às' HH:mm").format(_inicio),
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _escolherDataHora,
              ),
              const Divider(),
              DropdownButtonFormField<String>(
                key: ValueKey('cidade-evento-${_cidadeSelecionada ?? ''}'),
                initialValue: _cidadeSelecionada,
                decoration: const InputDecoration(
                  labelText: 'Cidade do evento',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
                items: _cidades
                    .map(
                      (cidade) => DropdownMenuItem(
                        value: cidade.nome,
                        child: Text('${cidade.nome} (${cidade.uf})'),
                      ),
                    )
                    .toList(),
                onChanged: (cidade) {
                  if (cidade == null) return;
                  final modelo = _cidades.firstWhere(
                    (c) => c.nome == cidade,
                    orElse: () => _cidades.first,
                  );
                  setState(() {
                    _cidadeSelecionada = cidade;
                    _estadoSelecionado = modelo.uf;
                  });
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Cidades disponíveis conforme cadastro publicado pela administração.',
                style: TextStyle(
                  fontSize: 10,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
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
                'Use as coordenadas reais do local para exibir o evento no mapa. Não invente coordenadas.',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _classificacao,
                decoration: const InputDecoration(
                  labelText: 'Classificação etária',
                  prefixIcon: Icon(Icons.family_restroom_rounded),
                ),
                items: const [
                  DropdownMenuItem(value: 'Livre', child: Text('Livre')),
                  DropdownMenuItem(value: '12 anos', child: Text('12 anos')),
                  DropdownMenuItem(value: '14 anos', child: Text('14 anos')),
                  DropdownMenuItem(value: '16 anos', child: Text('16 anos')),
                  DropdownMenuItem(value: '18 anos', child: Text('18 anos')),
                ],
                onChanged: (v) => setState(() => _classificacao = v ?? 'Livre'),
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
                    child: TextFormField(
                      controller: _quantidade,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final q = int.tryParse(v ?? '');
                        return (q == null || q <= 0) ? 'Qtd. inválida' : null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Qtd. de ingressos',
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _preco,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) {
                  final p = double.tryParse((v ?? '').replaceAll(',', '.'));
                  return (p == null || p < 0) ? 'Preço inválido' : null;
                },
                decoration: const InputDecoration(
                  labelText: 'Preço do lote 1 (R\$)',
                  prefixIcon: Icon(Icons.attach_money_rounded),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'O valor cobrado é sempre o do lote cadastrado no servidor. '
                'Este primeiro lote será criado automaticamente.',
                style: TextStyle(
                  fontSize: 10,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
              ),
              if (_erro != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AfestCores.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _erro!,
                    style: const TextStyle(
                      color: AfestCores.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              BotaoGradiente(
                texto: 'Criar e publicar',
                icone: Icons.rocket_launch_rounded,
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
