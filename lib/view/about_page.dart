import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final PageController _pageController = PageController();
  Box? _box;

  @override
  void initState() {
    super.initState();
    _initHive();
  }

  Future<void> _initHive() async {
    final dir = await getApplicationDocumentsDirectory();
    Hive.init(dir.path);
    _box = await Hive.openBox('kritikSaranApp');
    setState(() {});
  }

  void _tambahKritikSaran() {
    final kritikController =
        TextEditingController(text: _box?.get('kritik') ?? '');
    final saranController =
        TextEditingController(text: _box?.get('saranApp') ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Tambah Kritik & Saran untuk Aplikasi"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: kritikController,
              decoration: const InputDecoration(
                labelText: "Kritik",
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: saranController,
              decoration: const InputDecoration(
                labelText: "Saran",
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _box?.put('kritik', kritikController.text);
              _box?.put('saranApp', saranController.text);
              setState(() {});
              Navigator.pop(context);
            },
            child: const Text("SIMPAN"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kritik = _box?.get('kritik') ?? '';
    final saranApp = _box?.get('saranApp') ?? '';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Tentang Aplikasi",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF90CAF9), Color(0xFFE3F2FD)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 100),
              const Text(
                "Kesan & Saran Mata Kuliah PAM",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),

              // Halaman Kesimpulan, Kesan, Saran 
              SizedBox(
                height: 400,
                child: PageView(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  children: const [
                    _InfoCard(
                      title: "Kesan",
                      content:
                          "Mata kuliah ini sangat menarik dan menambah wawasan tentang cara membuat aplikasi mobile dalam 1 minggu.",
                      icon: Icons.sentiment_satisfied_alt_rounded,
                    ),
                    _InfoCard(
                      title: "Saran",
                      content:
                          "Jika ada tugas, semoga deadlinenya lebih panjang ya pak 😅",
                      icon: Icons.lightbulb_outline_rounded,
                    ),
                    _InfoCard(
                      title: "Kesimpulan",
                      content:
                          "Secara keseluruhan, mata kuliah ini sangat bermanfaat untuk melatih kesabaran.",
                      icon: Icons.favorite_rounded,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              SmoothPageIndicator(
                controller: _pageController,
                count: 3,
                effect: const WormEffect(
                  activeDotColor: Colors.white,
                  dotColor: Colors.white54,
                  dotHeight: 10,
                  dotWidth: 10,
                  spacing: 10,
                ),
              ),

              const SizedBox(height: 30),

              // Kritik & Saran Aplikasi Box 
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blueAccent.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.feedback_rounded,
                              color: Colors.lightBlueAccent, size: 28),
                          SizedBox(width: 10),
                          Text(
                            "Kritik & Saran Aplikasi",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.lightBlueAccent,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 25, thickness: 1),
                      kritik.isEmpty && saranApp.isEmpty
                          ? const Text(
                              "Belum ada kritik atau saran yang disimpan.",
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 16,
                                height: 1.5,
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (kritik.isNotEmpty)
                                  Text(
                                    "Kritik:\n$kritik",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.black87,
                                      height: 1.5,
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                if (saranApp.isNotEmpty)
                                  Text(
                                    "Saran:\n$saranApp",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.black87,
                                      height: 1.5,
                                    ),
                                  ),
                              ],
                            ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // === Tombol Tambah / Ubah Kritik ===
              ElevatedButton.icon(
                onPressed: _tambahKritikSaran,
                icon: const Icon(Icons.add_comment_rounded),
                label: const Text("Tambah / Ubah Kritik & Saran Aplikasi"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blueAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String content;
  final IconData icon;
  const _InfoCard({
    required this.title,
    required this.content,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutQuint,
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 60, color: Colors.lightBlueAccent),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.lightBlueAccent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            content,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
