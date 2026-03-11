class RoutePaths {
  const RoutePaths._();

  static const splash = '/splash';
  static const welcome = '/welcome';
  static const signIn = '/auth/sign-in';
  static const signUp = '/auth/sign-up';
  static const confirmSignUp = '/auth/confirm';
  static const forgotPassword = '/auth/forgot-password';
  static const resetPassword = '/auth/reset-password';

  static const onboarding = '/onboarding';
  static const verificationPending = '/provider/verification';
  static const providerHome = '/provider/home';
  static const jobs = '/provider/jobs';
  static const earnings = '/provider/earnings';
  static const bookingDetail = '/provider/jobs/booking/:bookingId';
  static const providerProfile = '/provider/profile';
  static const sellProducts = '/provider/sell-products';
  static const providerSettings = '/provider/settings';
  static const support = '/support';

  static String bookingDetailPath(String bookingId) =>
      '/provider/jobs/booking/$bookingId';
}
