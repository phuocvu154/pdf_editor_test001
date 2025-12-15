import 'package:flutter/material.dart';
import 'modules/pdf_editor/views/pdf_editor_screen.dart';
import 'dart:io';
import 'package:flutter/services.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: const Launcher());
  }
}

class Launcher extends StatefulWidget {
  const Launcher({super.key});

  @override
  State<Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<Launcher> {
  Uint8List? pdfBytes;

  @override
  void initState() {
    super.initState();
    _loadAssetPdf();
  }

  Future<void> _loadAssetPdf() async {
    final bd = await rootBundle.load('assets/sample.pdf');
    setState(() => pdfBytes = bd.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    if (pdfBytes == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return PdfEditorScreen(pdfBytes: pdfBytes!);
  }
}
