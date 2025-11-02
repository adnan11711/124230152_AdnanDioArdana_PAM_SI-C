import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/apple_product_model.dart';
import '../services/apple_service.dart';
import 'apple_detail_rent.dart';
import 'home_page.dart';

class AppleRentPage extends StatefulWidget {
  const AppleRentPage({super.key});

  @override
  State<AppleRentPage> createState() => _AppleRentPageState();
}

class _AppleRentPageState extends State<AppleRentPage> {
  final supabase = Supabase.instance.client;

  Future<List<AppleProduct>> futureProducts = Future.value([]);
  List<AppleProduct> allProducts = [];
  final Set<int> _favorites = <int>{};
  bool _isLoadingFavorites = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // LOAD DATA (produk + favorit)

  Future<void> _loadData() async {
    await _fetchFavoritesFromSupabase();
    final fetchedFuture = AppleService.fetchAppleProducts();
    setState(() {
      futureProducts = fetchedFuture;
    });
    final data = await fetchedFuture;
    setState(() {
      allProducts = data;
    });
  }

  Future<void> _fetchFavoritesFromSupabase() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final res = await supabase
        .from('favorites')
        .select('product_id')
        .eq('user_id', user.id);

    final ids = (res as List).map((row) => row['product_id'] as int).toSet();

    setState(() {
      _favorites
        ..clear()
        ..addAll(ids);
      _isLoadingFavorites = false;
    });
  }

  Future<void> _toggleFavorite(int productId) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    setState(() {
      if (_favorites.contains(productId)) {
        _favorites.remove(productId);
      } else {
        _favorites.add(productId);
      }
    });

    final exists = await supabase
        .from('favorites')
        .select('id')
        .eq('user_id', user.id)
        .eq('product_id', productId)
        .maybeSingle();

    if (exists != null) {
      await supabase.from('favorites').delete().eq('id', exists['id']);
    } else {
      await supabase.from('favorites').insert({
        'user_id': user.id,
        'product_id': productId,
      });
    }
  }

  void _updateStock(int index, int newStock) {
    setState(() {
      allProducts[index] = allProducts[index].copyWith(stock: newStock);
    });
  }
  // BUILD UI

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF9FBFF), Color(0xFFBBDEFB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                _buildTabBar(),
                Expanded(
                  child: FutureBuilder<List<AppleProduct>>(
                    future: futureProducts,
                    builder: (context, snapshot) {
                      if (_isLoadingFavorites ||
                          snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Colors.lightBlueAccent,
                          ),
                        );
                      } else if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            "Error: ${snapshot.error}",
                            style: const TextStyle(color: Colors.black54),
                          ),
                        );
                      } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Text(
                            "Tidak ada produk tersedia.",
                            style: TextStyle(color: Colors.black45),
                          ),
                        );
                      }

                      final products = snapshot.data!;
                      final iphone = products
                          .where((p) =>
                              p.category.toLowerCase().contains("iphone"))
                          .toList();
                      final ipad = products
                          .where((p) =>
                              p.category.toLowerCase().contains("ipad"))
                          .toList();
                      final mac = products
                          .where((p) =>
                              p.category.toLowerCase().contains("mac"))
                          .toList();

                      return TabBarView(
                        children: [
                          _buildProductGrid(context, iphone),
                          _buildProductGrid(context, ipad),
                          _buildProductGrid(context, mac),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF90CAF9),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              FaIcon(FontAwesomeIcons.apple, color: Colors.white, size: 26),
              SizedBox(width: 10),
              Text(
                "AdnRent Store",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.home_rounded, color: Colors.white, size: 26),
            tooltip: "Kembali ke Home",
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
              );
            },
          ),
        ],
      ),
    );
  }

  // TAB BAR

  Widget _buildTabBar() {
    return Container(
      color: Colors.white.withOpacity(0.2),
      child: const TabBar(
        indicatorColor: Colors.lightBlueAccent,
        labelColor: Colors.lightBlueAccent,
        unselectedLabelColor: Colors.blueGrey,
        labelStyle: TextStyle(fontWeight: FontWeight.bold),
        tabs: [
          Tab(icon: Icon(Icons.phone_iphone), text: "iPhone"),
          Tab(icon: Icon(Icons.tablet_mac), text: "iPad"),
          Tab(icon: Icon(Icons.laptop_mac), text: "MacBook"),
        ],
      ),
    );
  }

  // GRID PRODUK

  Widget _buildProductGrid(
      BuildContext context, List<AppleProduct> categoryProducts) {
    if (categoryProducts.isEmpty) {
      return const Center(
        child: Text(
          "Belum ada produk di kategori ini.",
          style: TextStyle(color: Colors.black45),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 600;
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          shrinkWrap: true,
          itemCount: categoryProducts.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isTablet ? 3 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: isTablet ? 0.9 : 0.72,
          ),
          itemBuilder: (context, index) {
            final p = categoryProducts[index];
            final globalIndex =
                allProducts.indexWhere((prod) => prod.id == p.id);

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [

                    // GAMBAR PRODUK + FAVORITE

                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16)),
                          child: Image.network(
                            p.imageUrl,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: 110,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.broken_image,
                              size: 60,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: InkWell(
                            onTap: () => _toggleFavorite(p.id),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.9),
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                _favorites.contains(p.id)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: 18,
                                color: _favorites.contains(p.id)
                                    ? Colors.redAccent
                                    : Colors.black54,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),
                    Flexible(
                      child: Text(
                        p.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rp ${p.pricePerDay}/hari',
                      style: const TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Stock: ${p.stock}',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const Spacer(),

                    // TOMBOL DETAIL + RATING

                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 32,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.lightBlueAccent,
                                side: const BorderSide(
                                    color: Colors.lightBlueAccent),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(0, 30),
                              ),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AppleProductDetailPage(
                                      product: p,
                                      onStockChanged: (newStock) =>
                                          _updateStock(globalIndex, newStock),
                                    ),
                                  ),
                                );

                                // Setelah user kembali dari detail / memberi rating
                                await _loadData();
                              },
                              child: const Text(
                                "Detail",
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Row(
                            children: [
                              const Icon(Icons.star,
                                  size: 14, color: Colors.amber),
                              const SizedBox(width: 2),
                              Text(
                                p.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                " (${p.totalRatings})",
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
