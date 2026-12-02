import 'package:flutter/widgets.dart';

import '../data/api_client.dart';
import '../data/local_store.dart';
import '../state/browse_controller.dart';

/// App-wide dependencies, created once and disposed with the app.
class Deps {
  factory Deps.create(LocalStore store) {
    final api = ApiClient();
    return Deps._(store, api, BrowseController(api));
  }

  Deps._(this.store, this.api, this.browse) {
    browse.start();
  }

  final ApiClient api;
  final LocalStore store;
  final BrowseController browse;

  void dispose() {
    browse.dispose();
    store.dispose();
    api.close();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});
  final Deps deps;

  static Deps of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.deps;

  @override
  bool updateShouldNotify(AppScope old) => deps != old.deps;
}
