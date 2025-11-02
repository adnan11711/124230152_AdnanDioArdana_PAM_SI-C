import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/apple_product_model.dart';
import '../services/apple_service.dart';
import '../services/notif_service.dart';

const adminPhone = "62895390836271";

class AppleProductDetailPage extends StatefulWidget {
  final AppleProduct product;
  final ValueChanged<int> onStockChanged;

  const AppleProductDetailPage({
    super.key,
    required this.product,
    required this.onStockChanged,
  });

  @override
  State<AppleProductDetailPage> createState() => _AppleProductDetailPageState();
}

class _AppleProductDetailPageState extends State<AppleProductDetailPage> {
  late AppleProduct product;
  String _selectedCurrency = 'IDR';
  final double usdRate = 15500.0;
  final double sgdRate = 11700.0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    product = widget.product;
  }

  String _convertTimeZone(TimeOfDay time, String zone) {
    int hour = time.hour;
    switch (zone) {
      case 'WITA':
        hour += 1;
        break;
      case 'WIT':
        hour += 2;
        break;
      case 'London':
        hour -= 7;
        break;
    }
    if (hour < 0) hour += 24;
    if (hour >= 24) hour -= 24;
    return '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  // Dialog Penyewaan
  
  void _showRentDialog() {
    int durationDays = 1;
    String selectedRam = '128 GB';
    DateTime? selectedDate;
    TimeOfDay? selectedTime;
    String selectedZone = 'WIB';

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (context, setStateDialog) {
              double totalPrice = product.pricePerDay * durationDays.toDouble();
              double displayedPrice = totalPrice;
              String symbol = "Rp ";
              if (_selectedCurrency == 'USD') {
                displayedPrice = totalPrice / usdRate;
                symbol = "\$ ";
              } else if (_selectedCurrency == 'SGD') {
                displayedPrice = totalPrice / sgdRate;
                symbol = "S\$ ";
              }

              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Form Penyewaan",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                            DropdownButton<String>(
                              value: _selectedCurrency,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                  value: 'IDR',
                                  child: Text("IDR"),
                                ),
                                DropdownMenuItem(
                                  value: 'USD',
                                  child: Text("USD"),
                                ),
                                DropdownMenuItem(
                                  value: 'SGD',
                                  child: Text("SGD"),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() => _selectedCurrency = val!);
                                setStateDialog(() {});
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _buildFormSection(
                          title: "Tipe RAM",
                          icon: Icons.memory,
                          child: DropdownButtonFormField<String>(
                            value: selectedRam,
                            items: const [
                              DropdownMenuItem(
                                value: "128 GB",
                                child: Text("128 GB"),
                              ),
                              DropdownMenuItem(
                                value: "256 GB",
                                child: Text("256 GB"),
                              ),
                              DropdownMenuItem(
                                value: "512 GB",
                                child: Text("512 GB"),
                              ),
                            ],
                            onChanged:
                                (val) =>
                                    setStateDialog(() => selectedRam = val!),
                          ),
                        ),

                        _buildFormSection(
                          title: "Tanggal Sewa",
                          icon: Icons.calendar_today,
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime.now(),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setStateDialog(() => selectedDate = picked);
                              }
                            },
                            child: _inputContainer(
                              Text(
                                selectedDate == null
                                    ? "Pilih tanggal"
                                    : "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}",
                              ),
                              const Icon(Icons.calendar_month),
                            ),
                          ),
                        ),

                        _buildFormSection(
                          title: "Waktu Pengambilan",
                          icon: Icons.access_time,
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay.now(),
                                    );
                                    if (picked != null) {
                                      setStateDialog(
                                        () => selectedTime = picked,
                                      );
                                    }
                                  },
                                  child: _inputContainer(
                                    Text(
                                      selectedTime == null
                                          ? "Pilih waktu"
                                          : "${_convertTimeZone(selectedTime!, selectedZone)} ($selectedZone)",
                                    ),
                                    const Icon(Icons.schedule),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              DropdownButton<String>(
                                value: selectedZone,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'WIB',
                                    child: Text("WIB"),
                                  ),
                                  DropdownMenuItem(
                                    value: 'WITA',
                                    child: Text("WITA"),
                                  ),
                                  DropdownMenuItem(
                                    value: 'WIT',
                                    child: Text("WIT"),
                                  ),
                                  DropdownMenuItem(
                                    value: 'London',
                                    child: Text("London"),
                                  ),
                                ],
                                onChanged:
                                    (val) => setStateDialog(
                                      () => selectedZone = val!,
                                    ),
                              ),
                            ],
                          ),
                        ),

                        _buildFormSection(
                          title: "Lama Sewa (hari)",
                          icon: Icons.timer,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: Colors.lightBlueAccent,
                                ),
                                onPressed: () {
                                  if (durationDays > 1) {
                                    setStateDialog(() => durationDays--);
                                  }
                                },
                              ),
                              Text("$durationDays Hari"),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: Colors.lightBlueAccent,
                                ),
                                onPressed:
                                    () => setStateDialog(() => durationDays++),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.lightBlueAccent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "Total Harga: $symbol${displayedPrice.toStringAsFixed(2)}",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.lightBlueAccent,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            OutlinedButton.icon(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              label: const Text(
                                "Batal",
                                style: TextStyle(color: Colors.grey),
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.shopping_cart_checkout),
                              label: const Text("Bayar Sekarang"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.lightBlueAccent,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                if (selectedDate == null ||
                                    selectedTime == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Lengkapi tanggal dan waktu dulu!",
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.pop(context);
                                _showPaymentDialog(
                                  selectedRam,
                                  selectedDate!,
                                  selectedTime!,
                                  selectedZone,
                                  durationDays,
                                  displayedPrice,
                                  symbol,
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  Widget _inputContainer(Widget left, Widget right) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [left, right],
      ),
    );
  }

  void _showPaymentDialog(
    String ram,
    DateTime date,
    TimeOfDay time,
    String zone,
    int duration,
    double total,
    String symbol,
  ) async {
    showDialog(
      context: context,
      builder:
          (ctx) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF9FBFF), Color(0xFFBBDEFB)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Pembayaran",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/qris.png',
                      height: 240,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Column(
                    children: const [
                      Text(
                        "No. Rekening BCA",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "1234567890",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                          color: Colors.lightBlueAccent,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "a.n. AdnRent Store",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Text(
                    "Total: $symbol${total.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        label: const Text(
                          "Batal",
                          style: TextStyle(color: Colors.grey),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),

                      ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text("Sudah Membayar"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.lightBlueAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          Navigator.pop(context);

                          await NotifService.scheduleNotification(
                            title: "Terima kasih sudah menyewa 🙏",
                            body: "Pesanan kamu sedang diproses oleh admin.",
                            delay: const Duration(seconds: 5),
                          );

                          await AppleService.rentProduct(
                            product.id,
                            product.stock,
                          );

                          setState(
                            () =>
                                product = product.copyWith(
                                  stock: product.stock - 1,
                                ),
                          );
                          widget.onStockChanged(product.stock);

                          final user =
                              Supabase.instance.client.auth.currentUser;
                          if (user != null) {
                            final startDate = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                            final endDate = startDate.add(
                              Duration(days: duration),
                            );

                            await AppleService.addRental(
                              userId: user.id,
                              productId: product.id,
                              startDate: startDate,
                              endDate: endDate,
                            );
                          }

                          final msg = Uri.encodeComponent(
                            "Halo Admin, saya sudah melakukan pembayaran:\n\n"
                            "Produk: ${product.name}\n"
                            "RAM: $ram\n"
                            "Tanggal Sewa: ${date.day}/${date.month}/${date.year}\n"
                            "Waktu Pengambilan: ${_convertTimeZone(time, zone)} ($zone)\n"
                            "Durasi Sewa: $duration hari\n"
                            "Total Pembayaran: $symbol${total.toStringAsFixed(2)}\n\n"
                            "Mohon untuk diverifikasi ya. Terima kasih 🙏",
                          );

                          final waUrl = Uri.parse(
                            "https://wa.me/$adminPhone?text=$msg",
                          );

                          try {
                            if (!await launchUrl(
                              waUrl,
                              mode: LaunchMode.externalApplication,
                            )) {
                              throw 'Tidak bisa membuka WhatsApp.';
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Gagal membuka WhatsApp: $e"),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Pembayaran berhasil! Data disimpan dan admin telah diberi tahu ✅",
                                ),
                              ),
                            );
                            await NotifService.scheduleNotification(
                              title: "Terima kasih sudah menyewa 🙏",
                              body: "Pesanan kamu sedang diproses oleh admin.",
                              delay: const Duration(seconds: 10),
                            );

                            Future.delayed(const Duration(seconds: 1), () {
                              Navigator.pushReplacementNamed(
                                context,
                                '/rentalHistory',
                              );
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildFormSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.lightBlueAccent),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }


  // UI HALAMAN DETAIL + RATING (tanpa tombol rating)
 
  @override
  Widget build(BuildContext context) {
    final images = product.imageUrls ?? [product.imageUrl];

    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFF),
      body: SafeArea(
        child: Column(
          children: [
            // 🔹 Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF90CAF9),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Row(
                    children: const [
                      FaIcon(
                        FontAwesomeIcons.apple,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Detail Produk",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 30),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔹 Gambar slider
                      SizedBox(
                        height: 260,
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            PageView.builder(
                              controller: _pageController,
                              itemCount: images.length,
                              itemBuilder:
                                  (_, i) => ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Image.network(
                                      images[i],
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    ),
                                  ),
                            ),
                            Positioned(
                              bottom: 10,
                              child: SmoothPageIndicator(
                                controller: _pageController,
                                count: images.length,
                                effect: const WormEffect(
                                  dotHeight: 8,
                                  dotWidth: 8,
                                  activeDotColor: Colors.lightBlueAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Nama + Rating + Stok
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            "${product.rating.toStringAsFixed(1)}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            " (${product.totalRatings})",
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            "• Stok: ${product.stock}",
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 🔹 Harga
                      Text(
                        'Rp ${product.pricePerDay}/hari',
                        style: const TextStyle(
                          color: Colors.lightBlueAccent,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 10),

                      // 🔹 Deskripsi
                      Text(
                        product.description,
                        textAlign: TextAlign.justify,
                        style: const TextStyle(
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 30),

                      // 🔹 Tombol Sewa
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _showRentDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.lightBlueAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Sewa Sekarang',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.lightBlueAccent,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Rating (tetap ada, tapi tidak dipanggil di UI)
  
  void _showRatingDialog() {
    double selected = 0;
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Beri Rating Produk"),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (i) => IconButton(
                      icon: Icon(
                        i < selected ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () => setStateDialog(() => selected = i + 1),
                    ),
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (selected == 0) return;
                  await AppleService.updateRating(product.id, selected);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Terima kasih atas rating Anda! ⭐"),
                    ),
                  );
                  Navigator.pop(context);
                  setState(() {
                    product = product.copyWith(
                      rating:
                          ((product.rating * product.totalRatings) + selected) /
                          (product.totalRatings + 1),
                      totalRatings: product.totalRatings + 1,
                    );
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightBlueAccent,
                ),
                child: const Text("Kirim"),
              ),
            ],
          ),
    );
  }
}
