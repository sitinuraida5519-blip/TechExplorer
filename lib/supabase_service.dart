import 'package:supabase_flutter/supabase_flutter.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.className,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String className;
  final String role;

  bool get isAdmin => role == 'admin';
}

abstract interface class AuthService {
  Future<AppUser> signIn(String email, String password);
  Future<bool> signUp({
    required String name,
    required String email,
    required String className,
    required String password,
  });
  Future<void> signOut();
}

abstract interface class AdminUserService {
  Future<void> deleteUser(String userId);
}

class SupabaseService implements AuthService, AdminUserService {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  SupabaseClient? _client;

  SupabaseClient? get client => _client;
  bool get isInitialized => _client != null;

  Future<void> initialize() async {
    if (_url.isEmpty || _publishableKey.isEmpty) {
      throw StateError(
        'Supabase config belum tersedia. Jalankan aplikasi dengan '
        '--dart-define-from-file=supabase.json.',
      );
    }
    await Supabase.initialize(url: _url, publishableKey: _publishableKey);
    _client = Supabase.instance.client;
  }

  @override
  Future<AppUser> signIn(String email, String password) async {
    final client = _requireClient();
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final authUser = response.user;
    if (authUser == null) {
      throw StateError('Supabase tidak mengembalikan pengguna yang login.');
    }

    final profile = await client
        .from('profiles')
        .select('id, name, email, class_name, role')
        .eq('id', authUser.id)
        .maybeSingle();
    if (profile == null) {
      await client.auth.signOut();
      throw StateError(
        'Profil akun tidak ditemukan. Pastikan schema Supabase sudah dipasang.',
      );
    }

    return AppUser(
      id: profile['id'] as String,
      name: profile['name'] as String,
      email: profile['email'] as String,
      className: profile['class_name'] as String,
      role: profile['role'] as String,
    );
  }

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String className,
    required String password,
  }) async {
    final response = await _requireClient().auth.signUp(
      email: email,
      password: password,
      data: {'name': name, 'class_name': className},
    );
    if (response.user == null) {
      throw StateError('Supabase tidak berhasil membuat akun.');
    }
    return response.session == null;
  }

  @override
  Future<void> signOut() async {
    await _requireClient().auth.signOut();
  }

  @override
  Future<void> deleteUser(String userId) async {
    await _requireClient().rpc(
      'admin_delete_user',
      params: {'target_user_id': userId},
    );
  }

  Future<List<Map<String, dynamic>>> loadProfiles() async {
    final rows = await _requireClient()
        .from('profiles')
        .select('id, name, email, class_name, role')
        .order('name');
    return rows
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  SupabaseClient _requireClient() =>
      _client ?? (throw StateError('Supabase belum diinisialisasi.'));
}

final SupabaseService supabaseService = SupabaseService();
