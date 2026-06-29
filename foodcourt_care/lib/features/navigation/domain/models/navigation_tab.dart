enum NavigationTab {
  home,
  dashboard,
  orders,
  profile;

  String get label {
    switch (this) {
      case NavigationTab.home:
        return 'หน้าแรก';
      case NavigationTab.dashboard:
        return 'แดชบอร์ด';
      case NavigationTab.orders:
        return 'ออเดอร์';
      case NavigationTab.profile:
        return 'โปรไฟล์';
    }
  }

  String get routePath {
    switch (this) {
      case NavigationTab.home:
        return '/home';
      case NavigationTab.dashboard:
        return '/dashboard';
      case NavigationTab.orders:
        return '/orders';
      case NavigationTab.profile:
        return '/profile';
    }
  }
}
