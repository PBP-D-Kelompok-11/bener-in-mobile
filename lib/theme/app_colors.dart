import 'package:flutter/material.dart';

abstract final class AppColors {
  static const mossMist = Color(0xFFDFE3D3);
  static const softSage = Color(0xFFA6B79C);
  static const naturalMoss = Color(0xFF5D765D);
  static const deepForest = Color(0xFF223225);
  static const nearBlack = Color(0xFF090D0A);

  static const primary = deepForest;
  static const onPrimary = Colors.white;
  static const secondary = naturalMoss;
  static const onSecondary = Colors.white;
  static const background = Color(0xFFF5F6F0);
  static const surface = Colors.white;
  static const onSurface = nearBlack;
  static const divider = Color(0xFFD9DDD0);
  static const muted = Color(0xFF4E5E50);
  static const selected = softSage;
  static const onSelected = deepForest;
  static const unselected = muted;
  static const focus = deepForest;
  static const disabled = Color(0xFF546253);
  static const disabledSurface = mossMist;

  static const error = Color(0xFF8E352E);
  static const errorSurface = Color(0xFFF9E7E3);
  static const warning = Color(0xFF674907);
  static const warningSurface = Color(0xFFF6EDCE);
  static const success = Color(0xFF24533C);
  static const successSurface = Color(0xFFE1EEDC);
  static const info = Color(0xFF2F5365);
  static const infoSurface = Color(0xFFE5EEF2);
}
