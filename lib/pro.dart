import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'repo.dart';

/// ID produk di Google Play Console:
/// - langganan `kasmasjid_pro` dengan base plan bulanan (P1M) dan tahunan (P1Y),
///   masing-masing boleh diberi penawaran uji coba gratis 7 hari;
/// - produk sekali beli `kasmasjid_pro_selamanya`.
const idLangganan = 'kasmasjid_pro';
const idSelamanya = 'kasmasjid_pro_selamanya';

enum Paket { bulanan, tahunan, selamanya }

class Penawaran {
  final Paket paket;
  final ProductDetails produk;
  final String harga;
  final bool ujiCoba;
  Penawaran(this.paket, this.produk, this.harga, this.ujiCoba);
}

class Pro extends ChangeNotifier {
  Pro._();
  static final i = Pro._();

  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _aliran;

  bool get aktif => Repo.i.pref.getBool('pro') ?? false;
  String get jenis => Repo.i.pref.getString('pro_jenis') ?? '';

  final Map<Paket, Penawaran> penawaran = {};
  bool memuat = false;
  String? galat;
  String? info;

  Future<void> _set(bool aktif, [String jenis = '']) async {
    await Repo.i.pref.setBool('pro', aktif);
    await Repo.i.pref.setString('pro_jenis', aktif ? jenis : '');
    notifyListeners();
  }

  /// Hanya untuk build debug: mencoba fitur Pro tanpa Google Play.
  Future<void> ujiDebug(bool v) async {
    if (kDebugMode) await _set(v, 'debug');
  }

  /// Kode akses untuk tim review Google Play. Hanya hash-nya yang disimpan di kode
  /// sumber; kode aslinya diberikan lewat Play Console > Sign in details.
  static const _hashKodeAkses = 'a9ded215fae6172f2db76f2b6cf4bd748d6fe18fd2aee1be51386960473e56b7';

  Future<bool> pakaiKode(String kode) async {
    final k = kode.trim().toUpperCase();
    if (sha256.convert(utf8.encode('kasmasjid:$k')).toString() != _hashKodeAkses) return false;
    await _set(true, 'kode');
    info = 'Kode diterima. Kas Masjid Pro aktif.';
    notifyListeners();
    return true;
  }

  Future<void> mulai() async {
    _aliran ??= _iap.purchaseStream.listen(_saatPembelian, onError: (_) {});
    unawaited(periksa());
  }

  /// Mencocokkan status Pro dengan pembelian aktif di Google Play.
  /// Bila Play tidak bisa dihubungi (offline), status terakhir dipertahankan.
  Future<void> periksa() async {
    try {
      if (!await _iap.isAvailable()) return;
      final tambahan = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final r = await tambahan.queryPastPurchases();
      if (r.error != null) return;
      PurchaseDetails? milik;
      for (final p in r.pastPurchases) {
        if ((p.productID == idSelamanya || p.productID == idLangganan) && p.status == PurchaseStatus.purchased) {
          if (milik == null || p.productID == idSelamanya) milik = p;
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        }
      }
      if (milik != null) {
        await _set(true, milik.productID == idSelamanya ? 'selamanya' : 'langganan');
      } else if (aktif && jenis != 'debug' && jenis != 'kode') {
        await _set(false); // langganan berakhir atau dibatalkan
      }
    } catch (_) {}
  }

  Future<void> muatPenawaran() async {
    if (memuat) return;
    memuat = true;
    galat = null;
    notifyListeners();
    try {
      if (!await _iap.isAvailable()) {
        galat = 'Google Play tidak tersedia di perangkat ini.';
        return;
      }
      final r = await _iap.queryProductDetails({idLangganan, idSelamanya});
      penawaran.clear();
      for (final p in r.productDetails) {
        if (p.id == idSelamanya) {
          penawaran[Paket.selamanya] = Penawaran(Paket.selamanya, p, p.price, false);
          continue;
        }
        if (p is! GooglePlayProductDetails) continue;
        final idx = p.subscriptionIndex;
        final daftar = p.productDetails.subscriptionOfferDetails;
        if (idx == null || daftar == null || idx >= daftar.length) continue;
        final o = daftar[idx];
        if (o.pricingPhases.isEmpty) continue;
        final akhir = o.pricingPhases.last;
        final paket = switch (akhir.billingPeriod) {
          'P1M' => Paket.bulanan,
          'P1Y' => Paket.tahunan,
          _ => null,
        };
        if (paket == null) continue;
        final gratis = o.pricingPhases.any((f) => f.priceAmountMicros == 0);
        final lama = penawaran[paket];
        // Utamakan penawaran uji coba gratis bila pengguna masih berhak.
        if (lama == null || (gratis && !lama.ujiCoba)) {
          penawaran[paket] = Penawaran(paket, p, akhir.formattedPrice, gratis);
        }
      }
      if (penawaran.isEmpty) {
        galat = 'Paket belum tersedia. Pastikan aplikasi dipasang dari Google Play.';
      }
    } catch (e) {
      galat = 'Gagal memuat harga. Periksa koneksi internet.';
    } finally {
      memuat = false;
      notifyListeners();
    }
  }

  Future<void> beli(Paket paket) async {
    final o = penawaran[paket];
    if (o == null) return;
    galat = null;
    info = null;
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: o.produk));
    } catch (_) {
      galat = 'Pembayaran belum bisa dimulai. Coba lagi sebentar lagi.';
      notifyListeners();
    }
  }

  Future<void> pulihkan() async {
    info = null;
    galat = null;
    await periksa();
    info = aktif ? 'Pembelian ditemukan. Pro aktif.' : 'Tidak ada pembelian aktif di akun Google ini.';
    notifyListeners();
  }

  Future<void> _saatPembelian(List<PurchaseDetails> daftar) async {
    for (final p in daftar) {
      if (p.productID != idLangganan && p.productID != idSelamanya) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          info = 'Pembayaran sedang diproses Google Play.';
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _set(true, p.productID == idSelamanya ? 'selamanya' : 'langganan');
          info = 'Terima kasih! Kas Masjid Pro sudah aktif.';
        case PurchaseStatus.error:
          galat = 'Pembayaran gagal${p.error?.message != null ? ': ${p.error!.message}' : ''}.';
        case PurchaseStatus.canceled:
          break;
      }
      if (p.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(p);
        } catch (_) {}
      }
    }
    notifyListeners();
  }
}
