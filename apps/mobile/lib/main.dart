import 'package:flutter/widgets.dart';
import 'package:gamiya/bootstrap.dart';
import 'package:gamiya/core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final app = await createGamiyaApp(config: config);
  await runGamiyaApp(app, config);
}
