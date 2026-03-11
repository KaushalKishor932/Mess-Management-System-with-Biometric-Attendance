import 'app_config.dart';
import 'main.dart' as app;

void main() {
  AppConfig.flavor = Flavor.admin;
  app.main();
}
