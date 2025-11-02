import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/apple_product_model.dart';
import '../services/apple_service.dart';
import '../services/notif_service.dart';
import 'apple_detail_rent.dart';
import 'apple_rent_page.dart';
import 'login_page.dart';
import 'profile_page.dart';
import 'rental_history_page.dart';
import 'lbs_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<AppleProduct>> futureProducts;
  List<AppleProduct> allProducts = [];
  bool isLoading = true;
  int _currentInfoIndex = 0;
  late Timer _infoTimer;
  int _selectedIndex = 0;
  String _searchQuery = '';

  final List<String> infoMessages = [
    "Sewa, Rasakan Kenikmatan, Kembalikan.",
    "Rasakan sensasi memiliki produk Apple tanpa harus membeli!",
    "Layanan cepat, produk berkualitas, pengalaman maksimal.",
  ];

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _startInfoRotation();
  }

  void _loadProducts() {
    futureProducts = AppleService.fetchAppleProducts();
    futureProducts.then((data) {
      setState(() {
        allProducts = data;
        isLoading = false;
      });
    });
  }

  void _startInfoRotation() {
    _infoTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          _currentInfoIndex = (_currentInfoIndex + 1) % infoMessages.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _infoTimer.cancel();
    super.dispose();
  }

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  // BUILD UI UTAMA
  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeContent(), 
      const LbsPage(), // 1: Lokasi
      const ProfilePage(), // 2: Profil
      const RentalHistoryPage(), // 3: Riwayat
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),

      //  Tombol untuk mengetes notifikasi
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await NotifService.showInstantNotification(
            title: "👋 Halo, Selamat Datang di AdnStore!",
            body: "Solusi penyewaan perangkat Apple untuk kebutuhan kerja dan event Anda — mudah, cepat, dan efisien.",
          );
        },
        child: const Icon(Icons.notifications),
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.lightBlueAccent,
        unselectedItemColor: Colors.grey[400],
        backgroundColor: Colors.white,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: "Lokasi"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Riwayat"),
        ],
      ),
    );
  }

  // 🔹 ISI TAB HOME
  Widget _buildHomeContent() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF9FBFF), Color(0xFFBBDEFB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.lightBlueAccent),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 25),
                    _buildHeroSection(),
                    const SizedBox(height: 30),
                    _buildProductSection(),
                    const SizedBox(height: 30),
                    _buildStoreInfoSection(),
                  ],
                ),
              ),
      ),
    );
  }


  // HEADER

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Color.fromRGBO(144, 202, 249, 1),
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
              FaIcon(FontAwesomeIcons.apple, color: Colors.white, size: 28),
              SizedBox(width: 10),
              Text(
                'AdnRent Store',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: logout,
            tooltip: 'Logout',
          ),
        ],
      ),
    );
  }

  //  HERO SECTION
  Widget _buildHeroSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const Text(
            "Sewa Produk Apple dengan Mudah",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "Temukan berbagai perangkat Apple — iPhone, MacBook, iPad, hingga Apple Watch.\nNikmati teknologi premium tanpa harus membeli.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            transitionBuilder:
                (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
            child: Container(
              key: ValueKey<String>(infoMessages[_currentInfoIndex]),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withOpacity(0.2),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Text(
                infoMessages[_currentInfoIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 220,
            height: 50,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.shopping_bag_outlined),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.lightBlueAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AppleRentPage()),
                );
              },
              label: const Text(
                "Mulai Sewa Sekarang",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.lightBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  //  PRODUK SECTION
  Widget _buildProductSection() {
    List<AppleProduct> sortedByStock = List.from(allProducts)
      ..sort((a, b) => a.stock.compareTo(b.stock));

    List<AppleProduct> popularProducts = sortedByStock.take(6).toList();

    List<AppleProduct> searchResults =
        _searchQuery.isEmpty
            ? popularProducts
            : allProducts
                .where(
                  (p) =>
                      p.name.toLowerCase().contains(_searchQuery.toLowerCase()),
                )
                .toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.lightBlue[50],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _searchQuery.isEmpty
                    ? Icons.local_fire_department
                    : Icons.search,
                color: Colors.lightBlueAccent,
              ),
              const SizedBox(width: 8),
              Text(
                _searchQuery.isEmpty ? "Produk Populer" : "Hasil Pencarian",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: "Cari produk...",
              prefixIcon: const Icon(
                Icons.search,
                color: Colors.lightBlueAccent,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 16),
          searchResults.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Text(
                      "Produk tidak ditemukan 😕",
                      style: TextStyle(color: Colors.black54, fontSize: 16),
                    ),
                  ),
                )
              : GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: searchResults.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                  ),
                  itemBuilder: (context, index) {
                    final p = searchResults[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AppleProductDetailPage(
                              product: p,
                              onStockChanged: (newStock) {
                                setState(() {
                                  allProducts[index] =
                                      p.copyWith(stock: newStock);
                                });
                              },
                            ),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF9FBFF), Color(0xFFBBDEFB)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.blueAccent.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                                child: Image.network(
                                  p.imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                p.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  //  INFO TOKO
  Widget _buildStoreInfoSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.store_mall_directory,
                  color: Colors.lightBlueAccent),
              SizedBox(width: 8),
              Text(
                "Tentang AdnRent Store",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "AdnRent Store adalah layanan penyewaan produk Apple terpercaya dan lengkap. "
            "Kami menyediakan iPhone, iPad, hingga MacBook untuk kebutuhan pribadi, bisnis, atau event.",
            style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined,
                  color: Colors.lightBlueAccent),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final Uri mapUrl = Uri.parse(
                      'https://www.google.com/maps/search/?api=1&query=Jl. Padjajaran Jl. Ring Road Utara No.104, Ngropoh, Condongcatur, Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55283',
                    );
                    if (await canLaunchUrl(mapUrl)) {
                      await launchUrl(
                        mapUrl,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  child: const Text(
                    "Jl. Padjajaran Jl. Ring Road Utara No.104, Ngropoh, Condongcatur, Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55283",
                    style: TextStyle(
                      color: Colors.lightBlueAccent,
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              Icon(Icons.access_time, color: Colors.lightBlueAccent),
              SizedBox(width: 10),
              Text(
                "Buka setiap hari: 09.00 - 21.00 WIB",
                style: TextStyle(color: Colors.black87, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final Uri waUrl = Uri.parse("https://wa.me/62895390836271");
              if (await canLaunchUrl(waUrl)) {
                await launchUrl(waUrl, mode: LaunchMode.externalApplication);
              }
            },
            child: Row(
              children: const [
                Icon(Icons.phone, color: Colors.lightBlueAccent),
                SizedBox(width: 10),
                Text(
                  "Hubungi via WhatsApp",
                  style: TextStyle(
                    color: Colors.lightBlueAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              Icon(Icons.email_outlined, color: Colors.lightBlueAccent),
              SizedBox(width: 10),
              Text(
                "adnrent.store@gmail.com",
                style: TextStyle(color: Colors.black87, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              "© 2025 AdnRent Store — Semua Hak Dilindungi",
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
