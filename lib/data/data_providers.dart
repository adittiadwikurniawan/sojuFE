// lib/data/data_providers.dart
//
// Titik pemilihan sumber data (mock Phase A / REST Phase B).
//
// Presentation hanya memakai usecase dari file ini. Saat backend tersedia,
// ganti datasource mock dengan datasource remote tanpa mengubah
// screen, provider, atau entity.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/services/api_client/api_client.dart';
import '../core/services/api_client/api_response.dart';
import '../core/services/token_storage/token_storage.dart';
import '../domain/entities/admin_crm_entity.dart';
import '../domain/entities/sales_chat_entity.dart';
import '../domain/entities/storefront_entity.dart';
import 'models/storefront/storefront_models.dart';
import '../domain/repositories/admin_cms_repository.dart';
import '../domain/repositories/admin_crm_repository.dart';
import '../domain/repositories/admin_order_repository.dart';
import '../domain/repositories/admin_users_repository.dart';
import '../domain/repositories/ai_chat_repository.dart';
import '../domain/repositories/audit_repository.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/customer_order_repository.dart';
import '../domain/repositories/customer_profile_repository.dart';
import '../domain/repositories/dashboard_repository.dart';
import '../domain/repositories/free_table_repository.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/repositories/storefront_repository.dart';
import '../domain/repositories/transaction_repository.dart';
import '../domain/usecases/admin_cms_usecases.dart';
import '../domain/usecases/admin_crm_usecases.dart';
import '../domain/usecases/admin_order_usecases.dart';
import '../domain/usecases/admin_users_usecases.dart';
import '../domain/usecases/ai_chat_usecases.dart';
import '../domain/usecases/audit_usecases.dart';
import '../domain/usecases/auth_usecases.dart';
import '../domain/usecases/customer_order_usecases.dart';
import '../domain/usecases/customer_profile_usecases.dart';
import '../domain/usecases/dashboard_usecases.dart';
import '../domain/usecases/free_table_usecases.dart';
import '../domain/usecases/help_usecases.dart';
import '../domain/usecases/profile_usecases.dart';
import '../domain/usecases/sales_chat_usecases.dart';
import '../domain/usecases/storefront_usecases.dart';
import '../domain/usecases/transaction_usecases.dart';
import '../presentation/models/activity_view_data.dart';
import '../presentation/providers/admin_cms/admin_cms_controller.dart';
import '../presentation/providers/admin_crm/admin_crm_controller.dart';
import '../presentation/providers/admin_orders/admin_orders_controller.dart';
import '../presentation/providers/admin_users/admin_users_controller.dart';
import '../presentation/providers/ai/ai_chat_controller.dart';
import '../presentation/providers/audit/audit_log_controller.dart';
import '../presentation/providers/dashboard/dashboard_controller.dart';
import '../presentation/providers/notifications/notifications_controller.dart';
import '../presentation/providers/storefront/customer_cart_controller.dart';
import '../presentation/providers/transactions/transactions_controller.dart';
import 'datasources/mock/admin_cms_mock_datasource.dart';
import 'datasources/mock/admin_crm_mock_datasource.dart';
import 'datasources/mock/admin_order_mock_datasource.dart';
import 'datasources/mock/admin_users_mock_datasource.dart';
import 'datasources/mock/ai_chat_mock_datasource.dart';
import 'datasources/mock/audit_mock_datasource.dart';
import 'datasources/mock/customer_order_mock_datasource.dart';
import 'datasources/mock/customer_profile_mock_datasource.dart';
import 'datasources/mock/free_table_mock_datasource.dart';
import 'datasources/mock/help_mock_datasource.dart';
import 'datasources/mock/profile_mock_datasource.dart';
import 'datasources/mock/sales_chat_mock_datasource.dart';
import 'datasources/mock/storefront_mock_datasource.dart';
import 'datasources/remote/admin_cms_remote_datasource.dart';
import 'datasources/remote/admin_crm_remote_datasource.dart';
import 'datasources/remote/admin_order_remote_datasource.dart';
import 'datasources/remote/admin_promo_remote_datasource.dart';
import 'datasources/remote/admin_users_remote_datasource.dart';
import 'datasources/remote/ai_chat_remote_datasource.dart';
import 'datasources/remote/audit_remote_datasource.dart';
import 'datasources/remote/auth_remote_datasource.dart';
import 'datasources/remote/customer_order_remote_datasource.dart';
import 'datasources/remote/customer_profile_remote_datasource.dart';
import 'datasources/remote/dashboard_remote_datasource.dart';
import 'datasources/remote/free_table_remote_datasource.dart';
import 'datasources/remote/help_remote_datasource.dart';
import 'datasources/remote/notification_remote_datasource.dart';
import 'datasources/remote/profile_remote_datasource.dart';
import 'datasources/remote/report_export_service.dart';
import 'datasources/remote/storefront_remote_datasource.dart';
import 'datasources/remote/transaction_remote_datasource.dart';
import '../presentation/screens/analytics/models/analytics_export_request.dart';
import 'repositories/admin_cms_repository_impl.dart';
import 'repositories/admin_crm_repository_impl.dart';
import 'repositories/admin_order_repository_impl.dart';
import 'repositories/admin_users_repository_impl.dart';
import 'repositories/ai_chat_repository_impl.dart';
import 'repositories/audit_repository_impl.dart';
import 'repositories/auth_repository_impl.dart';
import 'repositories/customer_order_repository_impl.dart';
import 'repositories/customer_profile_repository_impl.dart';
import 'repositories/dashboard_repository_impl.dart';
import 'repositories/free_table_repository_impl.dart';
import 'repositories/help_repository_impl.dart';
import 'repositories/profile_repository_impl.dart';
import 'repositories/sales_chat_repository_impl.dart';
import 'repositories/storefront_repository_impl.dart';
import 'repositories/transaction_repository_impl.dart';

/// Factory dependency data tingkat aplikasi.
abstract final class DataProviders {
  static ApiClient? _apiClient;

  /// Notifier global yang dinaikkan setiap kali ada pencatatan kas baru
  /// sehingga Dashboard & Analytics otomatis refresh secara real-time.
  static final ValueNotifier<int> dataRevision = ValueNotifier<int>(0);

  static void notifyDataChanged() {
    dataRevision.value++;
  }

  static AuthRepository? _authRepository;
  static StorefrontRepository? _storefrontRepository;
  static CustomerOrderRepository? _customerOrderRepository;
  static CustomerProfileRepository? _customerProfileRepository;

  // Repositories untuk admin operasional live REST (TASK-026, TASK-027, TASK-028)
  static DashboardRepository? _dashboardRepository;
  static TransactionRepository? _transactionRepository;
  static AuditLogRepository? _auditLogRepository;
  static AdminOrderRepository? _adminOrderRepository;
  static AdminUsersRepository? _adminUsersRepository;
  static AdminCmsRepository? _adminCmsRepository;
  static AdminCrmRepository? _adminCrmRepository;
  static AiChatRepository? _aiChatRepository;
  static FreeTableRepository? _freeTableRepository;
  static ProfileRepository? _profileRepository;
  static ReportExportService? _reportExportService;

  /// Mengonfigurasi dependency remote dari composition root (`main.dart`).
  ///
  /// Data layer tidak mengimpor `app/config`; base URL dan token storage
  /// di-inject agar Phase A (mock) dan Phase B (REST) memakai titik yang sama.
  static void configure({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    String apiOrigin = '',
  }) {
    _apiClient = apiClient;
    _apiOrigin = apiOrigin.trim().replaceAll(RegExp(r'/+$'), '');
    _authRepository = AuthRepositoryImpl(
      AuthRemoteDataSource(apiClient),
      tokenStorage,
    );
    _storefrontRepository = StorefrontRepositoryImpl(
      StorefrontRemoteDataSource(apiClient),
      apiOrigin: apiOrigin,
    );
    _customerOrderRepository = CustomerOrderRepositoryImpl(
      CustomerOrderRemoteDataSource(apiClient),
    );
    _customerProfileRepository = CustomerProfileRepositoryImpl(
      CustomerProfileRemoteDataSource(apiClient),
    );

    // REST data providers untuk Admin operasional (TASK-026)
    _dashboardRepository = DashboardRepositoryImpl(
      DashboardRemoteDataSource(apiClient),
    );
    _transactionRepository = TransactionRepositoryImpl(
      TransactionRemoteDataSource(apiClient),
    );
    _auditLogRepository = AuditRepositoryImpl(
      AuditRemoteDataSource(apiClient),
    );
    _adminOrderRepository = AdminOrderRepositoryImpl(
      AdminOrderRemoteDataSource(apiClient),
    );
    _adminUsersRepository = AdminUsersRepositoryImpl(
      AdminUsersRemoteDataSource(apiClient),
    );
    _adminCmsRepository = AdminCmsRepositoryImpl(
      AdminCmsRemoteDataSource(apiClient),
      apiOrigin: apiOrigin,
    );
    _adminCrmRepository = AdminCrmRepositoryImpl(
      AdminCrmRemoteDataSource(apiClient),
    );
    _aiChatRepository = AiChatRepositoryImpl(
      AiChatRemoteDataSource(apiClient),
    );
    _freeTableRepository = FreeTableRepositoryImpl(
      FreeTableRemoteDataSource(apiClient),
    );
    _profileRepository = ProfileRepositoryImpl(
      ProfileRemoteDataSource(apiClient),
    );
    _reportExportService = apiOrigin.trim().isNotEmpty
        ? ReportExportService(
            apiOrigin: apiOrigin,
            tokenStorage: tokenStorage,
          )
        : null;

    resetCartController();
  }

  /// Apakah repository etalase Pelanggan (TASK-024) sudah dikonfigurasi.
  static bool get hasStorefront => _storefrontRepository != null;

  static final StorefrontMockDataSource _storefrontMockDataSource =
      StorefrontMockDataSource();

  static StorefrontRepository get _storefront {
    return _storefrontRepository ??
        StorefrontRepositoryImpl(_storefrontMockDataSource);
  }

  static CustomerCartController? _customerCartController;

  /// Mengambil atau mengonfigurasi controller keranjang Pelanggan bersama.
  static CustomerCartController customerCartController({
    CustomerCartController? custom,
  }) {
    if (custom != null) {
      _customerCartController = custom;
      return custom;
    }
    return _customerCartController ??= CustomerCartController(
      getCart: getCart(),
      saveCart: saveCart(),
    );
  }

  /// Mereset dan membuang controller keranjang bersama.
  static void resetCartController() {
    _customerCartController?.reset();
    _customerCartController?.dispose();
    _customerCartController = null;
  }

  /// Usecase katalog produk publik `/api/public/products`.
  static GetCatalogProducts getCatalogProducts() =>
      GetCatalogProducts(_storefront);

  static String _apiOrigin = '';

  static String _resolvePublicMediaUrl(String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty) return '';
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    if (_apiOrigin.isEmpty) return clean;
    final String path = clean.startsWith('/') ? clean : '/$clean';
    return '$_apiOrigin$path';
  }

  /// Memuat konten Hero Banner CMS publik (`headline_beranda`, `produk_unggulan`, `hero_banners`).
  /// Mengembalikan `null` dengan aman saat offline / mode mock sehingga katalog tetap tampil.
  static Future<StorefrontHeroBanner?> fetchStorefrontHeroBanner() async {
    final ApiClient? client = _apiClient;
    if (client == null) return null;
    try {
      final List<ApiResponse> responses = await Future.wait<ApiResponse>(
        <Future<ApiResponse>>[
          client.get(
            '/api/public/cms/content/headline_beranda',
            authenticated: false,
          ),
          client.get(
            '/api/public/cms/content/produk_unggulan',
            authenticated: false,
          ),
          client.get(
            '/api/public/cms/content/hero_banners',
            authenticated: false,
          ),
        ],
      );

      final ApiResponse headlineRes = responses[0];
      final ApiResponse featuredRes = responses[1];
      final ApiResponse bannersRes = responses[2];

      String? title;
      String? subtitle;
      String? description;

      if (headlineRes.isSuccess && headlineRes.body is Map) {
        final Object? data =
            (headlineRes.body as Map<Object?, Object?>)['data'];
        if (data is Map) {
          final String rawTitle = (data['judul'] ?? '').toString().trim();
          final String rawSub =
              (data['subJudul'] ?? data['sub_judul'] ?? '').toString().trim();
          final String rawDesc = (data['konten'] ?? '').toString().trim();
          if (rawTitle.isNotEmpty) title = rawTitle;
          if (rawSub.isNotEmpty) subtitle = rawSub;
          if (rawDesc.isNotEmpty) description = rawDesc;
        }
      }

      final List<int> featuredIds = <int>[];
      if (featuredRes.isSuccess && featuredRes.body is Map) {
        final Object? data =
            (featuredRes.body as Map<Object?, Object?>)['data'];
        if (data is Map) {
          final String raw = (data['konten'] ?? '').toString().trim();
          if (raw.isNotEmpty) {
            try {
              final Object? decoded = jsonDecode(raw);
              if (decoded is List) {
                for (final Object? item in decoded) {
                  final int? id = int.tryParse(item.toString());
                  if (id != null && id > 0) featuredIds.add(id);
                }
              }
            } catch (_) {
              for (final String part in raw.split(',')) {
                final int? id = int.tryParse(part.trim());
                if (id != null && id > 0) featuredIds.add(id);
              }
            }
          }
        }
      }

      final List<StorefrontBannerPhoto> customBanners =
          <StorefrontBannerPhoto>[];
      if (bannersRes.isSuccess && bannersRes.body is Map) {
        final Object? data = (bannersRes.body as Map<Object?, Object?>)['data'];
        if (data is Map) {
          final String raw = (data['konten'] ?? '').toString().trim();
          if (raw.isNotEmpty) {
            try {
              final Object? decoded = jsonDecode(raw);
              if (decoded is List) {
                for (final Object? item in decoded) {
                  if (item is! Map) continue;
                  if (item['aktif'] == false) continue;
                  final String rawUrl =
                      (item['imageUrl'] ?? '').toString().trim();
                  if (rawUrl.isEmpty) continue;
                  final String resolvedUrl = _resolvePublicMediaUrl(rawUrl);
                  final String id =
                      (item['id'] ?? 'banner_${customBanners.length}')
                          .toString();
                  final String bTitle = (item['judul'] ?? '').toString().trim();
                  final String bSub =
                      (item['subJudul'] ?? item['sub_judul'] ?? '')
                          .toString()
                          .trim();
                  final String bCta =
                      (item['ctaLabel'] ?? '').toString().trim();
                  customBanners.add(
                    StorefrontBannerPhoto(
                      id: id,
                      imageUrl: resolvedUrl,
                      title: bTitle.isEmpty ? null : bTitle,
                      subtitle: bSub.isEmpty ? null : bSub,
                      ctaLabel: bCta.isEmpty ? null : bCta,
                    ),
                  );
                  if (customBanners.length >= 8) break;
                }
              }
            } catch (_) {
              // Abaikan JSON hero_banners yang tidak valid
            }
          }
        }
      }

      if (title == null &&
          subtitle == null &&
          description == null &&
          featuredIds.isEmpty &&
          customBanners.isEmpty) {
        return null;
      }

      return StorefrontHeroBanner(
        title: title ?? 'Sajian Lezat & Frozen Food Higienis dari Dapur SOJU',
        subtitle: subtitle,
        description: description,
        featuredProductIds: featuredIds,
        customBanners: customBanners,
      );
    } catch (_) {
      return null;
    }
  }

  /// Usecase keranjang lokal/sinkronisasi.
  static GetCart getCart() => GetCart(_storefront);
  static SaveCart saveCart() => SaveCart(_storefront);

  static final CustomerOrderMockDataSource _customerOrderMockDataSource =
      CustomerOrderMockDataSource();

  static CustomerOrderRepository get _customerOrder {
    return _customerOrderRepository ??
        CustomerOrderRepositoryImpl(_customerOrderMockDataSource);
  }

  static final CustomerProfileMockDataSource _customerProfileMockDataSource =
      CustomerProfileMockDataSource();

  static CustomerProfileRepository get _customerProfile {
    return _customerProfileRepository ??
        CustomerProfileRepositoryImpl(_customerProfileMockDataSource);
  }

  /// Usecase checkout pesanan pelanggan `POST /api/customer/checkout`.
  static CheckoutCustomerOrder checkoutCustomerOrder() =>
      CheckoutCustomerOrder(_customerOrder);

  /// Usecase daftar riwayat pesanan pelanggan `GET /api/customer/pesanan`.
  static GetCustomerOrders getCustomerOrders() =>
      GetCustomerOrders(_customerOrder);

  /// Usecase detail pesanan pelanggan `GET /api/customer/pesanan/:id`.
  static GetCustomerOrderDetail getCustomerOrderDetail() =>
      GetCustomerOrderDetail(_customerOrder);

  /// Usecase sinkronisasi status pembayaran Midtrans `POST /api/customer/pesanan/:id/sync-payment`.
  static SyncCustomerOrderPayment syncCustomerOrderPayment() =>
      SyncCustomerOrderPayment(_customerOrder);

  /// Apakah `ApiClient` live sudah dikonfigurasi oleh `main.dart`.
  static bool get hasApiClient => _apiClient != null;

  /// Factory controller inbox notifikasi real-time (`/api/v1/notifications` atau `/api/customer/notifications`).
  static NotificationsController createNotificationsController({
    required bool isCustomer,
  }) {
    final ApiClient? client = _apiClient;
    return NotificationsController(
      dataSource: client == null ? null : NotificationRemoteDataSource(client),
      isCustomer: isCustomer,
    );
  }

  /// Usecase ambil profil pelanggan `GET /api/customer/profil`.
  static GetCustomerProfile getCustomerProfile() =>
      GetCustomerProfile(_customerProfile);

  /// Usecase perbarui profil pelanggan `PATCH /api/customer/profil`.
  static UpdateCustomerProfile updateCustomerProfile() =>
      UpdateCustomerProfile(_customerProfile);

  /// Usecase ganti password pelanggan `POST /api/customer/ubah-password`.
  static ChangeCustomerPassword changeCustomerPassword() =>
      ChangeCustomerPassword(_customerProfile);

  // --- Admin Operational Live Data Providers (TASK-026) ---

  static final AuditMockDataSource _auditMockDataSource = AuditMockDataSource();

  static AuditLogRepository get _auditLog {
    return _auditLogRepository ?? AuditRepositoryImpl(_auditMockDataSource);
  }

  /// Usecase daftar log audit `GET /api/v1/audit-log`.
  static GetAuditLogs getAuditLogs() => GetAuditLogs(_auditLog);

  /// Apakah repository dashboard sudah dikonfigurasi.
  static bool get hasDashboard => _dashboardRepository != null;

  static DashboardRepository get _dashboard {
    final DashboardRepository? repo = _dashboardRepository;
    if (repo == null) {
      throw StateError(
          'DataProviders.configure belum dipanggil untuk dashboard.');
    }
    return repo;
  }

  /// Usecase ringkasan dashboard `GET /api/v1/dashboard/*`.
  static GetDashboardSummary getDashboardSummary() =>
      GetDashboardSummary(_dashboard);

  /// Apakah repository transaksi operasional sudah dikonfigurasi.
  static bool get hasTransaction => _transactionRepository != null;

  static TransactionRepository get _transaction {
    final TransactionRepository? repo = _transactionRepository;
    if (repo == null) {
      throw StateError(
          'DataProviders.configure belum dipanggil untuk transaksi.');
    }
    return repo;
  }

  /// Usecase daftar transaksi operasional `GET /api/v1/transactions`.
  static GetTransactions getTransactions() => GetTransactions(_transaction);

  static final AdminOrderMockDataSource _adminOrderMockDataSource =
      AdminOrderMockDataSource();

  static AdminOrderRepository get _adminOrder {
    return _adminOrderRepository ??
        AdminOrderRepositoryImpl(_adminOrderMockDataSource);
  }

  /// Usecase pesanan admin `GET /api/v1/customer-orders`.
  static GetAdminOrders getAdminOrders() => GetAdminOrders(_adminOrder);

  /// Usecase pembaruan status pesanan admin `PATCH /api/v1/customer-orders/:id/status`.
  static UpdateAdminOrderStatus updateAdminOrderStatus() =>
      UpdateAdminOrderStatus(_adminOrder);

  /// Factory controller Admin Orders.
  static AdminOrdersController createAdminOrdersController() {
    return AdminOrdersController(
      getAdminOrders: getAdminOrders(),
      updateAdminOrderStatus: updateAdminOrderStatus(),
    );
  }

  /// Factory controller Dashboard Operasional.
  static DashboardController createDashboardController() {
    return DashboardController(
      getDashboardSummary: getDashboardSummary(),
    );
  }

  /// Factory controller Transaksi / Data Operasional.
  static TransactionsController createTransactionsController() {
    return TransactionsController(
      getTransactions: getTransactions(),
    );
  }

  /// Factory controller Log Audit.
  static AuditLogController createAuditLogController() {
    return AuditLogController(
      getAuditLogs: getAuditLogs(),
    );
  }

  // --- SUPER_ADMIN Multi-User Management Providers (TASK-027) ---

  static final AdminUsersMockDataSource _adminUsersMockDataSource =
      AdminUsersMockDataSource();

  static AdminUsersRepository get _adminUsers {
    return _adminUsersRepository ??
        AdminUsersRepositoryImpl(_adminUsersMockDataSource);
  }

  /// Usecase daftar akun admin `GET /api/v1/users`.
  static GetAdminUsers getAdminUsers() => GetAdminUsers(_adminUsers);

  /// Usecase pembuatan akun admin baru `POST /api/v1/users`.
  static CreateAdminUser createAdminUser() => CreateAdminUser(_adminUsers);

  /// Usecase pembaruan data akun admin `PATCH /api/v1/users/:id`.
  static UpdateAdminUser updateAdminUser() => UpdateAdminUser(_adminUsers);

  /// Usecase pembaruan status aktif akun admin `PATCH /api/v1/users/:id/status`.
  static UpdateAdminUserStatus updateAdminUserStatus() =>
      UpdateAdminUserStatus(_adminUsers);

  /// Usecase nonaktifkan akun admin secara lunak `DELETE /api/v1/users/:id`.
  static SoftDisableAdminUser softDisableAdminUser() =>
      SoftDisableAdminUser(_adminUsers);

  /// Usecase pemicuan email reset password `POST /api/v1/users/:id/reset-password`.
  static TriggerAdminUserPasswordReset triggerAdminUserPasswordReset() =>
      TriggerAdminUserPasswordReset(_adminUsers);

  /// Factory controller Manajemen Multi-User Admin (`SUPER_ADMIN` only).
  static AdminUsersController createAdminUsersController() {
    return AdminUsersController(
      getAdminUsers: getAdminUsers(),
      createAdminUser: createAdminUser(),
      updateAdminUser: updateAdminUser(),
      updateAdminUserStatus: updateAdminUserStatus(),
      softDisableAdminUser: softDisableAdminUser(),
      triggerPasswordReset: triggerAdminUserPasswordReset(),
    );
  }

  // --- Hybrid RAG AI Admin Providers (TASK-028) ---

  static const AiChatMockDataSource _aiChatMockDataSource =
      AiChatMockDataSource();

  static AiChatRepository get _aiChat {
    return _aiChatRepository ??
        const AiChatRepositoryImpl(_aiChatMockDataSource);
  }

  /// Usecase daftar riwayat percakapan AI `GET /api/v1/ai/conversations`.
  static GetAiConversations getAiConversations() => GetAiConversations(_aiChat);

  /// Usecase detail percakapan AI `GET /api/v1/ai/conversations/:id`.
  static GetAiConversationDetail getAiConversationDetail() =>
      GetAiConversationDetail(_aiChat);

  /// Usecase kirim pesan chat Hybrid RAG `POST /api/v1/ai/chat`.
  static SendAiChatMessage sendAiChatMessage() => SendAiChatMessage(_aiChat);

  /// Usecase konfirmasi draft transaksi `POST /api/v1/transactions`.
  static ConfirmAiDraftTransaction confirmAiDraftTransaction() =>
      ConfirmAiDraftTransaction(_aiChat);

  /// Usecase reindex basis pengetahuan AI `POST /api/v1/ai/reindex` (`SUPER_ADMIN`).
  static TriggerAiReindex triggerAiReindex() => TriggerAiReindex(_aiChat);

  /// Factory controller Hybrid RAG AI Admin.
  static AiChatController createAiChatController() {
    return AiChatController(
      getConversations: getAiConversations(),
      getConversationDetail: getAiConversationDetail(),
      sendChatMessage: sendAiChatMessage(),
      confirmDraftTransaction: confirmAiDraftTransaction(),
      triggerReindex: triggerAiReindex(),
    );
  }

  // --- SUPER_ADMIN CMS, Produk & CRM Providers ---

  static final AdminCmsMockDataSource _adminCmsMockDataSource =
      AdminCmsMockDataSource();

  static AdminCmsRepository get _adminCms {
    return _adminCmsRepository ??
        AdminCmsRepositoryImpl(_adminCmsMockDataSource);
  }

  static AdminCmsController createAdminCmsController() {
    return AdminCmsController(
      getCmsContents: GetCmsContents(_adminCms),
      saveCmsContent: SaveCmsContent(_adminCms),
      deleteCmsContent: DeleteCmsContent(_adminCms),
      getAdminProducts: GetAdminProducts(_adminCms),
      createAdminProduct: CreateAdminProduct(_adminCms),
      updateAdminProduct: UpdateAdminProduct(_adminCms),
      deleteAdminProduct: DeleteAdminProduct(_adminCms),
    );
  }

  static final AdminCrmMockDataSource _adminCrmMockDataSource =
      AdminCrmMockDataSource();

  static AdminCrmRepository get _adminCrm {
    return _adminCrmRepository ??
        AdminCrmRepositoryImpl(_adminCrmMockDataSource);
  }

  static AdminCrmController createAdminCrmController() {
    return AdminCrmController(
      getCustomerSummary: GetAdminCustomerSummary(_adminCrm),
      getCustomers: GetAdminCustomers(_adminCrm),
      updateCustomerStatus: UpdateAdminCustomerStatus(_adminCrm),
      getCampaigns: GetCrmCampaigns(_adminCrm),
      previewCampaignTarget: PreviewCrmCampaignTarget(_adminCrm),
      saveCampaign: SaveCrmCampaign(_adminCrm),
      deleteCampaign: DeleteCrmCampaign(_adminCrm),
    );
  }

  /// Menghapus konfigurasi auth, etalase, pesanan, dan admin repos (dipakai test).
  static void resetAuth() {
    _authRepository = null;
    _storefrontRepository = null;
    _customerOrderRepository = null;
    _customerProfileRepository = null;
    _dashboardRepository = null;
    _transactionRepository = null;
    _auditLogRepository = null;
    _adminOrderRepository = null;
    _adminUsersRepository = null;
    _adminCmsRepository = null;
    _adminCrmRepository = null;
    _aiChatRepository = null;
    _freeTableRepository = null;
    _profileRepository = null;
    _reportExportService = null;
    resetCartController();
  }

  /// Setter untuk testing repository admin secara eksplisit.
  static void setAdminRepositoriesForTest({
    DashboardRepository? dashboard,
    TransactionRepository? transaction,
    AuditLogRepository? audit,
    AdminOrderRepository? adminOrder,
    AdminUsersRepository? adminUsers,
    AdminCmsRepository? adminCms,
    AdminCrmRepository? adminCrm,
    AiChatRepository? aiChat,
  }) {
    if (dashboard != null) _dashboardRepository = dashboard;
    if (transaction != null) _transactionRepository = transaction;
    if (audit != null) _auditLogRepository = audit;
    if (adminOrder != null) _adminOrderRepository = adminOrder;
    if (adminUsers != null) _adminUsersRepository = adminUsers;
    if (adminCms != null) _adminCmsRepository = adminCms;
    if (adminCrm != null) _adminCrmRepository = adminCrm;
    if (aiChat != null) _aiChatRepository = aiChat;
  }

  static bool get hasAuth => _authRepository != null;

  static bool get hasReportExport => _reportExportService != null;

  static Future<void> exportTransactionsExcel(
    AnalyticsExportRequest request,
  ) async {
    final ReportExportService? service = _reportExportService;
    if (service == null) {
      throw StateError('Layanan ekspor Excel belum dikonfigurasi.');
    }
    await service.exportTransactionsExcel(request);
  }

  static AuthRepository get _auth {
    final AuthRepository? repository = _authRepository;
    if (repository == null) {
      throw StateError(
        'DataProviders.configure belum dipanggil untuk auth.',
      );
    }
    return repository;
  }

  /// Usecase login email/password lintas peran.
  static Login login() => Login(_auth);

  /// Usecase pendaftaran akun pelanggan.
  static Register register() => Register(_auth);

  /// Usecase permintaan tautan reset password.
  static RequestPasswordReset requestPasswordReset() =>
      RequestPasswordReset(_auth);

  /// Usecase pengaturan ulang password dengan token.
  static ResetPassword resetPassword() => ResetPassword(_auth);

  /// Usecase pemulihan sesi dari token dan peran tersimpan.
  static RestoreSession restoreSession() => RestoreSession(_auth);

  /// Usecase logout lokal.
  static Logout logout() => Logout(_auth);

  /// Mock profil dibagi antar-route saat belum dikonfigurasi remote (test).
  static final ProfileMockDataSource _profileDataSource =
      ProfileMockDataSource();

  static ProfileRepository get _profile {
    return _profileRepository ?? ProfileRepositoryImpl(_profileDataSource);
  }

  static const HelpMockDataSource _helpDataSource = HelpMockDataSource();

  /// Usecase pembuatan kategori Tabel Bebas / Jenis Transaksi.
  static CreateFreeTableCategory createFreeTableCategory() {
    final FreeTableRepository repo = _freeTableRepository ??
        const FreeTableRepositoryImpl(FreeTableMockDataSource());
    return CreateFreeTableCategory(repo);
  }

  /// Usecase penyusunan draft prototype chat penjualan (Phase A: mock).
  ///
  /// Tidak ada endpoint AI yang dipanggil. Saat kontrak backend tersedia,
  /// ganti datasource mock di sini tanpa mengubah UI atau controller.
  static ParseSalesChatRecap parseSalesChatRecap() {
    return const ParseSalesChatRecap(
      SalesChatRepositoryImpl(SalesChatMockDataSource()),
    );
  }

  /// Draft contoh untuk percakapan awal prototype.
  static SalesChatDraft salesChatSampleDraft() {
    return SalesChatMockDataSource.sampleDraft;
  }

  /// Usecase pengambilan profil akun.
  static GetProfile getProfile() => GetProfile(_profile);

  /// Usecase penyimpanan data profil.
  static UpdateProfile updateProfile() => UpdateProfile(_profile);

  /// Usecase penggantian foto profil.
  static UpdateProfilePhoto updateProfilePhoto() =>
      UpdateProfilePhoto(_profile);

  /// Usecase perubahan password.
  static ChangePassword changePassword() => ChangePassword(_profile);

  /// Usecase pengambilan preferensi notifikasi.
  static GetNotificationPreferences getNotificationPreferences() =>
      GetNotificationPreferences(_profile);

  /// Usecase penyimpanan preferensi notifikasi.
  static UpdateNotificationPreferences updateNotificationPreferences() =>
      UpdateNotificationPreferences(_profile);

  /// Use public CMS for production; use the mock only in unconfigured tests.
  static GetHelpTopics getHelpTopics() {
    final ApiClient? client = _apiClient;
    if (client != null) {
      return GetHelpTopics(
        HelpRepositoryImpl(HelpRemoteDataSource(client)),
      );
    }
    return const GetHelpTopics(HelpRepositoryImpl(_helpDataSource));
  }

  /// Detail article from the same public CMS document as the topic list.
  static GetHelpArticle getHelpArticle() {
    final ApiClient? client = _apiClient;
    if (client != null) {
      return GetHelpArticle(
        HelpRepositoryImpl(HelpRemoteDataSource(client)),
      );
    }
    return const GetHelpArticle(HelpRepositoryImpl(_helpDataSource));
  }

  /// Mencatat transaksi kas manual (Pemasukan / Pengeluaran) ke backend REST
  /// (`POST /api/v1/transactions`) lalu memicu refresh Dashboard & Analytics.
  ///
  /// Mengembalikan `null` jika berhasil, atau pesan galat jika gagal.
  static Future<String?> recordManualTransaction({
    required bool isExpense,
    required int nominal,
    required String category,
    required String paymentMethod,
    String note = '',
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      // Mode offline / isolated widget test
      notifyDataChanged();
      return null;
    }

    final String arah = isExpense ? 'PENGELUARAN' : 'PEMASUKAN';
    int? jenisTransaksiId;

    try {
      // 1. Cari JenisTransaksi yang cocok dengan kategori & arah
      final ApiResponse typesRes =
          await client.get('/api/v1/transaction-types');
      if (typesRes.isSuccess && typesRes.body is Map) {
        final Object? rawData =
            (typesRes.body as Map<Object?, Object?>)['data'];
        final List<Object?> items = rawData is List
            ? rawData
            : (rawData is Map && rawData['items'] is List
                ? rawData['items'] as List<Object?>
                : const <Object?>[]);
        int? fallbackSameArahId;
        for (final Object? item in items) {
          if (item is! Map) continue;
          final int? id = int.tryParse(item['id']?.toString() ?? '');
          if (id == null) continue;
          final String itemArah = (item['arah'] ?? '').toString().toUpperCase();
          final String itemName =
              (item['namaTransaksi'] ?? item['nama_transaksi'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
          if (itemArah == arah) {
            fallbackSameArahId ??= id;
            if (itemName == category.trim().toLowerCase()) {
              jenisTransaksiId = id;
              break;
            }
          }
        }

        // 2. Jika kategori belum ada di database, buat kategori baru otomatis
        if (jenisTransaksiId == null) {
          final String cleanCode =
              category.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
          final String prefix = cleanCode.length >= 3
              ? cleanCode.substring(0, 3)
              : (isExpense ? 'OUT' : 'IN');
          final String kode =
              '$prefix-${DateTime.now().millisecondsSinceEpoch % 100000}';
          final ApiResponse createTypeRes = await client.post(
            '/api/v1/transaction-types',
            body: <String, Object?>{
              'kode': kode,
              'nama_transaksi': category.trim(),
              'arah': arah,
              'jenis_akun': category.trim(),
            },
          );
          if (createTypeRes.isSuccess && createTypeRes.body is Map) {
            final Object? createdData =
                (createTypeRes.body as Map<Object?, Object?>)['data'];
            if (createdData is Map) {
              jenisTransaksiId =
                  int.tryParse(createdData['id']?.toString() ?? '');
            }
          }
          jenisTransaksiId ??= fallbackSameArahId;
        }
      }

      if (jenisTransaksiId == null) {
        return 'Kategori transaksi tidak ditemukan di server.';
      }

      // 3. Simpan transaksi ke POST /api/v1/transactions
      final DateTime now = DateTime.now();
      final String tanggal =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final String trimmedNote = note.trim();
      final String detail = trimmedNote.isNotEmpty
          ? '$category • $paymentMethod • $trimmedNote'
          : '$category • $paymentMethod';

      final ApiResponse txRes = await client.post(
        '/api/v1/transactions',
        body: <String, Object?>{
          'tanggal': tanggal,
          'jenis_transaksi_id': jenisTransaksiId,
          'detail': detail,
          'nominal': nominal,
        },
      );

      if (!txRes.isSuccess) {
        final Object? msg = txRes.body is Map
            ? (txRes.body as Map<Object?, Object?>)['message']
            : null;
        return msg is String && msg.isNotEmpty
            ? msg
            : 'Gagal menyimpan transaksi (${txRes.statusCode}).';
      }

      notifyDataChanged();
      return null;
    } catch (e) {
      return 'Gagal terhubung ke server: $e';
    }
  }

  /// Mengirim ulang email verifikasi akun pelanggan (`POST /api/customer/auth/kirim-ulang-verifikasi`).
  static Future<String> resendCustomerVerificationEmail(String email) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return 'Tautan verifikasi baru telah dikirim ke email kamu.';
    }
    final ApiResponse response = await client.post(
      '/api/customer/auth/kirim-ulang-verifikasi',
      authenticated: false,
      body: <String, Object?>{
        'email': email.trim(),
        'clientSource': 'mobile',
      },
    );
    final Object? rawBody = response.body;
    final String? serverMsg = rawBody is Map && rawBody['message'] is String
        ? (rawBody['message'] as String).trim()
        : null;
    if (!response.isSuccess) {
      throw Exception(
        (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Gagal mengirim ulang email verifikasi (${response.statusCode}).',
      );
    }
    return (serverMsg != null && serverMsg.isNotEmpty)
        ? serverMsg
        : 'Tautan verifikasi baru telah dikirim ke email kamu.';
  }

  /// Memuat daftar produk beserta varian & stok untuk Kasir POS MDI Mobile.
  static Future<List<Map<String, Object?>>> fetchPosProductsRaw() async {
    final ApiClient? client = _apiClient;
    if (client == null) return const <Map<String, Object?>>[];
    final ApiResponse response =
        await client.get('/api/v1/products?aktif=true');
    final Object? body = response.body;
    if (!response.isSuccess || body is! Map || body['data'] is! List) {
      return const <Map<String, Object?>>[];
    }
    return (body['data'] as List<Object?>)
        .whereType<Map<Object?, Object?>>()
        .map((Map<Object?, Object?> m) => m.map((k, v) => MapEntry('$k', v)))
        .toList(growable: false);
  }

  /// Menyimpan pesanan kasir Hold Bill (`POST /api/v1/pos/orders`).
  static Future<String> submitPosOrder({
    required String namaPelanggan,
    required String kanal,
    required String metodeBayar,
    required String voucherKode,
    required bool isMember,
    required List<Map<String, Object?>> items,
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return 'Transaksi kasir tersimpan (mode pratinjau).';
    }
    final ApiResponse response = await client.post(
      '/api/v1/pos/orders',
      body: <String, Object?>{
        'namaPelanggan': namaPelanggan,
        'kanal': kanal,
        'metodeBayar': metodeBayar,
        if (voucherKode.isNotEmpty) 'voucherKode': voucherKode,
        'isMember': isMember,
        'items': items,
      },
    );
    final Object? body = response.body;
    if (!response.isSuccess) {
      final String? errMsg = body is Map && body['message'] is String
          ? body['message'] as String
          : null;
      throw Exception(errMsg ??
          'Gagal menyimpan transaksi kasir (${response.statusCode}).');
    }
    notifyDataChanged();
    if (body is Map && body['data'] is Map) {
      final Map<Object?, Object?> data = body['data'] as Map<Object?, Object?>;
      final Object? trx = data['transaksi'];
      final String kode =
          trx is Map && trx['kode'] is String ? trx['kode'] as String : 'INV';
      return 'Transaksi $kode berhasil dicatat & stok diperbarui.';
    }
    return 'Transaksi kasir berhasil dicatat.';
  }

  /// Pratinjau rincian promo otomatis & voucher toko (`POST /api/customer/checkout/preview`).
  static Future<CustomerCheckoutPricingPreview?> previewCustomerCheckout({
    required List<CartItem> items,
    String? voucherCode,
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null || items.isEmpty) return null;
    try {
      final String cleanVoucher = (voucherCode ?? '').trim().toUpperCase();
      final ApiResponse response = await client.post(
        '/api/customer/checkout/preview',
        body: <String, Object?>{
          if (cleanVoucher.isNotEmpty) 'voucherKode': cleanVoucher,
          'items': items
              .map(
                (CartItem item) => <String, Object?>{
                  'productId': item.productId,
                  'varian': item.variant,
                  'jumlah': item.quantity,
                  'catatan': item.note,
                },
              )
              .toList(growable: false),
        },
      );
      final Object? body = response.body;
      if (!response.isSuccess || body is! Map) return null;
      return parseCustomerCheckoutPricingPreview(body['data']);
    } catch (_) {
      return null;
    }
  }

  // =========================================================================
  // CRM v3.1: CATATAN/TAG, BROADCAST KAMPANYE, & ANTREAN WHATSAPP 1-KLIK
  // =========================================================================

  /// Memuat daftar aktivitas kas live untuk halaman "Lihat Semua" dari Beranda
  /// (`GET /api/v1/transactions?limit=50`) sehingga tidak memakai data sample statis.
  static Future<List<ActivityData>> fetchLiveActivities() async {
    final ApiClient? client = _apiClient;
    if (client == null) return const <ActivityData>[];
    final ApiResponse res = await client.get(
      '/api/v1/transactions',
      queryParameters: const <String, String>{'limit': '50'},
    );
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map) {
      throw Exception('Gagal memuat riwayat aktivitas');
    }
    final Object? data = body['data'];
    final List<Object?> rawList = data is List
        ? data
        : (data is Map && data['data'] is List
            ? data['data'] as List<Object?>
            : (data is Map && data['transactions'] is List
                ? data['transactions'] as List<Object?>
                : const <Object?>[]));
    final List<ActivityData> items = <ActivityData>[];
    for (final Object? entry in rawList) {
      if (entry is! Map) continue;
      final Object? jt = entry['jenisTransaksi'];
      final String arah = (jt is Map ? jt['arah'] : entry['arah'])
              ?.toString()
              .toUpperCase() ??
          'PEMASUKAN';
      final bool isExpense = arah == 'PENGELUARAN';
      final String nama =
          (entry['detail']?.toString().trim().isNotEmpty == true
                  ? entry['detail'].toString().trim()
                  : entry['namaTransaksi']?.toString().trim()) ??
              'Transaksi SOJU';
      final String jenisLabel =
          entry['namaTransaksi']?.toString().trim() ?? 'Transaksi';
      final String kas = entry['jenisKas']?.toString().trim() ?? 'Kas';
      final int nominal =
          num.tryParse('${entry['nominal'] ?? 0}')?.round() ?? 0;
      final String formattedNominal = nominal.toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]}.',
          );
      final DateTime? tgl = entry['tanggal'] != null
          ? DateTime.tryParse(entry['tanggal'].toString())?.toLocal()
          : (entry['dibuatPada'] != null
              ? DateTime.tryParse(entry['dibuatPada'].toString())?.toLocal()
              : null);
      final String waktuText = tgl != null
          ? '${tgl.day.toString().padLeft(2, '0')}/${tgl.month.toString().padLeft(2, '0')}/${tgl.year} ${tgl.hour.toString().padLeft(2, '0')}.${tgl.minute.toString().padLeft(2, '0')} WIB'
          : (entry['kode']?.toString() ?? '-');
      items.add(
        ActivityData(
          name: nama,
          variant: '$jenisLabel • $kas',
          sku: waktuText,
          pack: '${isExpense ? '-' : '+'}Rp $formattedNominal',
          badge: isExpense ? 'Pengeluaran' : 'Pemasukan',
          imageAsset: '',
          description: nama,
          timestamp: tgl,
        ),
      );
    }

    try {
      final ApiResponse auditRes = await client.get(
        '/api/v1/dashboard/aktivitas-terbaru',
        queryParameters: const <String, String>{'limit': '30'},
      );
      final Object? auditBody = auditRes.body;
      final Object? auditData = auditBody is Map ? auditBody['data'] : null;
      if (auditRes.isSuccess && auditData is List) {
        for (final Object? rawEntry in auditData) {
          if (rawEntry is! Map) continue;
          final String aksi =
              (rawEntry['aksi'] ?? 'AUDIT').toString().trim().toUpperCase();
          final String modul =
              (rawEntry['modul'] ?? 'SISTEM').toString().trim().toUpperCase();
          final String detail =
              (rawEntry['detail'] ?? '').toString().trim();
          final DateTime? waktu = rawEntry['waktu'] != null
              ? DateTime.tryParse(rawEntry['waktu'].toString())?.toLocal()
              : null;
          final Object? pengguna = rawEntry['pengguna'];
          final String? actorName = pengguna is Map
              ? pengguna['nama']?.toString().trim()
              : null;
          final String rawRole = pengguna is Map
              ? (pengguna['peran'] ?? '').toString().trim().toUpperCase()
              : '';
          final String? actorRole = rawRole == 'SUPER_ADMIN'
              ? 'Super Admin'
              : (rawRole == 'ADMIN' ? 'Admin' : null);

          final String badge = switch (aksi) {
            'TAMBAH' || 'CREATE' => 'Tambah',
            'UBAH' || 'UPDATE' || 'EDIT' => 'Ubah',
            'HAPUS' || 'DELETE' => 'Hapus',
            _ => 'Audit',
          };
          final String waktuText = waktu != null
              ? '${waktu.day.toString().padLeft(2, '0')}/${waktu.month.toString().padLeft(2, '0')}/${waktu.year} ${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')} WIB'
              : '-';
          final String title =
              detail.isNotEmpty ? detail : '$badge $modul';
          items.add(
            ActivityData(
              name: title,
              variant: 'Audit & Stok • $modul',
              sku: waktuText,
              pack: badge,
              badge: badge,
              imageAsset: '',
              isAudit: true,
              actorName: actorName,
              actorRole: actorRole,
              module: modul,
              description: detail.isNotEmpty ? detail : title,
              timestamp: waktu,
            ),
          );
        }
      }
    } catch (_) {
      // Tetap kembalikan data transaksi kas bila endpoint audit gagal.
    }

    items.sort((ActivityData a, ActivityData b) {
      final DateTime? ta = a.timestamp;
      final DateTime? tb = b.timestamp;
      if (ta == null && tb == null) return 0;
      if (ta == null) return 1;
      if (tb == null) return -1;
      return tb.compareTo(ta);
    });
    return items;
  }

  /// Client HTTP aktif untuk fitur pendataan & utilitas live (null saat mode isolated test).
  static ApiClient? get apiClient => _apiClient;

  /// Fallback khusus `SUPER_ADMIN`: menandai pesanan Midtrans `PENDING` lunas manual
  /// (`POST /api/v1/customer-orders/:id/mark-paid-manual`).
  static Future<String?> markOrderPaidManual({
    required int orderId,
    String? note,
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return 'Koneksi server belum siap.';
    }
    try {
      final String cleanNote = (note ?? '').trim();
      final ApiResponse res = await client.post(
        '/api/v1/customer-orders/$orderId/mark-paid-manual',
        body: <String, Object?>{
          if (cleanNote.isNotEmpty) 'catatan': cleanNote,
        },
      );
      if (!res.isSuccess) {
        final Object? msg = res.body is Map
            ? (res.body as Map<Object?, Object?>)['message']
            : null;
        return msg is String && msg.isNotEmpty
            ? msg
            : 'Gagal menandai pelunasan manual.';
      }
      return null;
    } catch (_) {
      return 'Tidak dapat terhubung ke server untuk pelunasan manual.';
    }
  }

  /// Menyimpan catatan internal, tag CRM, & izin promo pelanggan (`PATCH /api/v1/customers/:id/crm`).
  static Future<String?> updateCustomerCrm({
    required int customerId,
    required String catatanCrm,
    required List<String> tags,
    bool? promosiDiizinkan,
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return null;
    }
    try {
      final ApiResponse res = await client.patch(
        '/api/v1/customers/$customerId/crm',
        body: <String, Object?>{
          'catatanCrm': catatanCrm.trim(),
          'tags': tags,
          if (promosiDiizinkan != null) 'promosiDiizinkan': promosiDiizinkan,
        },
      );
      if (!res.isSuccess) {
        final Object? msg = res.body is Map
            ? (res.body as Map<Object?, Object?>)['message']
            : null;
        return msg is String && msg.isNotEmpty
            ? msg
            : 'Gagal menyimpan catatan CRM (${res.statusCode}).';
      }
      return null;
    } catch (e) {
      return 'Gagal terhubung ke server: $e';
    }
  }

  /// Mengambil antrean kirim WhatsApp 1-klik terpersonalisasi (`GET /api/v1/customer-campaigns/:id/whatsapp-queue`).
  static Future<List<CrmWhatsappQueueItem>> fetchCampaignWhatsappQueue(
    int campaignId,
  ) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return const <CrmWhatsappQueueItem>[
        CrmWhatsappQueueItem(
          pelangganId: 1,
          nama: 'Siti Rahma',
          noTelepon: '081234567890',
          menuFavorit: 'Sosis Solo Ayam',
          message:
              'Halo Siti Rahma, nikmati potongan khusus untuk menu Sosis Solo Ayam akhir pekan ini.',
          waUrl:
              'https://wa.me/6281234567890?text=Halo%20Siti%20Rahma%2C%20nikmati%20potongan%20khusus%20SOJU%20FnB!',
        ),
      ];
    }
    final ApiResponse res = await client.get(
      '/api/v1/customer-campaigns/$campaignId/whatsapp-queue',
    );
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map) {
      return const <CrmWhatsappQueueItem>[];
    }
    final Object? data = body['data'];
    final List<Object?> queue = data is Map && data['queue'] is List
        ? data['queue'] as List<Object?>
        : const <Object?>[];
    return queue
        .whereType<Map<Object?, Object?>>()
        .map((Map<Object?, Object?> m) {
          return CrmWhatsappQueueItem(
            pelangganId: int.tryParse('${m['pelangganId'] ?? 0}') ?? 0,
            nama: m['nama']?.toString() ?? 'Pelanggan',
            noTelepon: m['noTelepon']?.toString() ?? '',
            menuFavorit: m['menuFavorit']?.toString(),
            message: m['message']?.toString() ?? '',
            waUrl: m['waUrl']?.toString() ?? '',
          );
        })
        .where((CrmWhatsappQueueItem item) => item.waUrl.isNotEmpty)
        .toList(growable: false);
  }

  /// Mengirim email uji coba kampanye ke akun Super Admin (`POST /api/v1/customer-campaigns/:id/test-send`).
  static Future<String> testSendCampaign(int campaignId) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return 'Email uji coba kampanye berhasil disimulasikan ke email Super Admin.';
    }
    final ApiResponse res = await client.post(
      '/api/v1/customer-campaigns/$campaignId/test-send',
      body: const <String, Object?>{},
    );
    final Object? body = res.body;
    final String? msg = body is Map && body['message'] is String
        ? body['message'] as String
        : null;
    if (!res.isSuccess) {
      throw Exception(
          msg ?? 'Gagal mengirim email uji coba (${res.statusCode}).');
    }
    return msg ?? 'Email uji coba berhasil dikirim.';
  }

  /// Mengeksekusi broadcast kampanye nyata (`POST /api/v1/customer-campaigns/:id/send`).
  static Future<String> dispatchCampaign(int campaignId) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return 'Broadcast kampanye berhasil disimulasikan (1/1 pelanggan terkirim).';
    }
    final ApiResponse res = await client.post(
      '/api/v1/customer-campaigns/$campaignId/send',
      body: const <String, Object?>{},
    );
    final Object? body = res.body;
    final String? msg = body is Map && body['message'] is String
        ? body['message'] as String
        : null;
    if (!res.isSuccess) {
      throw Exception(msg ?? 'Gagal mengirim broadcast (${res.statusCode}).');
    }
    return msg ?? 'Broadcast kampanye selesai dikirim.';
  }

  /// Memuat log pengiriman kampanye (`GET /api/v1/customer-campaigns/:id/logs`).
  static Future<List<CrmCampaignLogItem>> fetchCampaignLogs(
      int campaignId) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return const <CrmCampaignLogItem>[
        CrmCampaignLogItem(
          id: 1,
          pelangganNama: 'Siti Rahma',
          pelangganEmail: 'siti@example.com',
          channel: 'EMAIL',
          status: 'TERKIRIM',
        ),
      ];
    }
    final ApiResponse res = await client.get(
      '/api/v1/customer-campaigns/$campaignId/logs',
    );
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map) return const <CrmCampaignLogItem>[];
    final Object? data = body['data'];
    final List<Object?> logs = data is Map && data['logs'] is List
        ? data['logs'] as List<Object?>
        : const <Object?>[];
    return logs
        .whereType<Map<Object?, Object?>>()
        .map((Map<Object?, Object?> m) {
      final Object? pelObj = m['pelanggan'];
      final Map<Object?, Object?> pel =
          pelObj is Map<Object?, Object?> ? pelObj : const <Object?, Object?>{};
      return CrmCampaignLogItem(
        id: int.tryParse('${m['id'] ?? 0}') ?? 0,
        pelangganNama: pel['nama']?.toString() ?? 'Pelanggan',
        pelangganEmail: pel['email']?.toString() ?? '',
        channel: m['channel']?.toString() ?? 'EMAIL',
        status: m['status']?.toString() ?? 'TERKIRIM',
        detailError: m['detailError']?.toString(),
      );
    }).toList(growable: false);
  }

  // =========================================================================
  // PUSAT PROMO ADMIN & KELOLA PENGETAHUAN / PERSONA AI (v3.1)
  // =========================================================================

  static AdminPromoRemoteDataSource createAdminPromoDataSource() {
    return AdminPromoRemoteDataSource(_apiClient);
  }

  static Future<List<Map<String, Object?>>> fetchAiDocuments() async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return const <Map<String, Object?>>[
        <String, Object?>{
          'id': 1,
          'title': 'SOP Pengemasan Frozen Food SOJU',
          'sourceType': 'SOP',
        },
      ];
    }
    final ApiResponse res = await client.get('/api/v1/ai/documents');
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map) return const <Map<String, Object?>>[];
    final Object? data = body['data'];
    if (data is List) {
      return data
          .whereType<Map<Object?, Object?>>()
          .map(
            (Map<Object?, Object?> m) => <String, Object?>{
              for (final MapEntry<Object?, Object?> e in m.entries)
                e.key.toString(): e.value,
            },
          )
          .toList(growable: false);
    }
    return const <Map<String, Object?>>[];
  }

  static Future<void> createAiDocument({
    required String title,
    required String content,
    String sourceType = 'SOP',
    String roleScope = 'ALL_ADMIN',
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) return;
    final ApiResponse res = await client.post(
      '/api/v1/ai/documents',
      body: <String, Object?>{
        'title': title,
        'content': content,
        'sourceType': sourceType,
        'roleScope': roleScope,
      },
    );
    if (!res.isSuccess) {
      final Object? b = res.body;
      final String? msg =
          b is Map && b['message'] is String ? b['message'] as String : null;
      throw Exception(
          msg ?? 'Gagal menambahkan dokumen AI (${res.statusCode}).');
    }
  }

  static Future<void> deleteAiDocument(int id) async {
    final ApiClient? client = _apiClient;
    if (client == null) return;
    final ApiResponse res = await client.delete('/api/v1/ai/documents/$id');
    if (!res.isSuccess) {
      final Object? b = res.body;
      final String? msg =
          b is Map && b['message'] is String ? b['message'] as String : null;
      throw Exception(msg ?? 'Gagal menghapus dokumen AI (${res.statusCode}).');
    }
  }

  static Future<Map<String, Object?>> fetchAiPersonaConfig() async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return const <String, Object?>{
        'tone': 'ramah_profesional',
        'customInstructions': '',
      };
    }
    final ApiResponse res = await client.get('/api/v1/ai/config');
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map || body['data'] is! Map) {
      return const <String, Object?>{
        'tone': 'ramah_profesional',
        'customInstructions': '',
      };
    }
    final Map<Object?, Object?> data = body['data'] as Map<Object?, Object?>;
    return <String, Object?>{
      for (final MapEntry<Object?, Object?> e in data.entries)
        e.key.toString(): e.value,
    };
  }

  static Future<void> saveAiPersonaConfig({
    required String tone,
    required String customInstructions,
  }) async {
    final ApiClient? client = _apiClient;
    if (client == null) return;
    final ApiResponse res = await client.put(
      '/api/v1/ai/config',
      body: <String, Object?>{
        'tone': tone,
        'customInstructions': customInstructions,
      },
    );
    if (!res.isSuccess) {
      final Object? b = res.body;
      final String? msg =
          b is Map && b['message'] is String ? b['message'] as String : null;
      throw Exception(msg ?? 'Gagal menyimpan persona AI (${res.statusCode}).');
    }
  }
}
