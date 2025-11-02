// main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

// 🔹 Import halaman dan service
import 'services/notif_service.dart'; // ✅ Service notifikasi
import 'view/login_page.dart';
import 'view/home_page.dart';
import 'view/rental_history_page.dart'; // ✅ Tambahkan ini!

/// Plugin notifikasi global (dipakai di foreground)
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔹 Load .env
  await dotenv.load(fileName: "assets/.env");
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];

  // 🔹 Inisialisasi Supabase (jika tersedia)
  if (supabaseUrl != null && supabaseAnonKey != null) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  } else {
    debugPrint('⚠️ .env tidak lengkap. Supabase tidak diinisialisasi.');
  }

  // ✅ Tambahkan listener session Supabase
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    final event = data.event;
    if (event == AuthChangeEvent.signedIn) {
      debugPrint("✅ User berhasil login — session aktif");
    } else if (event == AuthChangeEvent.signedOut) {
      debugPrint("👋 User logout");
    } else if (event == AuthChangeEvent.tokenRefreshed) {
      debugPrint("🔁 Token diperbarui otomatis oleh Supabase");
    }
  });

  // 🔹 Timezone (wajib untuk schedule/zonedSchedule)
  tz.initializeTimeZones();

  // 🔹 Inisialisasi notifikasi bawaan FlutterLocalNotifications
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);
  await flutterLocalNotificationsPlugin.initialize(initSettings);

  // 🔹 Inisialisasi NotifService (file notif_service.dart)
  await NotifService.init();

  // 🔹 Minta izin notifikasi (Android 13+) via permission_handler
  final notifStatus = await Permission.notification.status;
  if (!notifStatus.isGranted) {
    await Permission.notification.request();
  }

  // 🔹 Inisialisasi Alarm Manager
  await AndroidAlarmManager.initialize();

  // 🔹 Jalankan aplikasi
  runApp(const MyApp());
}

final supabase = Supabase.instance.client;

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _loading = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final session = supabase.auth.currentSession;
    setState(() {
      _loggedIn = session != null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: CircularProgressIndicator(color: Colors.lightBlueAccent),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AdnRent Store',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.lightBlueAccent,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.lightBlueAccent,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),

      // ✅ Route tambahan
      routes: {
        '/rentalHistory': (context) => const RentalHistoryPage(),
      },

      // ✅ Cek session dulu (auto login)
      home: _loggedIn ? const HomePage() : const LoginPage(),
    );
  }
}
