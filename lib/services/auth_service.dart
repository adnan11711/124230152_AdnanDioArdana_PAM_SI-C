import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';

class AuthService {
  static final _client = Supabase.instance.client;

  // ======================================================
  // 🔹 LOGIN USER
  // ======================================================
  static Future<User?> login(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password.trim(),
      );

      return response.user;
    } on AuthException catch (e) {
      throw Exception("Gagal login: ${e.message}");
    } catch (e) {
      throw Exception("Terjadi kesalahan saat login: $e");
    }
  }

  // ======================================================
  // 🔹 REGISTER USER (dan simpan password hash di tabel custom)
  // ======================================================
  static Future<User?> register(String email, String password) async {
    try {
      //  Buat akun baru di Supabase Auth
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password.trim(),
      );

      final user = response.user;
      if (user == null) {
        throw Exception("Gagal membuat user di Supabase Auth");
      }

      //  Buat hash password (gunakan bcrypt)
      final hashed = BCrypt.hashpw(password, BCrypt.gensalt());

      //  Simpan hash ke tabel custom
      await _client.from('user_hashes').insert({
        'id': user.id, // UUID user dari Supabase Auth
        'email': email,
        'password_hash': hashed,
        'created_at': DateTime.now().toIso8601String(),
      });

      return user;
    } on AuthException catch (e) {
      throw Exception("Gagal register: ${e.message}");
    } catch (e) {
      throw Exception("Terjadi kesalahan saat register: $e");
    }
  }

  // ======================================================
  // 🔹 LOGOUT USER
  // ======================================================
  static Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw Exception("Gagal logout: $e");
    }
  }
}
