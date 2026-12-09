/// Route paths and names. Navigate by name: `context.goNamed(AppRoutes.homeName)`.
abstract final class AppRoutes {
  static const home = '/';
  static const homeName = 'home';

  static const menu = '/menu';
  static const menuName = 'menu';

  static const cart = '/cart';
  static const cartName = 'cart';

  static const orders = '/orders';
  static const ordersName = 'orders';

  static const account = '/account';
  static const accountName = 'account';

  // Gates (04 — splash / welcome / force-update / maintenance).
  static const splash = '/splash';
  static const splashName = 'splash';

  static const welcome = '/welcome';
  static const welcomeName = 'welcome';

  static const forceUpdate = '/force-update';
  static const forceUpdateName = 'forceUpdate';

  static const maintenance = '/maintenance';
  static const maintenanceName = 'maintenance';

  /// Dev flavor only.
  static const devGallery = '/dev/gallery';
  static const devGalleryName = 'devGallery';
}
