import 'package:flutter/widgets.dart';

import 'app/bootstrap.dart';

export 'app/connect_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await bootstrap());
}
