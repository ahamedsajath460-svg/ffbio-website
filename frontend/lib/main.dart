import 'package:flutter/material.dart';

import 'data/local_store.dart';
import 'ui/app_scope.dart';
import 'ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  runApp(App(store: store));
}

class App extends StatefulWidget {
  const App({super.key, required this.store});
  final LocalStore store;
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final Deps _deps = Deps.create(widget.store);

  @override
  void dispose() {
    _deps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: _deps,
      child: MaterialApp(
        title: 'FF Bio Studio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFFFF6A00),
          scaffoldBackgroundColor: const Color(0xFF0E0E14),
        ),
        // Respect the user's text size on phones, but cap it so the fixed-height
        // cards (BioCard.heightOf) never overflow. BioCard assumes this 1.5 cap.
        builder: (context, child) =>
            MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 1.5, child: child!),
        home: const HomePage(),
      ),
    );
  }
}
