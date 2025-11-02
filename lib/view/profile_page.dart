import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'login_page.dart';
import 'about_page.dart';
import '../models/apple_product_model.dart';
import 'apple_detail_rent.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final user = Supabase.instance.client.auth.currentUser;
  final _nameController = TextEditingController();
  File? _localImageFile;
  bool _isLoading = true;

  List<AppleProduct> favoriteProducts = [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadFavorites();
  }

  // =========================================================
  // 🔹 LOAD PROFIL
  // =========================================================
    // =========================================================
  // 🔹 LOAD PROFIL
  // =========================================================
  Future<void> _loadProfile() async {
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();

    final localName = prefs.getString('name_${user!.id}');
    final localImage = prefs.getString('image_${user!.id}');

    if (localName != null) _nameController.text = localName;
    if (localImage != null && File(localImage).existsSync()) {
      _localImageFile = File(localImage);
    }

    if (localName == null || localImage == null) {
      final res = await Supabase.instance.client
          .from('profiles')
          .select('name, image_url')
          .eq('id', user!.id)
          .maybeSingle();

      if (res != null) {
        _nameController.text = res['name'] ?? 'Pengguna AdnRent Store';
        if (res['image_url'] != null) {
          _localImageFile = await _downloadImage(res['image_url']);
        }
      } else {
        // 🔹 Ambil nama dari email (tanpa @gmail.com)
        final defaultName = user!.email != null
            ? user!.email!.split('@').first
            : 'Pengguna AdnRent Store';

        await Supabase.instance.client.from('profiles').insert({
          'id': user!.id,
          'name': defaultName,
          'image_url': null,
        });

        // 🔹 Set nama default agar langsung muncul di UI
        _nameController.text = defaultName;
      }

      await _saveLocalData();
      setState(() {}); // 🔹 Refresh UI agar nama tampil langsung
    }

    setState(() => _isLoading = false);
  }

  // =========================================================
  // 🔹 LOAD FAVORITE PRODUK
  // =========================================================
  Future<void> _loadFavorites() async {
    if (user == null) return;

    final res = await Supabase.instance.client
        .from('favorites')
        .select('apple_products(*)')
        .eq('user_id', user!.id);

    final List data = res as List;
    setState(() {
      favoriteProducts =
          data.map((e) => AppleProduct.fromJson(e['apple_products'])).toList();
    });
  }

  // =========================================================
  // 🔹 SIMPAN DATA LOKAL
  // =========================================================
  Future<void> _saveLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name_${user!.id}', _nameController.text);
    if (_localImageFile != null) {
      await prefs.setString('image_${user!.id}', _localImageFile!.path);
    }
  }

  // =========================================================
  // 🔹 DOWNLOAD GAMBAR DARI SUPABASE STORAGE
  // =========================================================
  Future<File> _downloadImage(String url) async {
    final dir = await getApplicationDocumentsDirectory();
    final filePath = '${dir.path}/${user!.id}_profile.png';
    final response = await HttpClient().getUrl(Uri.parse(url));
    final bytes = await (await response.close()).reduce((a, b) => a..addAll(b));
    final file = File(filePath);
    await file.writeAsBytes(bytes);
    return file;
  }

  // =========================================================
  // 🔹 UPLOAD GAMBAR KE SUPABASE STORAGE
  // =========================================================
  Future<String?> _uploadImageToSupabase(File file) async {
    final fileName = '${user!.id}_${DateTime.now().millisecondsSinceEpoch}.png';
    await Supabase.instance.client.storage
        .from('profile_pics')
        .upload(fileName, file);
    return Supabase.instance.client.storage
        .from('profile_pics')
        .getPublicUrl(fileName);
  }

  // =========================================================
  // 🔹 GANTI FOTO PROFIL
  // =========================================================
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final directory = await getApplicationDocumentsDirectory();
    final savedImage = await File(
      picked.path,
    ).copy('${directory.path}/${user!.id}_profile.png');

    final imageUrl = await _uploadImageToSupabase(savedImage);

    setState(() => _localImageFile = savedImage);

    await Supabase.instance.client
        .from('profiles')
        .update({'image_url': imageUrl})
        .eq('id', user!.id);
    await _saveLocalData();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("✅ Foto profil berhasil diperbarui!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // =========================================================
  // 🔹 GANTI NAMA
  // =========================================================
  Future<void> _editProfileDialog() async {
    final controller = TextEditingController(text: _nameController.text);
    await showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text("Edit Nama"),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: "Nama Lengkap",
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                onPressed: () async {
                  setState(() => _nameController.text = controller.text);
                  await Supabase.instance.client
                      .from('profiles')
                      .update({'name': controller.text})
                      .eq('id', user!.id);
                  await _saveLocalData();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("✅ Nama berhasil diperbarui!"),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightBlueAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Simpan"),
              ),
            ],
          ),
    );
  }

  // =========================================================
  // 🔹 LOGOUT
  // =========================================================
  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  // =========================================================
  // 🔹 FORMAT TANGGAL BUAT AKUN
  // =========================================================
  String _getJoinDate() {
    final createdString =
        user?.toJson()?['created_at'] ?? user?.toJson()?['createdAt'];
    if (createdString is String) {
      try {
        final date = DateTime.parse(createdString).toLocal();
        return DateFormat('dd MMMM yyyy, HH:mm').format(date);
      } catch (_) {
        return createdString;
      }
    }
    return "Tidak diketahui";
  }

  // =========================================================
  // 🔹 BUILD UI
  // =========================================================
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.lightBlueAccent),
        ),
      );
    }

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Tidak ada pengguna yang login.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(144, 202, 249, 1),
        title: const Text(
          "Profil Saya",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            tooltip: "Tentang Aplikasi",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutPage()),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFBBDEFB), Color(0xFFF9FBFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // FOTO PROFIL
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.white,
                      backgroundImage:
                          _localImageFile != null
                              ? FileImage(_localImageFile!)
                              : null,
                      child:
                          _localImageFile == null
                              ? const Icon(
                                FontAwesomeIcons.userCircle,
                                size: 90,
                                color: Colors.lightBlueAccent,
                              )
                              : null,
                    ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: InkWell(
                        onTap: _pickImage,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(6),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 20,
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                GestureDetector(
                  onTap: _editProfileDialog,
                  child: Text(
                    _nameController.text,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user?.email ?? "Tidak ada email",
                  style: const TextStyle(color: Colors.black54, fontSize: 16),
                ),

                const SizedBox(height: 24),

                // INFO AKUN
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.date_range,
                      color: Colors.lightBlueAccent,
                    ),
                    title: const Text("Bergabung Sejak"),
                    subtitle: Text(_getJoinDate()),
                  ),
                ),

                const SizedBox(height: 24),

                // PRODUK FAVORIT
                if (favoriteProducts.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Produk Favorit Saya",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),
                  ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: favoriteProducts.length,
                    itemBuilder: (context, index) {
                      final p = favoriteProducts[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F2FD),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                p.imageUrl,
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (_, __, ___) => Container(
                                      width: 90,
                                      height: 90,
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.image_not_supported,
                                        color: Colors.grey,
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Harga: Rp ${p.pricePerDay}/hari",
                                    style: const TextStyle(
                                      color: Colors.lightBlueAccent,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Stok: ${p.stock}",
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => AppleProductDetailPage(
                                                product: p,
                                                onStockChanged: (_) {},
                                              ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.info_outline,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      "Detail",
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.lightBlueAccent,
                                      side: const BorderSide(
                                        color: Colors.lightBlueAccent,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(0, 30),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ] else
                  const Text(
                    "Belum ada produk favorit.",
                    style: TextStyle(color: Colors.black54, fontSize: 15),
                  ),

                const SizedBox(height: 30),

                ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text("Keluar Akun"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
