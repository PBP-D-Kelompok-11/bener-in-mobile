import 'package:flutter/material.dart';

import 'data/benerin_api.dart';
import 'navigation/module_navigation.dart';
import 'theme/app_theme.dart';

class BenerinApp extends StatelessWidget {
  const BenerinApp({super.key, this.api});

  final BenerinApi? api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'bener.in',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: ModuleNavigation(api: api),
    );
  }
}
