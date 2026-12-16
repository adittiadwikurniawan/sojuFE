import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/themes/soju_colors.dart';
import '../../data/data_providers.dart';
import '../../domain/entities/auth_session_entity.dart';
import '../../domain/entities/customer_order_entity.dart';
import '../../domain/entities/profile_entity.dart';
import '../../presentation/providers/auth/auth_controller.dart';
import '../../presentation/providers/free_tables/free_table_category_controller.dart';
import '../../presentation/providers/profile/change_password_controller.dart';
import '../../presentation/providers/profile/help_detail_controller.dart';
import '../../presentation/providers/profile/help_topics_controller.dart';
import '../../presentation/providers/profile/notification_preferences_controller.dart';
import '../../presentation/providers/profile/profile_controller.dart';
import '../../presentation/providers/storefront/customer_cart_controller.dart';
import '../../presentation/providers/storefront/customer_catalog_controller.dart';
import '../../presentation/providers/customer/customer_checkout_controller.dart';
import '../../presentation/providers/customer/customer_orders_controller.dart';
import '../../presentation/providers/customer/customer_profile_controller.dart';
import '../../presentation/models/activity_view_data.dart';
import '../../presentation/screens/activities/activities_screen.dart';
import '../../presentation/widgets/activity_tile.dart';
import '../../presentation/screens/admin_cms/admin_cms_screen.dart';
import '../../presentation/screens/admin_crm/admin_crm_screen.dart';
import '../../presentation/screens/admin_orders/admin_orders_screen.dart';
import '../../presentation/screens/admin_pos/admin_pos_mdi_screen.dart';
import '../../presentation/screens/admin_promo/admin_promo_screen.dart';
import '../../presentation/screens/admin_users/admin_users_screen.dart';
import '../../presentation/screens/analytics/analytics_screen.dart';
import '../../presentation/screens/audit/audit_screen.dart';
import '../../presentation/screens/auth/auth_screen.dart';
import '../../presentation/screens/auth/email_verification_pending_screen.dart';
import '../../presentation/screens/auth/forgot_password_screen.dart';
import '../../presentation/screens/auth/models/login_form_data.dart';
import '../../presentation/screens/auth/models/register_form_data.dart';
import '../../presentation/screens/auth/models/reset_password_form_data.dart';
import '../../presentation/screens/auth/reset_password_screen.dart';
import '../../presentation/screens/auth/widgets/auth_header.dart';
import '../../presentation/screens/chatbot/chatbot_screen.dart';
import '../../presentation/screens/customer/customer_cart_screen.dart';
import '../../presentation/screens/customer/customer_catalog_screen.dart';
import '../../presentation/screens/customer/customer_checkout_screen.dart';
import '../../presentation/screens/customer/customer_orders_screen.dart';
import '../../presentation/screens/customer/customer_profile_screen.dart';
import '../../presentation/screens/dashboard/dashboard_screen.dart';
import '../../presentation/screens/free_tables/free_table_category_screen.dart';
import '../../presentation/screens/notifications/notifications_screen.dart';
import '../../presentation/screens/profile/change_password_screen.dart';
import '../../presentation/screens/profile/help_detail_screen.dart';
import '../../presentation/screens/profile/help_topics_screen.dart';
import '../../presentation/screens/profile/models/profile_view_data.dart';
import '../../presentation/screens/profile/notification_preferences_screen.dart';
import '../../presentation/screens/profile/profile_account_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/profile/profile_settings_screen.dart';
import '../../presentation/screens/profile/terms_screen.dart';
import '../../presentation/widgets/admin_drawer.dart';
import '../../presentation/widgets/bottom_nav_bar.dart';
import '../../presentation/widgets/customer_bottom_nav_bar.dart';
import '../../presentation/widgets/global_notification_watcher.dart';
import '../../presentation/widgets/quick_manual_entry_sheet.dart';
import '../config/app_features.dart';

/// Segment rute aplikasi SOJU lintas peran (`AD-08`, `AD-11`).
abstract final class AppRoutes {
  // --- Publik & Autentikasi ---

  /// Layar splash / sambutan.
  static const String splash = '/splash';

  /// Carousel onboarding.
  static const String onboarding = '/onboarding';

  /// Masuk ke akun Admin/Super Admin atau Pelanggan.
  static const String login = '/login';

  /// Pendaftaran akun Pelanggan baru.
  static const String register = '/register';

  /// Permintaan tautan reset password.
  static const String forgotPassword = '/forgot-password';

  /// Pengaturan ulang password menggunakan token satu kali pakai.
  static const String resetPassword = '/reset-password';

  // --- Shell Pelanggan (`UserRole.customer`, 5 Tab + Checkout) ---

  /// Tab 1 Pelanggan: Beranda.
  static const String customerHome = '/customer';

  /// Tab 2 Pelanggan: Menu katalog publik.
  static const String customerMenu = '/customer/menu';

  /// Tab 3 Pelanggan: Keranjang belanja.
  static const String customerCart = '/customer/keranjang';

  /// Tab 4 Pelanggan: Riwayat pesanan pelanggan.
  static const String customerOrders = '/customer/pesanan';

  /// Tab 5 Pelanggan: Akun & profil pelanggan.
  static const String customerAccount = '/customer/akun';

  /// Halaman Checkout pengiriman pelanggan (khusus `CUSTOMER`).
  static const String customerCheckout = '/customer/checkout';

  /// Layar sambutan & konfirmasi "Cek Email Kamu" pasca-daftar pelanggan.
  static const String customerVerifyEmailSent =
      '/customer/verifikasi-email-terkirim';

  // --- Shell Admin & Super Admin (`ADMIN` + `SUPER_ADMIN`, 5 Tab) ---

  /// Tab 1 Admin: Home / ringkasan dashboard.
  static const String dashboard = '/dashboard';

  /// Tab 2 Admin: Pengelola pesanan pelanggan.
  static const String adminOrders = '/orders';

  /// Kasir & Tahan Pesanan (Hold Bill MDI).
  static const String adminPos = '/pos';

  /// Tab 3 Admin: Data & transaksi operasional.
  static const String data = '/data';

  /// Alias rute analitik/transaksi lama di dalam Shell Admin.
  static const String analytics = '/analytics';

  /// Tab 4 Admin: Asisten AI Hybrid RAG.
  static const String chatbot = '/chatbot';

  /// Alias semantik tab AI Admin.
  static const String ai = chatbot;

  /// Tab 5 Admin: Akun pengelola di dalam Shell Admin.
  static const String adminAccount = '/account';

  // --- Admin Drawer (`Audit` untuk keduanya; `Users`, `CMS`, `CRM` khusus `SUPER_ADMIN`) ---

  /// Drawer Admin & Super Admin: Log Audit & Stok.
  static const String audit = '/audit';

  /// Drawer khusus `SUPER_ADMIN`: Manajemen multi-user Admin.
  static const String adminUsers = '/admin/users';

  /// Drawer khusus `SUPER_ADMIN`: Konten CMS publik.
  static const String adminCms = '/admin/cms';

  /// Drawer khusus `SUPER_ADMIN`: Ringkasan Pelanggan & CRM.
  static const String adminCrm = '/admin/crm';

  /// Drawer khusus `SUPER_ADMIN`: Pusat Promo & Voucher.
  static const String adminPromos = '/admin/promos';

  // --- Drill-down & Utilitas Admin (di luar navbar bawah) ---

  /// Menu Profil penuh tanpa navbar bawah (frame `546:5561`).
  static const String profile = '/profile';

  /// Edit data akun dan foto profil (frame `546:5592`).
  static const String profileAccount = '/profile/account';

  /// Pengaturan akun (frame `546:5611`).
  static const String profileSettings = '/profile/settings';

  /// Form ganti password.
  static const String profileChangePassword = '/profile/settings/password';

  /// Preferensi notifikasi (frame `546:5634`).
  static const String profileNotifications = '/profile/settings/notifications';

  /// Syarat & Ketentuan statis.
  static const String profileTerms = '/profile/settings/terms';

  /// Daftar topik Pusat Bantuan (frame `546:5647`).
  static const String profileHelp = '/profile/help';

  /// Detail artikel bantuan (frame `546:5686`).
  static const String profileHelpDetail = '/profile/help/:articleId';

  /// Rute detail artikel untuk [articleId].
  static String profileHelpArticle(String articleId) =>
      '$profileHelp/$articleId';

  /// Daftar notifikasi (frame `546:1841`), di luar shell tanpa navbar.
  static const String notifications = '/notifications';

  /// Daftar lengkap aktivitas dari tautan "Lihat Semua".
  static const String activities = '/activities';

  /// Modal form Buat Kategori Baru Tabel Bebas (frame `546:5163`).
  static const String freeTableCreate = '/free-tables/create';

  /// Deep link form Buat Kategori Baru (frame `546:5430`).
  static const String categoryCreate = '/categories/create';

  /// Prototype chat input penjualan harian/shift (di luar shell produksi).
  static const String salesChatPrototype = '/prototype/sales-chat';
}

/// Menampilkan sheet pencatatan data manual (Pemasukan, Pengeluaran, Pendataan)
/// dari tombol (+) navbar tengah.
Future<void> _showCategoryCreatePopup(BuildContext context) {
  return showQuickManualEntrySheet(context);
}

/// Konfigurasi GoRouter sadar-peran (`AD-08`, `AD-11`, `TASK-023`).
abstract final class AppRouter {
  /// Membuat instance [GoRouter] dengan pemisahan ketat dua ShellRoute
  /// (Pelanggan vs Admin/Super Admin) dan guard lintas peran.
  ///
  /// Bila [authController] bernilai `null` (khusus widget test terisolasi),
  /// rute dapat dirender langsung tanpa redirect sesi agar test komponen lama
  /// tetap terfokus pada layar masing-masing.
  static GoRouter create({
    String initialLocation = AppRoutes.customerHome,
    AppFeatures features = const AppFeatures(),
    AuthController? authController,
    CustomerCartController? cartController,
  }) {
    final CustomerCartController effectiveCartController =
        cartController ?? DataProviders.customerCartController();

    int? lastLoadedCustomerId;
    bool wasCustomer = false;

    void syncCartWithAuth() {
      if (authController == null) return;
      final AuthState state = authController.state;
      final bool isCustomer =
          state.isAuthenticated && state.role == UserRole.customer;
      final int? customerId = state.user?.id;

      if (isCustomer) {
        if (!wasCustomer || lastLoadedCustomerId != customerId) {
          wasCustomer = true;
          lastLoadedCustomerId = customerId;
          effectiveCartController.load();
        }
      } else {
        if (wasCustomer ||
            effectiveCartController.items.isNotEmpty ||
            effectiveCartController.status != CartStatus.initial) {
          wasCustomer = false;
          lastLoadedCustomerId = null;
          effectiveCartController.reset();
        }
      }
    }

    if (authController != null) {
      authController.addListener(syncCartWithAuth);
      if (authController.state.isAuthenticated &&
          authController.state.role == UserRole.customer) {
        syncCartWithAuth();
      }
    }

    void redirectToLogin(BuildContext context) {
      if (authController != null && authController.state.isAuthenticated) {
        authController.logout().whenComplete(() {
          if (context.mounted) {
            context.go(AppRoutes.login);
          }
        });
      } else {
        context.go(AppRoutes.login);
      }
    }

    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: authController,
      redirect: authController == null
          ? null
          : (BuildContext context, GoRouterState state) {
              return _authRedirect(authController, state);
            },
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          redirect: (BuildContext context, GoRouterState state) {
            if (authController != null &&
                authController.state.isAuthenticated &&
                authController.state.user != null) {
              return homeRouteForRole(authController.state.role);
            }
            return AppRoutes.customerHome;
          },
        ),
        GoRoute(
          path: '/payment-finish',
          redirect: (BuildContext context, GoRouterState state) =>
              AppRoutes.customerOrders,
        ),
        GoRoute(
          path: '/email-verified',
          redirect: (BuildContext context, GoRouterState state) {
            if (authController != null &&
                authController.state.isAuthenticated &&
                authController.state.user != null) {
              return homeRouteForRole(authController.state.role);
            }
            return AppRoutes.login;
          },
        ),
        GoRoute(
          path: AppRoutes.splash,
          redirect: (BuildContext context, GoRouterState state) =>
              AppRoutes.customerHome,
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          redirect: (BuildContext context, GoRouterState state) =>
              AppRoutes.customerHome,
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (BuildContext context, GoRouterState state) => _AuthRoute(
            controller: authController,
            initialTab: AuthTab.login,
            initialPortal: AuthPortal.fromQuery(
              state.uri.queryParameters['peran'],
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (BuildContext context, GoRouterState state) => _AuthRoute(
            controller: authController,
            initialTab: AuthTab.register,
          ),
        ),
        GoRoute(
          path: AppRoutes.customerVerifyEmailSent,
          builder: (BuildContext context, GoRouterState state) {
            final String nama = state.uri.queryParameters['nama'] ??
                authController?.state.user?.name ??
                'Pelanggan';
            final String email = state.uri.queryParameters['email'] ??
                authController?.state.user?.email ??
                '';
            return EmailVerificationPendingScreen(
              name: nama,
              email: email,
              onContinue: () => context.go(AppRoutes.customerHome),
              onResend: DataProviders.hasApiClient
                  ? DataProviders.resendCustomerVerificationEmail
                  : null,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (BuildContext context, GoRouterState state) {
            final AuthPortal initialPortal = AuthPortal.fromQuery(
              state.uri.queryParameters['peran'],
            );
            return ForgotPasswordScreen(
              initialPortal: initialPortal,
              onCancel: () => context.go(AppRoutes.login),
              onBackToLogin: () => context.go(AppRoutes.login),
              onOpenResetPassword: (AuthPortal portal) => context.go(
                '${AppRoutes.resetPassword}?peran=${portal.name}',
              ),
              onRequestReset: authController == null
                  ? null
                  : (String email, AuthPortal portal) async {
                      final bool ok = await authController.requestPasswordReset(
                        email: email,
                        portal: portal,
                      );
                      if (!ok) {
                        throw Exception(
                          authController.state.errorMessage ??
                              'Gagal mengirim tautan reset password.',
                        );
                      }
                    },
            );
          },
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (BuildContext context, GoRouterState state) {
            final AuthPortal initialPortal = AuthPortal.fromQuery(
              state.uri.queryParameters['peran'],
            );
            final String initialToken =
                state.uri.queryParameters['token'] ?? '';
            return ResetPasswordScreen(
              initialPortal: initialPortal,
              initialToken: initialToken,
              onCancel: () => context.go(AppRoutes.login),
              onBackToLoginWithPortal: (AuthPortal portal) => context.go(
                '${AppRoutes.login}?peran=${portal.name}',
              ),
              onSubmit: authController == null
                  ? null
                  : (ResetPasswordFormData data) async {
                      final bool ok = await authController.resetPassword(
                        token: data.token,
                        newPassword: data.newPassword,
                        portal: data.portal,
                      );
                      if (!ok) {
                        throw Exception(
                          authController.state.errorMessage ??
                              'Gagal mengatur ulang password.',
                        );
                      }
                    },
            );
          },
        ),

        // =====================================================================
        // SHELL 1: PELANGGAN (`UserRole.customer`)
        // 3 Tab: Menu | Pesanan | Profil (+ FloatingCartBar melayang)
        // =====================================================================
        ShellRoute(
          builder: (BuildContext context, GoRouterState state, Widget child) {
            return _AuthUserBuilder(
              controller: authController,
              builder: (BuildContext context, AuthUser? user) => _CustomerShell(
                activeTab: customerNavTabFor(state.uri.path),
                cartController: effectiveCartController,
                isLoggedIn: user != null,
                child: child,
              ),
            );
          },
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.customerHome,
              builder: (BuildContext context, GoRouterState state) =>
                  _AuthUserBuilder(
                controller: authController,
                builder: (BuildContext context, AuthUser? user) =>
                    CustomerCatalogScreen(
                  key: const Key('customer_home_screen'),
                  user: user,
                  catalogControllerFactory: () => CustomerCatalogController(
                    getProducts: DataProviders.getCatalogProducts(),
                    loadHeroBanner: DataProviders.fetchStorefrontHeroBanner,
                  ),
                  cartController: effectiveCartController,
                  onOpenCart: () => context.go(AppRoutes.customerCart),
                  onCheckout: () => context.push(AppRoutes.customerCheckout),
                  onRequireLogin: () => redirectToLogin(context),
                  onNotificationTap: user != null
                      ? () => context.push(AppRoutes.notifications)
                      : null,
                ),
              ),
            ),
            GoRoute(
              path: AppRoutes.customerMenu,
              builder: (BuildContext context, GoRouterState state) =>
                  _AuthUserBuilder(
                controller: authController,
                builder: (BuildContext context, AuthUser? user) =>
                    CustomerCatalogScreen(
                  key: const Key('customer_menu_screen'),
                  user: user,
                  catalogControllerFactory: () => CustomerCatalogController(
                    getProducts: DataProviders.getCatalogProducts(),
                    loadHeroBanner: DataProviders.fetchStorefrontHeroBanner,
                  ),
                  cartController: effectiveCartController,
                  onOpenCart: () => context.go(AppRoutes.customerCart),
                  onCheckout: () => context.push(AppRoutes.customerCheckout),
                  onRequireLogin: () => redirectToLogin(context),
                  onNotificationTap: user != null
                      ? () => context.push(AppRoutes.notifications)
                      : null,
                ),
              ),
            ),
            GoRoute(
              path: AppRoutes.customerCart,
              builder: (BuildContext context, GoRouterState state) =>
                  CustomerCartScreen(
                controller: effectiveCartController,
                onCheckout: () => context.push(AppRoutes.customerCheckout),
                onBrowseMenu: () => context.go(AppRoutes.customerHome),
                onRequireLogin: () => redirectToLogin(context),
              ),
            ),
            GoRoute(
              path: AppRoutes.customerOrders,
              builder: (BuildContext context, GoRouterState state) =>
                  CustomerOrdersScreen(
                controllerFactory: () => CustomerOrdersController(
                  getOrders: DataProviders.getCustomerOrders(),
                  getOrderDetail: DataProviders.getCustomerOrderDetail(),
                  syncOrderPayment: DataProviders.syncCustomerOrderPayment(),
                ),
                onBrowseMenu: () => context.go(AppRoutes.customerHome),
                onOpenNotifications: () =>
                    context.push(AppRoutes.notifications),
                onReorder: (CustomerOrder order) async {
                  final bool ok =
                      await effectiveCartController.reorderFromOrder(order);
                  if (!context.mounted) return;
                  if (ok) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Menu pesanan ditambahkan ke keranjang.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    context.push(AppRoutes.customerCheckout);
                  } else if (effectiveCartController.requiresLogin) {
                    redirectToLogin(context);
                  }
                },
              ),
            ),
            GoRoute(
              path: AppRoutes.customerAccount,
              builder: (BuildContext context, GoRouterState state) =>
                  _AuthUserBuilder(
                controller: authController,
                builder: (BuildContext context, AuthUser? user) =>
                    CustomerProfileScreen(
                  user: user,
                  controllerFactory: () => CustomerProfileController(
                    getProfile: DataProviders.getCustomerProfile(),
                    updateProfile: DataProviders.updateCustomerProfile(),
                    changePassword: DataProviders.changeCustomerPassword(),
                  ),
                  onLogout: () async {
                    await authController?.logout();
                    if (context.mounted) {
                      context.go(AppRoutes.login);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.customerCheckout,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) =>
                CustomerCheckoutScreen(
              cartController: effectiveCartController,
              user: user,
              checkoutControllerFactory: () => CustomerCheckoutController(
                checkoutOrder: DataProviders.checkoutCustomerOrder(),
                initialAddress: user?.address ?? '',
              ),
              onRequireLogin: () => redirectToLogin(context),
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.customerCart);
                }
              },
              onViewOrders: () => context.go(AppRoutes.customerOrders),
              onBrowseMenu: () => context.go(AppRoutes.customerMenu),
            ),
          ),
        ),

        // =====================================================================
        // SHELL 2: ADMIN & SUPER ADMIN (`UserRole.admin` | `UserRole.superAdmin`)
        // Navbar Figma (`Home | Analytics | + | Ai Asistant | Audit & Stok`) + Drawer
        // =====================================================================
        ShellRoute(
          builder: (BuildContext context, GoRouterState state, Widget child) {
            return _AdminShell(
              activeTab: bottomNavTabFor(state.uri.path),
              currentPath: state.uri.path,
              authController: authController,
              child: child,
            );
          },
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (BuildContext context, GoRouterState state) =>
                  _AuthUserBuilder(
                controller: authController,
                builder: (BuildContext context, AuthUser? user) {
                  final ProfileViewData profileData = user == null
                      ? ProfileViewData.sample
                      : ProfileViewData(
                          name: user.name,
                          email: user.email,
                          role: user.role.label,
                          avatarAsset: ProfileViewData.sample.avatarAsset,
                          avatarUrl: user.avatarUrl,
                          phone: user.phone ?? ProfileViewData.sample.phone,
                        );

                  return DashboardScreen(
                    profile: profileData,
                    controllerFactory: DataProviders.hasDashboard
                        ? DataProviders.createDashboardController
                        : null,
                    onMenuTap: () => _AdminShellScope.openDrawerOf(context),
                    onViewProfile: () => context.push(AppRoutes.profile),
                    onSeeAllActivities: () =>
                        context.push(AppRoutes.activities),
                    onAnalyticsTap: () => context.go(AppRoutes.analytics),
                    onNotificationTap: () =>
                        context.push(AppRoutes.notifications),
                    onQuickCommand: (_) => context.go(AppRoutes.chatbot),
                    onSendCommand: (_) => context.go(AppRoutes.chatbot),
                    onLogout: () async {
                      await authController?.logout();
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    },
                  );
                },
              ),
            ),
            GoRoute(
              path: AppRoutes.analytics,
              builder: (BuildContext context, GoRouterState state) =>
                  _buildAdminDataScreen(context),
            ),
            GoRoute(
              path: AppRoutes.data,
              builder: (BuildContext context, GoRouterState state) =>
                  _buildAdminDataScreen(context),
            ),
            GoRoute(
              path: AppRoutes.chatbot,
              builder: (BuildContext context, GoRouterState state) =>
                  _AuthUserBuilder(
                controller: authController,
                builder: (BuildContext context, AuthUser? user) =>
                    ChatbotScreen(
                  currentUser: user,
                  controllerFactory: DataProviders.createAiChatController,
                  onBack: () => context.go(AppRoutes.dashboard),
                  onNotificationTap: () =>
                      context.push(AppRoutes.notifications),
                ),
              ),
            ),
            GoRoute(
              path: AppRoutes.audit,
              builder: (BuildContext context, GoRouterState state) =>
                  AuditScreen(
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.dashboard);
                  }
                },
                controllerFactory: DataProviders.createAuditLogController,
              ),
            ),
          ],
        ),

        // =====================================================================
        // RUTE DRAWER ADMIN & SUPER ADMIN
        // =====================================================================
        GoRoute(
          path: AppRoutes.adminOrders,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) =>
                AdminOrdersScreen(
              controllerFactory: DataProviders.createAdminOrdersController,
              onMarkPaidManual: (user?.role.isSuperAdmin == true &&
                      DataProviders.hasApiClient)
                  ? (int id, {String? note}) =>
                      DataProviders.markOrderPaidManual(
                        orderId: id,
                        note: note,
                      )
                  : null,
              onBack: () => _popOrDashboard(context),
              onNotificationTap: () => context.push(AppRoutes.notifications),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.adminAccount,
          builder: (BuildContext context, GoRouterState state) => ProfileScreen(
            onBack: () => _popOrDashboard(context),
            onAccount: () async {
              await context.push(AppRoutes.profileAccount);
              await authController?.refreshSession();
            },
            onSettings: () => context.push(AppRoutes.profileSettings),
            onHelp: () => context.push(AppRoutes.profileHelp),
            controllerFactory: () => ProfileController(
              getProfile: DataProviders.getProfile(),
              updateProfile: DataProviders.updateProfile(),
              updateProfilePhoto: DataProviders.updateProfilePhoto(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.adminUsers,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) => AdminUsersScreen(
              currentUser: user,
              controllerFactory: DataProviders.createAdminUsersController,
              onBack: () => _popOrDashboard(context),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.adminCms,
          builder: (BuildContext context, GoRouterState state) =>
              AdminCmsScreen(
            controllerFactory: DataProviders.createAdminCmsController,
            onBack: () => _popOrDashboard(context),
          ),
        ),
        GoRoute(
          path: AppRoutes.adminCrm,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) => AdminCrmScreen(
              isSuperAdmin: user?.role.isSuperAdmin ?? true,
              controllerFactory: DataProviders.createAdminCrmController,
              onBack: () => _popOrDashboard(context),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.adminPromos,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) => AdminPromoScreen(
              isSuperAdmin: user?.role.isSuperAdmin ?? true,
              dataSourceFactory: DataProviders.createAdminPromoDataSource,
              onBack: () => _popOrDashboard(context),
            ),
          ),
        ),

        // =====================================================================
        // RUTE DRILL-DOWN & MODAL ADMIN (DI LUAR SHELL)
        // =====================================================================
        GoRoute(
          path: AppRoutes.notifications,
          builder: (BuildContext context, GoRouterState state) =>
              _AuthUserBuilder(
            controller: authController,
            builder: (BuildContext context, AuthUser? user) {
              final bool isCustomer = user?.role.isCustomer ?? false;
              final bool canUseLiveApi =
                  DataProviders.hasApiClient && user != null;
              return NotificationsScreen(
                key: ValueKey<String>(
                  'notif_${user?.role.name ?? 'guest'}_${user?.id ?? 0}',
                ),
                controllerFactory: canUseLiveApi
                    ? () => DataProviders.createNotificationsController(
                          isCustomer: isCustomer,
                        )
                    : null,
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      isCustomer
                          ? AppRoutes.customerOrders
                          : AppRoutes.dashboard,
                    );
                  }
                },
                onReconcile: () => context.go(AppRoutes.analytics),
                onQuickProcessOrder: canUseLiveApi && !isCustomer
                    ? (item, int orderId) async {
                        final ordersCtrl =
                            DataProviders.createAdminOrdersController();
                        try {
                          return await ordersCtrl.updateStatus(
                            orderId: orderId,
                            newStatus: CustomerOrderStatus.diproses,
                          );
                        } finally {
                          ordersCtrl.dispose();
                        }
                      }
                    : null,
                onOpenNotificationUrl: (String? actionUrl) {
                  if (isCustomer) {
                    context.go(AppRoutes.customerOrders);
                  } else if (actionUrl != null &&
                      actionUrl.contains('customers')) {
                    context.go(AppRoutes.adminCrm);
                  } else {
                    context.go(AppRoutes.adminOrders);
                  }
                },
              );
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.activities,
          builder: (BuildContext context, GoRouterState state) =>
              ActivitiesScreen(
            loader: DataProviders.hasApiClient
                ? DataProviders.fetchLiveActivities
                : null,
            onActivityTap: (ActivityData item) =>
                showActivityDetailSheet(context, item),
            onBack: () => _popOrDashboard(context),
          ),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (BuildContext context, GoRouterState state) {
            return ProfileScreen(
              onBack: () => _popOrDashboard(context),
              onAccount: () async {
                await context.push(AppRoutes.profileAccount);
                await authController?.refreshSession();
              },
              onSettings: () => context.push(AppRoutes.profileSettings),
              onHelp: () => context.push(AppRoutes.profileHelp),
              controllerFactory: () => ProfileController(
                getProfile: DataProviders.getProfile(),
                updateProfile: DataProviders.updateProfile(),
                updateProfilePhoto: DataProviders.updateProfilePhoto(),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileAccount,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              authController?.refreshSession();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profile);
              }
            }

            return ProfileAccountScreen(
              onBack: back,
              onPickPhoto: _pickProfilePhotoDraft,
              controllerFactory: () => ProfileController(
                getProfile: DataProviders.getProfile(),
                updateProfile: DataProviders.updateProfile(),
                updateProfilePhoto: DataProviders.updateProfilePhoto(),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.adminPos,
          builder: (BuildContext context, GoRouterState state) {
            return AdminPosMdiScreen(
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.dashboard);
                }
              },
              loadMenu: DataProviders.hasApiClient
                  ? () async {
                      final List<Map<String, Object?>> raw =
                          await DataProviders.fetchPosProductsRaw();
                      final List<PosMenuOption> options = <PosMenuOption>[];
                      for (final Map<String, Object?> p in raw) {
                        final int pid = (p['id'] as num?)?.toInt() ?? 0;
                        final String nama = '${p['namaBarang'] ?? 'Menu'}';
                        final int basePrice =
                            num.tryParse('${p['hargaDefault'] ?? 0}')
                                    ?.round() ??
                                0;
                        final Object? vList = p['varianList'];
                        if (vList is List && vList.isNotEmpty) {
                          for (final Object? rawV in vList) {
                            if (rawV is Map) {
                              options.add(
                                PosMenuOption(
                                  produkId: pid,
                                  produkVarianId: (rawV['id'] as num?)?.toInt(),
                                  nama: '$nama (${rawV['namaVarian'] ?? ''})',
                                  harga: num.tryParse(
                                              '${rawV['harga'] ?? basePrice}')
                                          ?.round() ??
                                      basePrice,
                                  stok: (rawV['stok'] as num?)?.toInt(),
                                ),
                              );
                            }
                          }
                        } else {
                          options.add(
                            PosMenuOption(
                              produkId: pid,
                              nama: nama,
                              harga: basePrice,
                            ),
                          );
                        }
                      }
                      return options;
                    }
                  : null,
              onSubmitOrder: DataProviders.hasApiClient
                  ? DataProviders.submitPosOrder
                  : null,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileSettings,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profile);
              }
            }

            return ProfileSettingsScreen(
              onBack: back,
              onChangePassword: () =>
                  context.push(AppRoutes.profileChangePassword),
              onNotifications: () =>
                  context.push(AppRoutes.profileNotifications),
              onTerms: () => context.push(AppRoutes.profileTerms),
              onLogout: () async {
                await authController?.logout();
                if (context.mounted) {
                  context.go(AppRoutes.login);
                }
              },
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileChangePassword,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profileSettings);
              }
            }

            return ChangePasswordScreen(
              onBack: back,
              onDone: () => context.go(AppRoutes.profileSettings),
              controllerFactory: () => ChangePasswordController(
                changePassword: DataProviders.changePassword(),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileNotifications,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profileSettings);
              }
            }

            return NotificationPreferencesScreen(
              onBack: back,
              controllerFactory: () => NotificationPreferencesController(
                getPreferences: DataProviders.getNotificationPreferences(),
                updatePreferences:
                    DataProviders.updateNotificationPreferences(),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileTerms,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profileSettings);
              }
            }

            return TermsScreen(onBack: back);
          },
        ),
        GoRoute(
          path: AppRoutes.profileHelp,
          builder: (BuildContext context, GoRouterState state) {
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profile);
              }
            }

            return HelpTopicsScreen(
              onBack: back,
              onArticleTap: (String id) =>
                  context.push(AppRoutes.profileHelpArticle(id)),
              controllerFactory: () => HelpTopicsController(
                getTopics: DataProviders.getHelpTopics(),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profileHelpDetail,
          builder: (BuildContext context, GoRouterState state) {
            final String articleId =
                state.pathParameters['articleId'] ?? 'topik-transaksi';
            void back() {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profileHelp);
              }
            }

            return HelpDetailScreen(
              onBack: back,
              controllerFactory: () => HelpDetailController(
                getArticle: DataProviders.getHelpArticle(),
                articleId: articleId,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.freeTableCreate,
          builder: (BuildContext context, GoRouterState state) =>
              FreeTableCategoryScreen(
            onClose: () => _popOrDashboard(context),
            controllerFactory: () => FreeTableCategoryController(
              createCategory: DataProviders.createFreeTableCategory(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.categoryCreate,
          builder: (BuildContext context, GoRouterState state) =>
              FreeTableCategoryScreen(
            onClose: () => _popOrDashboard(context),
            controllerFactory: () => FreeTableCategoryController(
              createCategory: DataProviders.createFreeTableCategory(),
              initialState: const FreeTableCategoryState.incomeExample(),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildAdminDataScreen(BuildContext context) {
    return AnalyticsScreen(
      controllerFactory: DataProviders.hasTransaction
          ? DataProviders.createTransactionsController
          : null,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.dashboard);
        }
      },
      onNotificationTap: () => context.push(AppRoutes.notifications),
      onAddTap: () => _showCategoryCreatePopup(context),
      onSeeAllActivities: () => context.push(AppRoutes.activities),
      onExportExcel: DataProviders.hasReportExport
          ? DataProviders.exportTransactionsExcel
          : null,
    );
  }

  static Future<ProfilePhotoDraft?> _pickProfilePhotoDraft() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (picked == null) {
        return null;
      }
      final Uint8List bytes = await picked.readAsBytes();
      final String lower = picked.name.toLowerCase();
      final String mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      return ProfilePhotoDraft(
        imageUrl: 'data:$mime;base64,${base64Encode(bytes)}',
      );
    } catch (_) {
      return null;
    }
  }

  static void _popOrDashboard(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.dashboard);
    }
  }

  /// Rute beranda utama berdasarkan [role] pengguna yang sedang login.
  static String homeRouteForRole(UserRole? role) {
    return role == UserRole.customer
        ? AppRoutes.customerHome
        : AppRoutes.dashboard;
  }

  /// Menentukan tab aktif pada navbar Figma [BukuDapurBottomNavBar] dari path URI.
  static BottomNavTab bottomNavTabFor(String path) {
    final String location = _normalizePath(path);
    return switch (location) {
      AppRoutes.analytics || AppRoutes.data => BottomNavTab.analytics,
      AppRoutes.chatbot => BottomNavTab.aiAssistant,
      AppRoutes.audit => BottomNavTab.audit,
      _ => BottomNavTab.home,
    };
  }

  /// Rute tujuan untuk setiap tab pada [BukuDapurBottomNavBar].
  static String pathForBottomNavTab(BottomNavTab tab) => switch (tab) {
        BottomNavTab.home => AppRoutes.dashboard,
        BottomNavTab.analytics => AppRoutes.analytics,
        BottomNavTab.aiAssistant => AppRoutes.chatbot,
        BottomNavTab.audit => AppRoutes.audit,
      };

  /// Menentukan tab aktif pada navbar 5-tab Admin dari path URI (kompatibilitas).
  static AdminNavTab adminNavTabFor(String path) {
    final String location = _normalizePath(path);
    return switch (location) {
      AppRoutes.adminOrders => AdminNavTab.orders,
      AppRoutes.data || AppRoutes.analytics => AdminNavTab.data,
      AppRoutes.chatbot => AdminNavTab.ai,
      AppRoutes.adminAccount => AdminNavTab.account,
      _ => AdminNavTab.home,
    };
  }

  /// Rute tujuan untuk setiap tab pada navbar 5-tab Admin (kompatibilitas).
  static String pathForAdminTab(AdminNavTab tab) => switch (tab) {
        AdminNavTab.home => AppRoutes.dashboard,
        AdminNavTab.orders => AppRoutes.adminOrders,
        AdminNavTab.data => AppRoutes.data,
        AdminNavTab.ai => AppRoutes.chatbot,
        AdminNavTab.account => AppRoutes.adminAccount,
      };

  /// Menentukan tab aktif pada navbar 3-tab Pelanggan dari path URI.
  static CustomerNavTab customerNavTabFor(String path) {
    final String location = _normalizePath(path);
    return switch (location) {
      AppRoutes.customerOrders => CustomerNavTab.pesanan,
      AppRoutes.customerAccount => CustomerNavTab.akun,
      _ => CustomerNavTab.menu,
    };
  }

  /// Rute tujuan untuk setiap tab pada navbar 3-tab Pelanggan.
  static String pathForCustomerTab(CustomerNavTab tab) => switch (tab) {
        CustomerNavTab.menu => AppRoutes.customerHome,
        CustomerNavTab.pesanan => AppRoutes.customerOrders,
        CustomerNavTab.akun => AppRoutes.customerAccount,
      };

  /// Rute tujuan untuk setiap item [AdminDrawerItem].
  static String pathForAdminDrawer(AdminDrawerItem item) => switch (item) {
        AdminDrawerItem.pos => AppRoutes.adminPos,
        AdminDrawerItem.orders => AppRoutes.adminOrders,
        AdminDrawerItem.audit => AppRoutes.audit,
        AdminDrawerItem.profile => AppRoutes.profile,
        AdminDrawerItem.users => AppRoutes.adminUsers,
        AdminDrawerItem.promos => AppRoutes.adminPromos,
        AdminDrawerItem.cms => AppRoutes.adminCms,
        AdminDrawerItem.crm => AppRoutes.adminCrm,
      };

  /// Menentukan item Drawer yang cocok dengan path saat ini (bila ada).
  static AdminDrawerItem? adminDrawerItemFor(String path) {
    final String location = _normalizePath(path);
    return switch (location) {
      AppRoutes.adminPos => AdminDrawerItem.pos,
      AppRoutes.adminOrders => AdminDrawerItem.orders,
      AppRoutes.audit => AdminDrawerItem.audit,
      AppRoutes.profile || AppRoutes.adminAccount => AdminDrawerItem.profile,
      AppRoutes.adminUsers => AdminDrawerItem.users,
      AppRoutes.adminPromos => AdminDrawerItem.promos,
      AppRoutes.adminCms => AdminDrawerItem.cms,
      AppRoutes.adminCrm => AdminDrawerItem.crm,
      _ => null,
    };
  }

  static String _normalizePath(String path) {
    if (path.isEmpty) {
      return '/';
    }
    return path.length > 1 && path.endsWith('/')
        ? path.substring(0, path.length - 1)
        : path;
  }

  /// Rute publik/auth yang dapat diakses tanpa sesi login.
  static const Set<String> _publicAuthLocations = <String>{
    '/',
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
    AppRoutes.resetPassword,
  };

  /// Rute etalase publik yang dapat dijelajahi tamu (Guest) tanpa wajib login.
  /// Keranjang, Checkout, Pesanan, Akun, dan portal Admin tetap mewajibkan login.
  static const Set<String> _publicGuestStorefrontLocations = <String>{
    AppRoutes.customerHome,
    AppRoutes.customerMenu,
  };

  /// Apakah [location] termasuk ruang rute Pelanggan (`/customer` & `/customer/*`).
  static bool _isCustomerRoute(String location) {
    return location == AppRoutes.customerHome ||
        location.startsWith('${AppRoutes.customerHome}/');
  }

  /// Apakah [location] dikunci khusus untuk `SUPER_ADMIN` (RBAC v3.0: `Users`, `Audit`).
  static bool _isSuperAdminOnlyRoute(String location) {
    return location == AppRoutes.adminUsers ||
        location.startsWith('${AppRoutes.adminUsers}/') ||
        location == AppRoutes.adminPromos ||
        location.startsWith('${AppRoutes.adminPromos}/') ||
        location == AppRoutes.audit ||
        location.startsWith('${AppRoutes.audit}/');
  }

  static String? _authRedirect(
    AuthController controller,
    GoRouterState state,
  ) {
    final AuthStatus status = controller.state.status;
    final String rawLocation =
        state.matchedLocation.isEmpty ? state.uri.path : state.matchedLocation;
    final String location = _normalizePath(rawLocation);
    final bool isPublicAuth = _publicAuthLocations.contains(location);
    final bool isGuestStorefront =
        _publicGuestStorefrontLocations.contains(location);

    // Tahan perpindahan saat bootstrap sedang memvalidasi token tersimpan,
    // namun jangan biarkan rute terlindung dirender sebelum sesi selesai dicek.
    if (status == AuthStatus.checking) {
      return (isPublicAuth || isGuestStorefront)
          ? null
          : AppRoutes.customerHome;
    }

    final AuthUser? user = controller.state.user;
    if (status == AuthStatus.authenticated && user != null) {
      final UserRole role = user.role;
      final String roleHome = homeRouteForRole(role);

      if (isPublicAuth) {
        return roleHome;
      }

      // Isolasi Pelanggan: hanya boleh mengakses rute `/customer`, `/customer/*`, & `/notifications`.
      if (role.isCustomer) {
        return (_isCustomerRoute(location) ||
                location == AppRoutes.notifications)
            ? null
            : AppRoutes.customerHome;
      }

      // Isolasi Admin & Super Admin: tidak boleh mengakses rute Pelanggan.
      if (_isCustomerRoute(location)) {
        return AppRoutes.dashboard;
      }

      // Gating ketat `SUPER_ADMIN`: `ADMIN` biasa ditolak dari Users, CMS, CRM.
      if (!role.isSuperAdmin && _isSuperAdminOnlyRoute(location)) {
        return AppRoutes.dashboard;
      }

      return null;
    }

    if (!isPublicAuth && !isGuestStorefront) {
      return AppRoutes.login;
    }

    return null;
  }
}

/// Helper reaktif yang membangun ulang anak saat user di [AuthController] berubah.
class _AuthUserBuilder extends StatelessWidget {
  const _AuthUserBuilder({
    required this.builder,
    this.controller,
  });

  final AuthController? controller;
  final Widget Function(BuildContext context, AuthUser? user) builder;

  @override
  Widget build(BuildContext context) {
    final AuthController? auth = controller;
    if (auth == null) {
      return builder(context, null);
    }
    return ListenableBuilder(
      listenable: auth,
      builder: (BuildContext context, Widget? _) =>
          builder(context, auth.state.user),
    );
  }
}

/// Layar auth yang mendengarkan [AuthController] dan meneruskan aksi ke API.
class _AuthRoute extends StatelessWidget {
  const _AuthRoute({
    required this.initialTab,
    this.initialPortal = AuthPortal.admin,
    this.controller,
  });

  final AuthTab initialTab;
  final AuthPortal initialPortal;
  final AuthController? controller;

  @override
  Widget build(BuildContext context) {
    final AuthController? auth = controller;

    if (auth == null) {
      return AuthScreen(
        key: ValueKey<String>('${initialTab.name}_${initialPortal.name}'),
        initialTab: initialTab,
        initialPortal: initialPortal,
        // Fallback khusus test terisolasi tanpa composition root.
        onLoginSubmit: (_) => context.go(AppRoutes.dashboard),
        onRegisterSubmit: (_) => context.go(AppRoutes.dashboard),
        onForgotPasswordWithPortal: (AuthPortal portal) => context.go(
          '${AppRoutes.forgotPassword}?peran=${portal.name}',
        ),
        onBrowseAsGuest: () => context.go(AppRoutes.customerHome),
      );
    }

    return ListenableBuilder(
      listenable: auth,
      builder: (BuildContext context, Widget? child) {
        final AuthState state = auth.state;
        final bool isAuthenticating = state.status == AuthStatus.authenticating;

        return AuthScreen(
          key: ValueKey<String>('${initialTab.name}_${initialPortal.name}'),
          initialTab: initialTab,
          initialPortal: initialPortal,
          isLoginLoading: isAuthenticating,
          loginError: state.errorMessage,
          isRegisterLoading: isAuthenticating,
          registerError: state.errorMessage,
          onLoginSubmit: (LoginFormData data) async {
            final bool success = await auth.login(
              email: data.email,
              password: data.password,
              portal: data.portal,
              unified: true,
            );
            if (success && context.mounted) {
              context.go(AppRouter.homeRouteForRole(auth.state.role));
            }
          },
          onRegisterSubmit: (RegisterFormData data) async {
            final bool success = await auth.register(
              name: data.name,
              email: data.email,
              phone: data.phone,
              address: data.address,
              password: data.password,
              promotionAllowed: data.promotionAllowed,
            );
            if (success && context.mounted) {
              context.go(AppRoutes.customerHome);
            }
          },
          onForgotPasswordWithPortal: (AuthPortal portal) => context.go(
            '${AppRoutes.forgotPassword}?peran=${portal.name}',
          ),
          onTabChanged: auth.clearError,
          onFieldChanged: auth.clearError,
          onBrowseAsGuest: () => context.go(AppRoutes.customerHome),
        );
      },
    );
  }
}

/// Scope pembuka [AdminDrawer] bagi layar di dalam [_AdminShell] yang memiliki
/// `Scaffold` internal sendiri.
class _AdminShellScope extends InheritedWidget {
  const _AdminShellScope({
    required this.openDrawer,
    required super.child,
  });

  final VoidCallback openDrawer;

  static void openDrawerOf(BuildContext context) {
    final _AdminShellScope? scope =
        context.dependOnInheritedWidgetOfExactType<_AdminShellScope>();
    if (scope != null) {
      scope.openDrawer();
      return;
    }
    Scaffold.maybeOf(context)?.openDrawer();
  }

  @override
  bool updateShouldNotify(_AdminShellScope oldWidget) =>
      oldWidget.openDrawer != openDrawer;
}

/// Shell untuk `ADMIN` dan `SUPER_ADMIN` yang memakai navbar Figma asli
/// ([BukuDapurBottomNavBar]: `Home | Analytics | + | Ai Asistant | Audit & Stok`)
/// lengkap dengan [AdminDrawer].
class _AdminShell extends StatefulWidget {
  const _AdminShell({
    required this.activeTab,
    required this.currentPath,
    required this.child,
    this.authController,
  });

  final BottomNavTab activeTab;
  final String currentPath;
  final AuthController? authController;
  final Widget child;

  @override
  State<_AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<_AdminShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    // Blur kaca bawah dimatikan di semua tab navigasi agar konten dan pop-up
    // selalu tampil bersih tanpa tertutup blur navbar.
    const bool glassEnabled = false;

    return _AuthUserBuilder(
      controller: widget.authController,
      builder: (BuildContext context, AuthUser? authUser) =>
          GlobalNotificationWatcher(
        isCustomer: false,
        enabled: authUser != null && !authUser.role.isCustomer,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: SojuColors.homeBackground,
          extendBody: false,
          drawer: _AuthUserBuilder(
            controller: widget.authController,
            builder: (BuildContext context, AuthUser? user) {
              final UserRole effectiveRole = user?.role ?? UserRole.admin;
              return AdminDrawer(
                role: effectiveRole,
                userName: user?.name ?? ProfileViewData.sample.name,
                userEmail: user?.email ?? ProfileViewData.sample.email,
                avatarUrl: user?.avatarUrl,
                selectedItem: AppRouter.adminDrawerItemFor(widget.currentPath),
                onSelectItem: (AdminDrawerItem item) {
                  Navigator.of(context).pop();
                  final String target = AppRouter.pathForAdminDrawer(item);
                  if (item == AdminDrawerItem.audit) {
                    context.go(target);
                  } else {
                    context.push(target);
                  }
                },
                onLogout: () async {
                  Navigator.of(context).pop();
                  await widget.authController?.logout();
                  if (context.mounted) {
                    context.go(AppRoutes.login);
                  }
                },
              );
            },
          ),
          body: _AdminShellScope(
            openDrawer: _openDrawer,
            child: Stack(
              key: const Key('admin_shell_body'),
              children: <Widget>[
                Positioned.fill(child: widget.child),
              ],
            ),
          ),
          bottomNavigationBar: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: BukuDapurBottomNavBar(
                activeTab: widget.activeTab,
                glassEnabled: glassEnabled,
                onTabSelected: (BottomNavTab tab) {
                  context.go(AppRouter.pathForBottomNavTab(tab));
                },
                onAddTap: () => _showCategoryCreatePopup(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shell 3-tab untuk Pelanggan (`UserRole.customer`):
/// `Menu | Pesanan | Profil` (dengan FloatingCartBar di atas navbar).
class _CustomerShell extends StatelessWidget {
  const _CustomerShell({
    required this.activeTab,
    required this.child,
    this.cartController,
    this.isLoggedIn = false,
  });

  final CustomerNavTab activeTab;
  final Widget child;
  final CustomerCartController? cartController;
  final bool isLoggedIn;

  @override
  Widget build(BuildContext context) {
    return GlobalNotificationWatcher(
      isCustomer: true,
      enabled: isLoggedIn,
      child: Scaffold(
        key: const Key('customer_shell_scaffold'),
        backgroundColor: SojuColors.homeBackground,
        body: child,
        bottomNavigationBar: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: cartController == null
                ? CustomerBottomNavBar(
                    activeTab: activeTab,
                    onTabSelected: (CustomerNavTab tab) {
                      context.go(AppRouter.pathForCustomerTab(tab));
                    },
                  )
                : ListenableBuilder(
                    listenable: cartController!,
                    builder: (BuildContext context, _) {
                      return CustomerBottomNavBar(
                        activeTab: activeTab,
                        cartBadgeCount: cartController!.totalQuantity,
                        onTabSelected: (CustomerNavTab tab) {
                          context.go(AppRouter.pathForCustomerTab(tab));
                        },
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
