import 'package:flutter/material.dart';

import 'core/di/injection.dart';
import 'app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 配置依赖注入
  await configureDependencies();

  runApp(const LedgerlyApp());
}
