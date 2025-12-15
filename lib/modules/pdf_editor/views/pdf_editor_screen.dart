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
                ...vm.textItems
                    .map((t) => DraggableTextWidget(item: t))
                    .toList(),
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
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            color: t.color,
            fontSize: t.fontSize * t.scale,
            fontFamily: t.fontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, t.position);
    }

    // draw images
    for (var im in vm.imageItems) {
      final img = im.image;
      final src = Rect.fromLTWH(
        0,
        0,
        img.width.toDouble(),
        img.height.toDouble(),
      );
      final dest = Rect.fromLTWH(
        im.position.dx,
        im.position.dy,
        img.width.toDouble() * im.scale,
        img.height.toDouble() * im.scale,
      );
      paintImage(canvas: canvas, rect: dest, image: img, fit: BoxFit.fill);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
