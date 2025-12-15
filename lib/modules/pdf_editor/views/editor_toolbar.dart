import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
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
      height: 180,
      color: Colors.grey.shade900,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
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
                    content: SingleChildScrollView(
                      child: ColorPicker(
                        pickerColor: pick,
                        onColorChanged: (c) => pick = c,
                        enableAlpha: false,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Hủy'),
                      ),
                      TextButton(
                        onPressed: () {
                          vm.setStrokeColor(pick);
                          Navigator.pop(context);
                        },
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),
            SizedBox(
              width: 120,
              child: Row(
                children: [
                  const Text('Độ dày', style: TextStyle(color: Colors.white)),
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: 10,
                      value: vm.selectedStrokeWidth,
                      onChanged: (v) => vm.setStrokeWidth(v),
                    ),
                  ),
                ],
              ),
            ),

            IconButton(
              icon: const Icon(Icons.text_fields, color: Colors.white),
              onPressed: () async {
                final controller = TextEditingController();
                await showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Thêm text'),
                    content: TextField(controller: controller),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          if (controller.text.trim().isNotEmpty)
                            vm.addText(
                              controller.text.trim(),
                              const Offset(60, 60),
                            );
                          Navigator.pop(context);
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                );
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
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Lưu thất bại')));
                  return;
                }
                // share or save
                await Printing.sharePdf(bytes: out, filename: 'edited.pdf');
              },
            ),
          ],
        ),
      ),
    );
  }
}
