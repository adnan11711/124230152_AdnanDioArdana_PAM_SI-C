import 'dart:convert';

class AppleProduct {
  final int id;
  final String name;
  final String category;
  final String description;
  final String imageUrl;
  final List<String>? imageUrls;
  final double pricePerDay;
  final int stock;
  final double rating;
  final int totalRatings;

  AppleProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.imageUrl,
    this.imageUrls,
    required this.pricePerDay,
    required this.stock,
    required this.rating,
    required this.totalRatings,
  });

  /// Helper parsing aman untuk angka
  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  /// Supabase bisa balikin image_urls sebagai:
  /// - List<dynamic> (JSON array)
  /// - String JSON: '["url1","url2"]'
  /// - Postgres text[]: '{url1,url2}'
  static List<String>? _parseImageUrls(dynamic v) {
    if (v == null) return null;

    if (v is List) {
      return v.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
    }

    if (v is String) {
      final s = v.trim();
      // Kasus JSON string array
      if (s.startsWith('[') && s.endsWith(']')) {
        try {
          final decoded = (jsonDecode(s) as List)
              .map((e) => e?.toString() ?? '')
              .where((e) => e.isNotEmpty)
              .toList();
          return decoded;
        } catch (_) {}
      }
      // Kasus Postgres text[]: {a,b,c}
      if (s.startsWith('{') && s.endsWith('}')) {
        final inner = s.substring(1, s.length - 1);
        return inner
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      // Single URL string
      if (s.isNotEmpty) return [s];
    }

    return null;
  }

  factory AppleProduct.fromJson(Map<String, dynamic> json) {
    return AppleProduct(
      id: _toInt(json['id']),
      name: (json['name'] ?? '') as String,
      category: (json['category'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      imageUrl: (json['image_url'] ?? '') as String,
      imageUrls: _parseImageUrls(json['image_urls']),
      pricePerDay: _toDouble(json['price_per_day']),
      stock: _toInt(json['stock']),
      rating: _toDouble(json['rating']),
      totalRatings: _toInt(json['total_ratings']),
    );
  }

  AppleProduct copyWith({
    int? id,
    String? name,
    String? category,
    String? description,
    String? imageUrl,
    List<String>? imageUrls,
    double? pricePerDay,
    int? stock,
    double? rating,
    int? totalRatings,
  }) {
    return AppleProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      stock: stock ?? this.stock,
      rating: rating ?? this.rating,
      totalRatings: totalRatings ?? this.totalRatings,
    );
  }

  /// (Opsional) Useful kalau someday mau kirim balik ke API
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'description': description,
        'image_url': imageUrl,
        'image_urls': imageUrls,
        'price_per_day': pricePerDay,
        'stock': stock,
        'rating': rating,
        'total_ratings': totalRatings,
      };
}
