import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ConnectApp());
}

class ConnectApp extends StatelessWidget {
  const ConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Connect',
      home: Scaffold(
        body: Center(
          child: Text('Connect'),
        ),
      ),
    );
  }
}
