import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pin_login_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/ordering/presentation/order_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const PinLoginScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => HomeScreen(child: child),
      routes: [
        GoRoute(
          path: '/tables',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/orders',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/menu',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/inventory',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/kds',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/staff',
          builder: (context, state) => const SizedBox.shrink(),
        ),
      ],
    ),
    GoRoute(
      path: '/order/delivery',
      builder: (context, state) => const OrderScreen(
        tableId: null,
        tableNumber: null,
        initialChannel: 'car_delivery',
      ),
    ),
    GoRoute(
      path: '/order/:tableId',
      builder: (context, state) {
        final tableId = int.parse(state.pathParameters['tableId']!);
        final tableNumber = int.tryParse(state.uri.queryParameters['num'] ?? '') ?? tableId;
        return OrderScreen(tableId: tableId, tableNumber: tableNumber);
      },
    ),
  ],
);
