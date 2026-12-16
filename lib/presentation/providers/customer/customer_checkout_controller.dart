// lib/presentation/providers/customer/customer_checkout_controller.dart
//
// Controller alur checkout pelanggan SOJU (TASK-025 + Tahap 3 Promo & Voucher).

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/common/result.dart';
import '../../../core/errors/app_failure.dart';
import '../../../domain/entities/customer_order_entity.dart';
import '../../../domain/entities/storefront_entity.dart';
import '../../../domain/usecases/customer_order_usecases.dart';
import '../storefront/customer_cart_controller.dart';

typedef CustomerCheckoutPreviewLoader
    = Future<CustomerCheckoutPricingPreview?> Function({
  required List<CartItem> items,
  String? voucherCode,
});

class CustomerCheckoutController extends ChangeNotifier {
  CustomerCheckoutController({
    required CheckoutCustomerOrder checkoutOrder,
    CustomerCheckoutPreviewLoader? previewCheckout,
    String initialAddress = '',
  })  : _checkoutOrder = checkoutOrder,
        _previewCheckout = previewCheckout,
        _deliveryAddress = initialAddress;

  final CheckoutCustomerOrder _checkoutOrder;
  final CustomerCheckoutPreviewLoader? _previewCheckout;

  bool _isLoading = false;
  bool _isPreviewLoading = false;
  bool _requiresLogin = false;
  String? _errorMessage;
  CustomerOrder? _order;
  String _deliveryAddress;
  String? _addressError;
  String _voucherCode = '';
  CustomerCheckoutPricingPreview? _pricingPreview;
  String? _pendingIdempotencyKey;

  bool get isLoading => _isLoading;
  bool get isPreviewLoading => _isPreviewLoading;
  bool get requiresLogin => _requiresLogin;
  String? get errorMessage => _errorMessage;
  CustomerOrder? get order => _order;
  String get deliveryAddress => _deliveryAddress;
  String? get addressError => _addressError;
  String get voucherCode => _voucherCode;
  CustomerCheckoutPricingPreview? get pricingPreview => _pricingPreview;

  void setDeliveryAddress(String address) {
    _deliveryAddress = address;
    _pendingIdempotencyKey = null;
    if (_addressError != null && address.trim().isNotEmpty) {
      _addressError = null;
    }
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null || _addressError != null) {
      _errorMessage = null;
      _addressError = null;
      notifyListeners();
    }
  }

  Future<void> loadPricingPreview({
    required List<CartItem> items,
    String? voucherCodeOverride,
  }) async {
    final CustomerCheckoutPreviewLoader? loader = _previewCheckout;
    if (voucherCodeOverride != null) {
      _voucherCode = voucherCodeOverride.trim().toUpperCase();
    }
    if (loader == null || items.isEmpty) {
      notifyListeners();
      return;
    }

    _isPreviewLoading = true;
    notifyListeners();

    try {
      final CustomerCheckoutPricingPreview? result = await loader(
        items: items,
        voucherCode: _voucherCode.isEmpty ? null : _voucherCode,
      );
      _pricingPreview = result;
    } finally {
      _isPreviewLoading = false;
      notifyListeners();
    }
  }

  Future<void> applyVoucher(
    String rawCode, {
    required List<CartItem> items,
  }) async {
    final String clean = rawCode.trim().toUpperCase();
    _voucherCode = clean;
    _pendingIdempotencyKey = null;
    _errorMessage = null;
    await loadPricingPreview(items: items, voucherCodeOverride: clean);
  }

  Future<void> clearVoucher({required List<CartItem> items}) async {
    _voucherCode = '';
    _pendingIdempotencyKey = null;
    _errorMessage = null;
    await loadPricingPreview(items: items, voucherCodeOverride: '');
  }

  /// Mengirim checkout ke backend, mengosongkan keranjang tersinkronisasi,
  /// dan menghasilkan entity pesanan baru.
  Future<bool> submitCheckout({
    required CustomerCartController cartController,
    String? addressOverride,
  }) async {
    final String addressToUse = (addressOverride ?? _deliveryAddress).trim();
    if (addressToUse.isEmpty) {
      _addressError = 'Alamat pengiriman wajib diisi';
      notifyListeners();
      return false;
    }

    _deliveryAddress = addressToUse;
    _isLoading = true;
    _requiresLogin = false;
    _errorMessage = null;
    _addressError = null;
    notifyListeners();

    final String? effectiveVoucher = _pricingPreview?.appliedVoucherCode ??
        (_voucherCode.isNotEmpty &&
                _pricingPreview?.voucherRejectionReason == null
            ? _voucherCode
            : null);

    _pendingIdempotencyKey ??=
        'mob-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999999)}';

    final Result<CustomerOrder> result = await _checkoutOrder(
      address: addressToUse,
      voucherCode: effectiveVoucher,
      idempotencyKey: _pendingIdempotencyKey,
    );

    _isLoading = false;
    if (result.isSuccess && result.valueOrNull != null) {
      _order = result.valueOrNull;
      _pendingIdempotencyKey = null;
      // Backend telah mengosongkan keranjang di database; kosongkan keranjang lokal/badge.
      cartController.reset();
      notifyListeners();
      return true;
    }

    final AppFailure? failure = result.failureOrNull;
    _requiresLogin = failure is UnauthorizedFailure;
    _errorMessage = failure?.message ??
        'Gagal membuat pesanan. Silakan periksa kembali keranjang Anda.';
    notifyListeners();
    return false;
  }

  void reset() {
    _isLoading = false;
    _isPreviewLoading = false;
    _requiresLogin = false;
    _errorMessage = null;
    _order = null;
    _addressError = null;
    _voucherCode = '';
    _pricingPreview = null;
    _pendingIdempotencyKey = null;
    notifyListeners();
  }
}
