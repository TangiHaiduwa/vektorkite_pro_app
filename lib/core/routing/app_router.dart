import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';
import 'package:vektorkit_pro/features/auth/application/auth_state.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/confirm_sign_up_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/splash_screen.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/welcome_screen.dart';
import 'package:vektorkit_pro/features/jobs/presentation/screens/booking_detail_screen.dart';
import 'package:vektorkit_pro/features/jobs/presentation/screens/earnings_screen.dart';
import 'package:vektorkit_pro/features/jobs/presentation/screens/jobs_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/onboarding_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/provider_home_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/provider_profile_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/provider_shell_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/provider_settings_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/provider_verification_pending_screen.dart';
import 'package:vektorkit_pro/features/provider/presentation/screens/sell_products_screen.dart';
import 'package:vektorkit_pro/features/support/presentation/screens/support_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final authRefreshNotifier = _AuthRefreshNotifier(ref);
  ref.onDispose(authRefreshNotifier.dispose);

  return GoRouter(
    initialLocation: RoutePaths.splash,
    refreshListenable: authRefreshNotifier,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: RoutePaths.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: RoutePaths.confirmSignUp,
        builder: (context, state) => const ConfirmSignUpScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => ProviderShellScreen(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.providerHome,
            builder: (context, state) => const ProviderHomeScreen(),
          ),
          GoRoute(
            path: RoutePaths.verificationPending,
            builder: (context, state) =>
                const ProviderVerificationPendingScreen(),
          ),
          GoRoute(
            path: RoutePaths.jobs,
            builder: (context, state) => const JobsScreen(),
          ),
          GoRoute(
            path: RoutePaths.earnings,
            builder: (context, state) => const EarningsScreen(),
          ),
          GoRoute(
            path: RoutePaths.providerProfile,
            builder: (context, state) => const ProviderProfileScreen(),
          ),
          GoRoute(
            path: RoutePaths.sellProducts,
            builder: (context, state) => const SellProductsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.providerSettings,
        builder: (context, state) => const ProviderSettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.support,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: RoutePaths.bookingDetail,
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId'];
          if (bookingId == null || bookingId.isEmpty) {
            return const JobsScreen();
          }
          return BookingDetailScreen(bookingId: bookingId);
        },
      ),
    ],
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.uri.path;
      final publicRoutes = <String>{
        RoutePaths.welcome,
        RoutePaths.signIn,
        RoutePaths.signUp,
        RoutePaths.confirmSignUp,
        RoutePaths.forgotPassword,
        RoutePaths.resetPassword,
      };

      if (authState.status == AuthStatus.unknown ||
          authState.status == AuthStatus.loading) {
        return location == RoutePaths.splash ? null : RoutePaths.splash;
      }

      if (authState.status == AuthStatus.needsConfirmation &&
          location != RoutePaths.confirmSignUp) {
        return RoutePaths.confirmSignUp;
      }

      if (authState.status == AuthStatus.unauthorized) {
        return RoutePaths.signIn;
      }

      if (authState.status == AuthStatus.authenticated) {
        if (location == RoutePaths.splash || publicRoutes.contains(location)) {
          return RoutePaths.providerHome;
        }
        return null;
      }

      if (location == RoutePaths.splash || !publicRoutes.contains(location)) {
        return RoutePaths.welcome;
      }

      return null;
    },
  );
});

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(this._ref) {
    _subscription = _ref.listen<AuthState>(authControllerProvider, (
      previous,
      next,
    ) {
      notifyListeners();
    });
  }

  final Ref _ref;
  late final ProviderSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}
