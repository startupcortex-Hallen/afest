import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/repositorios/checkin_repositorio.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final CheckinRepositorio _repo = CheckinRepositorio();
  final TextEditingController _manual = TextEditingController();
  bool _processando = false;

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _validar(String codigo) async {
    final token = codigo.trim();
    if (token.isEmpty || _processando) return;
    setState(() => _processando = true);
    try {
      final resultado = await _repo.realizarCheckin(token);
      if (!mounted) return;
      await _mostrarResultado(resultado);
    } catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Falha na validação'),
          content: Text('$e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _mostrarResultado(Map<String, dynamic> resultado) async {
    final aprovado = resultado['resultado'] == 'aprovado';
    final cor = aprovado
        ? AfestCores.success
        : resultado['resultado'] == 'duplicado'
        ? AfestCores.amber
        : AfestCores.danger;
    final icone = aprovado
        ? Icons.check_circle_rounded
        : resultado['resultado'] == 'duplicado'
        ? Icons.warning_amber_rounded
        : Icons.cancel_rounded;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(icone, color: cor),
            const SizedBox(width: 8),
            const Text('Resultado'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (resultado['mensagem'] ?? 'Sem mensagem.').toString(),
              style: TextStyle(color: cor, fontWeight: FontWeight.w700),
            ),
            if (resultado['evento_nome'] != null) ...[
              const SizedBox(height: 8),
              Text('Evento: ${resultado['evento_nome']}'),
            ],
            if (resultado['portador_nome'] != null)
              Text('Portador: ${resultado['portador_nome']}'),
            if (resultado['tipo_nome'] != null)
              Text('Ingresso: ${resultado['tipo_nome']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Validar ingresso')),
      body: Container(
        decoration: const BoxDecoration(gradient: AfestGradientes.fundoEscuro),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          onDetect: (capture) {
                            final codigos = capture.barcodes;
                            if (codigos.isEmpty) return;
                            final valor = codigos.first.rawValue;
                            if (valor != null) _validar(valor);
                          },
                          errorBuilder: (_, _, _) => Container(
                            color: AfestCores.cardDark,
                            child: const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Câmera indisponível. Use o código manual abaixo.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 240,
                              height: 240,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_processando)
                          Container(
                            color: Colors.black45,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                decoration: const BoxDecoration(
                  color: AfestCores.cardDark,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aponte a câmera para o QR Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'A validação é feita no servidor; QR repetido é recusado.',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _manual,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Código manual (AFEST:...)',
                              fillColor: AfestCores.surfaceDark,
                              hintStyle: const TextStyle(
                                color: Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _processando
                              ? null
                              : () => _validar(_manual.text),
                          child: const Text('Validar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
