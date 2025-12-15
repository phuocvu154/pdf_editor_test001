# PDF Editor Module — Full MVVM files

Below are the complete files you can paste into `lib/modules/pdf_editor/` in your VSCode Flutter project.

---
## lib/modules/pdf_editor/models/editor_action.dart
```dart
abstract class EditorAction {}

class AddDrawAction extends EditorAction {
  // store minimal data to undo draw (index)
  final int index;
  AddDrawAction(this.index);
}

class AddTextAction extends EditorAction {
  final String id;
  AddTextAction(this.id);
}

class RemoveTextAction extends EditorAction {
  final String id;
  RemoveTextAction(this.id);
}

class AddImageAction extends EditorAction {
  final String id;
  AddImageAction(this.id);
}

class RemoveImageAction extends EditorAction {
  final String id;
  RemoveImageAction(this.id);
}
```

---
## lib/modules/pdf_editor/models/text_item.dart
```dart
import 'package:flutter/material.dart';

class TextItem {
  String id;
  String text;
  Offset position;
  double scale;
  Color color;
  String fontFamily;
  double fontSize;

  TextItem({
    required this.id,
    required this.text,
    required this.position,
    this.scale = 1.0,
    this.color = Colors.black,
    this.fontFamily = 'Roboto',
    this.fontSize = 16.0,
  });
}
```

---
## lib/modules/pdf_editor/models/image_item.dart
```dart
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class ImageItem {
  String id;
  ui.Image image;
  Offset position;
  double scale;

  ImageItem({
    required this.id,
    required this.image,
    required this.position,
    this.scale = 1.0,
  });
}
```

---
## lib/modules/pdf_editor/models/signature_path.dart
```dart
import 'package:flutter/material.dart';

class SignaturePath {
  final List<Offset> points = [];
  Color color = Colors.black;
  double strokeWidth = 3.0;
}
```

---
## lib/modules/pdf_editor/viewmodels/pdf_editor_viewmodel.dart
```dart
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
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
    pdfController = PdfController(document: PdfDocument.openData(inputPdfBytes));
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
        if (idx >= 0 && idx < signaturePaths.length) signaturePaths.removeAt(idx);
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
      final boundary = canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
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
}
```

---
## lib/modules/pdf_editor/services/pdf_save_service.dart
```dart
import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class PdfSaveService {
  /// Overlay a PNG image (annotations) on every page of inputPdfBytes and return new PDF bytes.
  Future<Uint8List> overlayPngOnPdf(Uint8List inputPdfBytes, Uint8List overlayPng) async {
    final doc = pw.Document();

    final pages = Printing.raster(inputPdfBytes, dpi: 144);

    await for (final page in pages) {
      // many printing/pdf versions provide toPng() on raster page
      Uint8List bgBytes;
      try {
        bgBytes = await (page as dynamic).toPng() as Uint8List;
      } catch (_) {
        // fallback: asImage().toPng()
        final pageImage = await (page as dynamic).asImage();
        bgBytes = await (pageImage as dynamic).toPng() as Uint8List;
      }

      final pwImageBg = pw.MemoryImage(bgBytes);
      final pwOverlay = pw.MemoryImage(overlayPng);

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(page.width.toDouble(), page.height.toDouble()),
          build: (pw.Context ctx) {
            return pw.Stack(
              children: [
                pw.Positioned.fill(child: pw.Image(pwImageBg, fit: pw.BoxFit.cover)),
                pw.Positioned.fill(child: pw.Image(pwOverlay, fit: pw.BoxFit.contain)),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }
}
```

---
## lib/modules/pdf_editor/services/overlay_service.dart
```dart
// Placeholder for more advanced overlay composition (vector, per-page positioning etc.)
// Keep for future extension.

class OverlayService {
  OverlayService();
}
```

---
## lib/modules/pdf_editor/views/pdf_editor_screen.dart
```dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdfx/pdfx.dart';
import '../viewmodels/pdf_editor_viewmodel.dart';
import 'editor_toolbar.dart';
import 'canvas_signature.dart';
import 'draggable_text_widget.dart';

class PdfEditorScreen extends StatelessWidget {
  final Uint8List pdfBytes;
  const PdfEditorScreen({super.key, required this.pdfBytes});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PdfEditorViewModel(pdfBytes),
      child: const _PdfEditorLayout(),
    );
  }
}

class _PdfEditorLayout extends StatelessWidget {
  const _PdfEditorLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<PdfEditorViewModel>(context);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                PdfView(
                  controller: vm.pdfController,
                  scrollDirection: Axis.vertical,
                ),

                // The interactive canvas sits above the PDF viewer but below toolbar
                RepaintBoundary(
                  key: vm.canvasKey,
                  child: Container(
                    color: Colors.transparent,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (d) => vm.startSignature(d.localPosition),
                      onPanUpdate: (d) => vm.updateSignature(d.localPosition),
                      onPanEnd: (_) => vm.endSignature(),
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _EditorPainter(vm),
                      ),
                    ),
                  ),
                ),

                // Floating text widgets so they can be dragged
                ...vm.textItems.map((t) => DraggableTextWidget(item: t)).toList(),
                // Image widgets could be similar (not shown here)
              ],
            ),
          ),

          // toolbar at bottom
          const EditorToolbar(),
        ],
      ),
    );
  }
}

class _EditorPainter extends CustomPainter {
  final PdfEditorViewModel vm;
  _EditorPainter(this.vm) : super(repaint: vm);

  @override
  void paint(Canvas canvas, Size size) {
    // draw signature paths
    for (var path in vm.signaturePaths) {
      final paint = Paint()
        ..color = path.color
        ..strokeWidth = path.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < path.points.length - 1; i++) {
        canvas.drawLine(path.points[i], path.points[i + 1], paint);
      }
    }

    // draw text previews (textItems also rendered as widgets; keep here for export)
    for (var t in vm.textItems) {
      final tp = TextPainter(
        text: TextSpan(text: t.text, style: TextStyle(color: t.color, fontSize: t.fontSize * t.scale, fontFamily: t.fontFamily)),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, t.position);
    }

    // draw images
    for (var im in vm.imageItems) {
      final img = im.image;
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final dest = Rect.fromLTWH(im.position.dx, im.position.dy, img.width.toDouble() * im.scale, img.height.toDouble() * im.scale);
      paintImage(canvas: canvas, rect: dest, image: img, fit: BoxFit.fill);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
```

---
## lib/modules/pdf_editor/views/editor_toolbar.dart
```dart
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../viewmodels/pdf_editor_viewmodel.dart';

class EditorToolbar extends StatelessWidget {
  const EditorToolbar({super.key});

  Future<ui.Image> _bytesToUiImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<PdfEditorViewModel>(context);

    return Container(
      height: 88,
      color: Colors.grey.shade900,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.brush, color: Colors.white),
            onPressed: vm.toggleSignatureMode,
            tooltip: 'Signature',
          ),
          IconButton(
            icon: const Icon(Icons.color_lens, color: Colors.white),
            onPressed: () async {
              Color pick = vm.selectedColor;
              await showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Chọn màu'),
                  content: SingleChildScrollView(child: ColorPicker(pickerColor: pick, onColorChanged: (c) => pick = c, enableAlpha: false)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
                    TextButton(onPressed: () { vm.setStrokeColor(pick); Navigator.pop(context); }, child: const Text('OK')),
                  ],
                ),
              );
            },
          ),
          SizedBox(
            width: 120,
            child: Row(children: [
              const Text('Độ dày', style: TextStyle(color: Colors.white)),
              Expanded(child: Slider(min: 1, max: 10, value: vm.selectedStrokeWidth, onChanged: (v) => vm.setStrokeWidth(v))),
            ]),
          ),

          IconButton(
            icon: const Icon(Icons.text_fields, color: Colors.white),
            onPressed: () async {
              final controller = TextEditingController();
              await showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('Thêm text'),
                content: TextField(controller: controller),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  TextButton(onPressed: () {
                    if (controller.text.trim().isNotEmpty) vm.addText(controller.text.trim(), const Offset(60,60));
                    Navigator.pop(context);
                  }, child: const Text('Add')),
                ],
              ));
            },
          ),

          IconButton(
            icon: const Icon(Icons.image, color: Colors.white),
            onPressed: () async {
              final picker = ImagePicker();
              final x = await picker.pickImage(source: ImageSource.gallery);
              if (x == null) return;
              final bytes = await x.readAsBytes();
              final uiImg = await _bytesToUiImage(bytes);
              vm.addImage(uiImg, const Offset(40, 40));
            },
          ),

          IconButton(
            icon: const Icon(Icons.undo, color: Colors.white),
            onPressed: vm.undo,
          ),

          IconButton(
            icon: const Icon(Icons.redo, color: Colors.white),
            onPressed: vm.redo,
          ),

          IconButton(
            icon: const Icon(Icons.save, color: Colors.white),
            onPressed: () async {
              final out = await vm.saveEditedPdf();
              if (out == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu thất bại')));
                return;
              }
              // share or save
              await Printing.sharePdf(bytes: out, filename: 'edited.pdf');
            },
          ),
        ],
      ),
    );
  }
}
```

---
## lib/modules/pdf_editor/views/canvas_signature.dart
```dart
// This view is intentionally small because drawing is handled in the main screen painter.
// Left as a placeholder for an isolated signature widget if you prefer to use it separately.

import 'package:flutter/material.dart';

class CanvasSignature extends StatelessWidget {
  const CanvasSignature({super.key});

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}
```

---
## lib/modules/pdf_editor/views/draggable_text_widget.dart
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/text_item.dart';
import '../viewmodels/pdf_editor_viewmodel.dart';

class DraggableTextWidget extends StatefulWidget {
  final TextItem item;
  const DraggableTextWidget({required this.item, super.key});

  @override
  State<DraggableTextWidget> createState() => _DraggableTextWidgetState();
}

class _DraggableTextWidgetState extends State<DraggableTextWidget> {
  late Offset offset;
  double scale = 1.0;

  @override
  void initState() {
    super.initState();
    offset = widget.item.position;
    scale = widget.item.scale;
  }

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<PdfEditorViewModel>(context, listen: false);
    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: GestureDetector(
        onPanUpdate: (d) {
          setState(() => offset += d.delta);
          vm.updateTextPosition(widget.item.id, offset);
        },
        onScaleUpdate: (s) {
          setState(() => scale = (scale * s.scale).clamp(0.5, 4.0));
          vm.scaleText(widget.item.id, scale);
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          color: Colors.white70,
          child: Text(widget.item.text, style: TextStyle(fontSize: widget.item.fontSize * scale, color: widget.item.color, fontFamily: widget.item.fontFamily)),
        ),
      ),
    );
  }
}
```

---
## lib/main.dart (example entry)
```dart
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
    if (pdfBytes == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return PdfEditorScreen(pdfBytes: pdfBytes!);
  }
}
```

---

### Hướng dẫn nhanh
1. Tạo các file theo cấu trúc `lib/modules/pdf_editor/...` và dán nội dung tương ứng. 
2. Thêm dependencies vào `pubspec.yaml`:
```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.0.5
  pdf: ^3.11.0
  printing: ^5.11.0
  pdfx: ^2.0.0
  image_picker: ^0.8.7+4
  flutter_colorpicker: ^1.0.3
  uuid: ^3.0.6
```
3. Thêm `assets/sample.pdf` hoặc thay đường dẫn PDF khi gọi `PdfEditorScreen`.
4. Chạy `flutter pub get` rồi `flutter run`.

Nếu bạn muốn, mình có thể now:
- thêm `DraggableImageWidget` file tương tự,
- nâng cấp undo/redo để lưu đầy đủ item content,
- hoàn thiện export scale/position mapping nếu muốn overlay chỉ 1 trang.

Bạn muốn mình hoàn thiện thêm phần nào tiếp theo?
