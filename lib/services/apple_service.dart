import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/apple_product_model.dart';

class AppleService {
  // =========================================================
  // 🔹 Konfigurasi Dasar
  // =========================================================
  static final String baseUrl = '${dotenv.env['SUPABASE_URL']}/rest/v1';
  static final String apiKey = dotenv.env['SUPABASE_ANON_KEY']!;
  static const String tableName = 'apple_products';
  static const String rentalTable = 'rentals';

  // =========================================================
  // 🔹 Header JSON (otomatis pakai accessToken user jika login)
  // =========================================================
  static Map<String, String> _headersJson({String? accessToken}) => {
        'apikey': apiKey,
        'Authorization': 'Bearer ${accessToken ?? apiKey}', 
        'Content-Type': 'application/json',
      };

  // =========================================================
  // 🔹 Ambil Semua Produk Apple
  // =========================================================
  static Future<List<AppleProduct>> fetchAppleProducts() async {
    final uri = Uri.parse('$baseUrl/$tableName?select=*');
    print('📡 [fetchAppleProducts] GET $uri');

    final response = await http.get(uri, headers: _headersJson());
    print('📥 [fetchAppleProducts] Response: ${response.statusCode}');

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((e) => AppleProduct.fromJson(e)).toList();
    } else {
      throw Exception('Gagal mengambil produk: ${response.body}');
    }
  }

  // =========================================================
  // 🔹 Ambil 1 Produk Berdasarkan ID (Untuk Halaman Detail)
  // =========================================================
  static Future<AppleProduct> getProductById(int id) async {
    final uri = Uri.parse('$baseUrl/$tableName?select=*&id=eq.$id');
    print('📡 [getProductById] GET $uri');

    final response = await http.get(uri, headers: _headersJson());
    print('📥 [getProductById] Response: ${response.statusCode}');

    if (response.statusCode != 200) {
      throw Exception('Gagal mengambil produk $id: ${response.body}');
    }

    final List data = jsonDecode(response.body);
    if (data.isEmpty) {
      throw Exception('Produk dengan id $id tidak ditemukan');
    }

    return AppleProduct.fromJson(data.first as Map<String, dynamic>);
  }

  // =========================================================
  // 🔹 Kurangi Stok Saat Disewa
  // =========================================================
  static Future<void> rentProduct(int id, int currentStock) async {
    if (currentStock <= 0) throw Exception('Stok habis!');

    final uri = Uri.parse('$baseUrl/$tableName?id=eq.$id');
    final body = jsonEncode({'stock': currentStock - 1});

    print(' [rentProduct] PATCH $uri');
    print(' Body: $body');

    final response = await http.patch(uri, headers: _headersJson(), body: body);
    print('[rentProduct] Response: ${response.statusCode} - ${response.body}');

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal memperbarui stok: ${response.body}');
    }
  }

  // =========================================================
  // 🔹 Tambahkan Data Penyewaan (Riwayat)
  // =========================================================
  static Future<void> addRental({
    required String userId,
    required int productId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    // Ambil token user Supabase
    final supabase = Supabase.instance.client;
    final accessToken = supabase.auth.currentSession?.accessToken;

    if (accessToken == null) {
      throw Exception('User belum login. Tidak dapat menambahkan penyewaan.');
    }

    final uri = Uri.parse('$baseUrl/$rentalTable');
    final rentalData = {
      'user_id': userId,
      'product_id': productId,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'status': 'active',
      'has_rated': false,
      'created_at': DateTime.now().toIso8601String(),
    };

    print(' [addRental] POST $uri');
    print(' Body: $rentalData');

    final response = await http.post(
      uri,
      headers: _headersJson(accessToken: accessToken), // kirim token user
      body: jsonEncode(rentalData),
    );

    print(' [addRental] Response: ${response.statusCode} - ${response.body}');

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Gagal menambahkan penyewaan: ${response.body}');
    }
  }

  // =========================================================
  // 🔹 Update Rating Produk Setelah Diberi Rating
  // =========================================================
  static Future<void> updateRating(int productId, double newRating) async {
    print(' [updateRating] Updating rating for product $productId');

    final getUri = Uri.parse(
      '$baseUrl/$tableName?id=eq.$productId&select=rating,total_ratings',
    );

    final getResponse = await http.get(getUri, headers: _headersJson());
    print(' [updateRating] GET status: ${getResponse.statusCode}');

    if (getResponse.statusCode != 200) {
      throw Exception('Gagal mengambil rating lama: ${getResponse.body}');
    }

    final List data = jsonDecode(getResponse.body);
    if (data.isEmpty) return;

    final oldRatingNum = data.first['rating'];
    final oldCountNum = data.first['total_ratings'];

    final double oldRating = (oldRatingNum is num) ? oldRatingNum.toDouble() : 0.0;
    final int oldCount = (oldCountNum is int) ? oldCountNum : 0;

    final int newCount = oldCount + 1;
    final double updatedRating = ((oldRating * oldCount) + newRating) / newCount;

    final patchUri = Uri.parse('$baseUrl/$tableName?id=eq.$productId');
    final updateBody = jsonEncode({
      'rating': double.parse(updatedRating.toStringAsFixed(1)),
      'total_ratings': newCount,
    });

    print(' [updateRating] PATCH $patchUri');
    print(' Body: $updateBody');

    final patchResponse =
        await http.patch(patchUri, headers: _headersJson(), body: updateBody);
    print(' [updateRating] Response: ${patchResponse.statusCode} - ${patchResponse.body}');

    if (patchResponse.statusCode != 200 && patchResponse.statusCode != 204) {
      throw Exception('Gagal memperbarui rating: ${patchResponse.body}');
    }
  }
}
