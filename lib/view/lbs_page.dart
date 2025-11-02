import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class LbsPage extends StatefulWidget {
  const LbsPage({super.key});

  @override
  State<LbsPage> createState() => _LbsPageState();
}

class _LbsPageState extends State<LbsPage> {
  final MapController _mapController = MapController();

  final LatLng storeLocation = const LatLng(-7.762154223522036, 110.40930483264958);

  LatLng? userLocation;
  double? distanceToStore;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  // 🔹 Ambil lokasi pengguna dan hitung jarak ke toko

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Cek apakah layanan lokasi aktif
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aktifkan layanan lokasi dulu ya 🌍')),
      );
      return;
    }

    // Cek izin lokasi
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin lokasi ditolak ❌')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin lokasi ditolak permanen. Aktifkan dari Settings ⚙️'),
        ),
      );
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    final LatLng userLatLng = LatLng(position.latitude, position.longitude);

    // Hitung jarak pengguna ke toko
    final Distance distance = const Distance();
    final double meters = distance(userLatLng, storeLocation);

    setState(() {
      userLocation = userLatLng;
      distanceToStore = meters;
      _loading = false;
    });

    // Fokuskan kamera ke posisi pengguna
    _mapController.move(userLatLng, 15);
  }

  //  BUILD UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lokasi AdnRent Store"),
        backgroundColor: const Color.fromRGBO(144, 202, 249, 1),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: "Perbarui Lokasi",
            onPressed: _determinePosition,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.lightBlueAccent),
            )
          : FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: userLocation ?? storeLocation,
                initialZoom: 15,
              ),
              children: [
                //  Lapisan peta
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: 'com.example.projekpam2',
                ),

                // Marker pengguna & toko
                MarkerLayer(
                  markers: [
                    // Marker toko AdnRent
                    Marker(
                      width: 120,
                      height: 120,
                      point: storeLocation,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.location_on,
                              color: Colors.redAccent, size: 40),
                          Text(
                            "AdnRent Store",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Marker posisi pengguna
                    if (userLocation != null)
                      Marker(
                        width: 100,
                        height: 100,
                        point: userLocation!,
                        child: Column(
                          children: const [
                            Icon(Icons.my_location,
                                color: Color.fromRGBO(144, 202, 249, 1), size: 30),
                            Text(
                              "Kamu",
                              style: TextStyle(
                                color: Colors.blueAccent,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: distanceToStore != null
          ? Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Text(
                "Jarak ke AdnRent Store: ${distanceToStore!.toStringAsFixed(1)} M",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : null,
    );
  }
}
