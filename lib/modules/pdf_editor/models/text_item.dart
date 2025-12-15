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
