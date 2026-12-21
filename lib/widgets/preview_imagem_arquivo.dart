import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PreviewImagemArquivo extends StatefulWidget {
  final XFile arquivo;
  final BoxFit fit;

  const PreviewImagemArquivo(
    this.arquivo, {
    super.key,
    this.fit = BoxFit.cover,
  });

  @override
  State<PreviewImagemArquivo> createState() => _PreviewImagemArquivoState();
}

class _PreviewImagemArquivoState extends State<PreviewImagemArquivo> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.arquivo.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant PreviewImagemArquivo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.arquivo.path != widget.arquivo.path) {
      _bytes = widget.arquivo.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: widget.fit,
            width: double.infinity,
            height: double.infinity,
          );
        }
        if (snapshot.hasError) {
          return const Center(child: Icon(Icons.broken_image_outlined));
        }
        return const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}
