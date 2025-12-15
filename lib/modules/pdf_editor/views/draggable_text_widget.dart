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
        behavior: HitTestBehavior.translucent,
        onScaleStart: (details) {
          vm.selectItem(widget.item);
          vm.setInteracting(true); // khoá canvas cha
          vm.onObjectManipulationStart(details.focalPoint);
        },
        onScaleUpdate: (details) {
          // scale == 1 -> pan (drag)
          if (details.scale == 1.0) {
            vm.onObjectPan(details.focalPointDelta);
            // cập nhật vị trí hiển thị local để widget di chuyển mượt
            setState(() => offset += details.focalPointDelta);
          } else {
            // pinch -> scale
            vm.onObjectScale(details.scale);
            setState(() => scale = (scale * details.scale).clamp(0.5, 4.0));
          }
        },
        onScaleEnd: (details) {
          vm.onObjectManipulationEnd();
          vm.setInteracting(false); // mở lại canvas cha
        },
        child: Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.all(6),
            color: Colors.white70,
            child: Text(
              widget.item.text,
              style: TextStyle(
                fontSize: widget.item.fontSize,
                color: widget.item.color,
                fontFamily: widget.item.fontFamily,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
