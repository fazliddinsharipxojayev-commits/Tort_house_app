import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/address/address_screen.dart';
import '../features/address/saved_addresses_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/category/category_screen.dart';
import '../features/checkout/checkout_screen.dart';
import '../features/custom_cake/custom_cake_screen.dart';
import '../features/favourites/favourites_screen.dart';
import '../features/home/home_screen.dart';
import '../features/menu/menu_screen.dart';
import '../features/order_done/order_done_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/product/product_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/promos/promos_screen.dart';
import '../widgets/app_shell.dart';
import 'route_observer.dart';
import 'theme/colors.dart';
import 'theme/motion.dart';

CustomTransitionPage<void> _animatedPage({
  required GoRouterState state,
  required Widget child,
}) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.routeDuration,
  reverseTransitionDuration: Motion.routeDuration,
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    final curved = CurvedAnimation(parent: animation, curve: Motion.routeCurve);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(
            0,
            Motion.routeOffset / MediaQuery.sizeOf(context).height,
          ),
          end: Offset.zero,
        ).animate(curved),
        child: ColoredBox(color: AppColors.cream, child: child),
      ),
    );
  },
);

CustomTransitionPage<void> _productPage({
  required GoRouterState state,
  required Widget child,
}) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.photoFlightDuration,
  reverseTransitionDuration: Motion.photoReturnDuration,
  // Kartadagi rasm sahifadagi joyiga uchayotganda matn pastdan ko‘tariladi.
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.65, curve: Curves.easeOut),
          reverseCurve: const Interval(0.25, 1, curve: Curves.easeIn),
        ),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Motion.sheet)),
          child: ColoredBox(color: AppColors.cream, child: child),
        ),
      ),
);

GoRoute _page(
  String path,
  Widget Function(GoRouterState state) builder, {
  CustomTransitionPage<void> Function({
        required GoRouterState state,
        required Widget child,
      })
      page =
      _animatedPage,
}) => GoRoute(
  path: path,
  pageBuilder: (context, state) => page(state: state, child: builder(state)),
);

final appRouter = createRouter();

GoRouter createRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  // Noto‘g‘ri havola bilan ochilsa, xato sahifasi emas, bosh sahifa chiqadi.
  onException: (_, _, router) => router.go('/'),
  routes: [
    ShellRoute(
      observers: [appRouteObserver],
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        _page('/', (_) => const HomeScreen()),
        _page('/menu', (_) => const MenuScreen()),
        _page(
          '/categories/:id',
          (state) => CategoryScreen(categoryId: state.pathParameters['id']!),
        ),
        _page(
          '/products/:id',
          (state) => ProductScreen(productId: state.pathParameters['id']!),
          page: _productPage,
        ),
        _page('/cart', (_) => const CartScreen()),
        _page('/checkout', (_) => const CheckoutScreen()),
        _page(
          '/address',
          (state) =>
              AddressScreen(addNew: state.uri.queryParameters['new'] == '1'),
        ),
        _page('/addresses', (_) => const SavedAddressesScreen()),
        _page(
          '/custom-cake',
          (state) =>
              CustomCakeScreen(initialCake: state.uri.queryParameters['cake']),
        ),
        _page('/orders', (_) => const OrdersScreen()),
        _page(
          '/orders/:token',
          (state) => OrderScreen(
            token: state.pathParameters['token']!,
            justPlaced: state.uri.queryParameters['new'] == '1',
          ),
        ),
        _page('/favourites', (_) => const FavouritesScreen()),
        _page('/promos', (_) => const PromosScreen()),
        _page('/profile', (_) => const ProfileScreen()),
      ],
    ),
  ],
);
