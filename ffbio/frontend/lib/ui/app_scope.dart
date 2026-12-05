import 'package:flutter/widgets.dart';

import '../data/local_store.dart';

/// App-wide dependencies, created once and disposed with the app.
class Deps {
  Deps.create(this.store);

  final LocalStore store;

  void dispose() {
    store.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});
  final Deps deps;

  static Deps of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.deps;

  @override
  bool updateShouldNotify(AppScope old) => deps != old.deps;
}
