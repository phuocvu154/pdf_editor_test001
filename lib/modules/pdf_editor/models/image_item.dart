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
