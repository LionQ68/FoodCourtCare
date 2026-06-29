import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/navigation_tab.dart';

class NavigationNotifier extends Notifier<NavigationTab> {
  @override
  NavigationTab build() {
    return NavigationTab.home;
  }

  void selectTab(NavigationTab tab) {
    state = tab;
  }
}

final navigationProvider = NotifierProvider<NavigationNotifier, NavigationTab>(() {
  return NavigationNotifier();
});
