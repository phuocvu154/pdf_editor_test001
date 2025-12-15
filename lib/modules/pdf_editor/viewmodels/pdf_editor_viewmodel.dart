import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdfx/pdfx.dart';
import 'package:uuid/uuid.dart';
import '../models/signature_path.dart';
import '../models/text_item.dart';
import '../models/image_item.dart';
import '../services/pdf_save_service.dart';

class PdfEditorViewModel extends ChangeNotifier {
  // PDF controller
  final Uint8List inputPdfBytes;
  late final PdfController pdfController;

  // canvas export key
  final GlobalKey canvasKey = GlobalKey();

  // signature
  bool signatureMode = false;
  final List<SignaturePath> signaturePaths = [];
  SignaturePath? _currentPath;
  Color selectedColor = Colors.black;
  double selectedStrokeWidth = 3.0;

  // texts & images
  final List<TextItem> textItems = [];
  final List<ImageItem> imageItems = [];

  // undo/redo stacks (simple action records)
  final List<dynamic> _undo = [];
  final List<dynamic> _redo = [];

  final _uuid = const Uuid();
  final PdfSaveService _saveService = PdfSaveService();

  PdfEditorViewModel(this.inputPdfBytes) {
    pdfController = PdfController(
      document: PdfDocument.openData(inputPdfBytes),
    );
  }

  // ---------------- Signature handlers ----------------
  void toggleSignatureMode() {
    signatureMode = !signatureMode;
    notifyListeners();
  }

  void startSignature(Offset p) {
    if (!signatureMode) return;
    _currentPath = SignaturePath()..points.add(p);
    _currentPath!.color = selectedColor;
    _currentPath!.strokeWidth = selectedStrokeWidth;
    signaturePaths.add(_currentPath!);
    _undo.add({'type': 'add_draw', 'index': signaturePaths.length - 1});
    _redo.clear();
    notifyListeners();
  }

  void updateSignature(Offset p) {
    if (_currentPath == null) return;
    _currentPath!.points.add(p);
    notifyListeners();
  }

  void endSignature() {
    _currentPath = null;
    notifyListeners();
  }

  void setStrokeColor(Color c) {
    selectedColor = c;
    notifyListeners();
  }

  void setStrokeWidth(double w) {
    selectedStrokeWidth = w;
    notifyListeners();
  }

  // ---------------- Text handlers ----------------
  void addText(String text, Offset pos) {
    final id = _uuid.v4();
    textItems.add(TextItem(id: id, text: text, position: pos));
    _undo.add({'type': 'add_text', 'id': id});
    _redo.clear();
    notifyListeners();
  }

  void updateTextPosition(String id, Offset pos) {
    final t = textItems.firstWhere((e) => e.id == id);
    t.position = pos;
    notifyListeners();
  }

  void scaleText(String id, double scale) {
    final t = textItems.firstWhere((e) => e.id == id);
    t.scale = scale;
    notifyListeners();
  }

  void changeTextColor(String id, Color color) {
    final t = textItems.firstWhere((e) => e.id == id);
    t.color = color;
    notifyListeners();
  }

  void changeTextFont(String id, String font) {
    final t = textItems.firstWhere((e) => e.id == id);
    t.fontFamily = font;
    notifyListeners();
  }

  void removeText(String id) {
    final idx = textItems.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final removed = textItems.removeAt(idx);
      _undo.add({'type': 'remove_text', 'item': removed});
      _redo.clear();
      notifyListeners();
    }
  }

  // ---------------- Image handlers ----------------
  void addImage(ui.Image img, Offset pos) {
    final id = _uuid.v4();
    imageItems.add(ImageItem(id: id, image: img, position: pos));
    _undo.add({'type': 'add_image', 'id': id});
    _redo.clear();
    notifyListeners();
  }

  void updateImagePosition(String id, Offset pos) {
    final it = imageItems.firstWhere((e) => e.id == id);
    it.position = pos;
    notifyListeners();
  }

  void scaleImage(String id, double scale) {
    final it = imageItems.firstWhere((e) => e.id == id);
    it.scale = scale;
    notifyListeners();
  }

  void removeImage(String id) {
    final idx = imageItems.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final removed = imageItems.removeAt(idx);
      _undo.add({'type': 'remove_image', 'item': removed});
      _redo.clear();
      notifyListeners();
    }
  }

  // ---------------- Undo / Redo ----------------
  void undo() {
    if (_undo.isEmpty) return;
    final op = _undo.removeLast();
    _redo.add(op);

    switch (op['type']) {
      case 'add_draw':
        final idx = op['index'] as int;
        if (idx >= 0 && idx < signaturePaths.length)
          signaturePaths.removeAt(idx);
        break;
      case 'add_text':
        textItems.removeWhere((t) => t.id == op['id']);
        break;
      case 'remove_text':
        textItems.add(op['item']);
        break;
      case 'add_image':
        imageItems.removeWhere((i) => i.id == op['id']);
        break;
      case 'remove_image':
        imageItems.add(op['item']);
        break;
    }

    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    final op = _redo.removeLast();
    _undo.add(op);

    switch (op['type']) {
      case 'add_draw':
        // cannot restore points easily here; skipping redo for draw if undone
        break;
      case 'add_text':
        // cannot restore text content without storing item; you can extend undo storage
        break;
      case 'remove_text':
        textItems.removeWhere((t) => t.id == (op['item'] as TextItem).id);
        break;
      case 'add_image':
        break;
      case 'remove_image':
        imageItems.removeWhere((i) => i.id == (op['item'] as ImageItem).id);
        break;
    }

    notifyListeners();
  }

  // ---------------- Export ----------------
  /// Render overlay (signature/text/image) to PNG using RepaintBoundary
  Future<Uint8List?> exportOverlayPng() async {
    try {
      final boundary =
          canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image img = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('exportOverlayPng error: $e');
      return null;
    }
  }

  Future<Uint8List?> saveEditedPdf() async {
    final overlay = await exportOverlayPng();
    if (overlay == null) return null;
    final out = await _saveService.overlayPngOnPdf(inputPdfBytes, overlay);
    return out;
  }

  Offset lastFocalPoint = Offset.zero;
  double currentScale = 1.0;

  /// Item hiện được chọn (text, image…)
  dynamic selectedItem;

  void selectItem(dynamic item) {
    selectedItem = item;
    notifyListeners();
  }

  void onObjectManipulationStart(Offset focalPoint) {
    lastFocalPoint = focalPoint;
  }

  void onObjectPan(Offset delta) {
    if (selectedItem == null) return;
    selectedItem.position += delta;
    notifyListeners();
  }

  void onObjectScale(double scale) {
    if (selectedItem == null) return;
    selectedItem.scale = scale;
    notifyListeners();
  }

  void onObjectManipulationEnd() {
    // nếu cần push vào undo stack, thì thêm ở đây
  }

  bool isInteracting = false;

  void setInteracting(bool v) {
    isInteracting = v;
    notifyListeners();
  }
}
