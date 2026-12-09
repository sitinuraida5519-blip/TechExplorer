import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/supabase_service.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService({this.signInError});

  final String? signInError;
  final List<Map<String, String>> registeredUsers = [];

  @override
  Future<AppUser> signIn(String email, String password) async {
    if (signInError != null) throw StateError(signInError!);
    if (email.isEmpty || password.isEmpty) {
      throw StateError('Email atau password salah.');
    }
    return AppUser(
      id: 'test-student-id',
      name: 'Siswa Bebas',
      email: email,
      className: 'XI RPL',
      role: 'student',
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String className,
    required String password,
  }) async {
    registeredUsers.add({
      'name': name,
      'email': email,
      'className': className,
      'password': password,
    });
    return false;
  }
}

class _FakeAdminUserService implements AdminUserService {
  final List<String> deletedUserIds = [];

  @override
  Future<void> deleteUser(String userId) async {
    deletedUserIds.add(userId);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    adminSession.clear();
    users.clear();
  });

  testWidgets('student home shows the eight computer-learning categories', (
    tester,
  ) async {
    final history = MaterialHistoryStore(userEmail: 'siswa@example.com');
    await history.load();
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          userName: 'Siswa',
          userEmail: 'siswa@example.com',
          userClass: 'X TJKT 1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengenalan Komputer'), findsWidgets);
    expect(find.text('Hardware (Perangkat Keras)'), findsWidgets);
    expect(find.text('Software (Perangkat Lunak)'), findsWidgets);
    expect(find.text('Sistem Operasi'), findsWidgets);
    expect(find.text('Perangkat Input dan Output'), findsWidgets);
    expect(find.text('Dasar Jaringan Komputer'), findsWidgets);
    expect(find.text('Perangkat Jaringan'), findsWidgets);
    expect(find.text('Istilah-Istilah Komputer'), findsWidgets);
    expect(find.text('Quiz'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    history.dispose();
  });

  testWidgets('admin dashboard remains protected without an admin session', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AdminDashboard()));

    expect(find.text('Akses admin diperlukan'), findsOneWidget);
    expect(find.text('Kelola Kategori'), findsNothing);
  });

  testWidgets('admin can delete a user after confirmation', (tester) async {
    adminSession.authenticate();
    users.add({
      'id': 'user-to-delete',
      'name': 'Siswa Contoh',
      'email': 'siswa@example.com',
      'class': 'X TKJ 1',
      'role': 'student',
    });
    final adminUserService = _FakeAdminUserService();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AdminUserPage(adminUserService: adminUserService)),
      ),
    );
    await tester.tap(find.byTooltip('Hapus pengguna'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus pengguna?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('confirm-delete-user')));
    await tester.pumpAndSettle();

    expect(adminUserService.deletedUserIds, ['user-to-delete']);
    expect(users, isEmpty);
    expect(find.text('Belum ada pengguna.'), findsOneWidget);
  });

  testWidgets('admin can add and persist a learning category', (tester) async {
    adminSession.authenticate();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AdminCategoryPage())),
    );
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Keamanan Komputer');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      categoryData.map((item) => item['name']),
      contains('Keamanan Komputer'),
    );
    expect(await categoryStore.load(), contains('Keamanan Komputer'));
  });

  test('material store preserves data across reloads', () async {
    final catalog = [
      MaterialData(
        id: 'test-motherboard',
        title: 'Motherboard',
        category: 'Hardware (Perangkat Keras)',
        description: 'Papan utama komputer.',
        content: 'Menghubungkan komponen komputer.',
        importantPoints: 'Komponen utama.',
        icon: Icons.developer_board,
      ),
    ];
    expect(await materialCatalogStore.save(catalog), isTrue);
    final restored = await materialCatalogStore.load();
    expect(restored, hasLength(1));
    expect(restored!.single.title, 'Motherboard');
    expect(restored.single.category, 'Hardware (Perangkat Keras)');
  });

  testWidgets('student login opens the computer dictionary home', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginPage(authService: _FakeAuthService())),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email-field')),
      'siswa@gmail.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('login-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Siswa Bebas'), findsOneWidget);
    expect(find.text('Kategori Materi'), findsOneWidget);
    expect(adminSession.isAuthenticated, isFalse);
  });

  testWidgets('login explains when a registered email is unconfirmed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          authService: _FakeAuthService(signInError: 'email_not_confirmed'),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email-field')),
      'akun.baru@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      'password pilihan',
    );
    await tester.tap(find.byKey(const ValueKey('login-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Email belum dikonfirmasi'), findsOneWidget);
  });

  testWidgets('registration accepts an account without a class', (
    tester,
  ) async {
    final authService = _FakeAuthService();
    await tester.pumpWidget(
      MaterialApp(home: RegisterPage(authService: authService)),
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-name-field')),
      'Nama Bebas',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-email-field')),
      'akun.baru@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password-field')),
      'password pilihan',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('register-button')));
    await tester.tap(find.byKey(const ValueKey('register-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Registrasi Berhasil'), findsOneWidget);
    expect(
      find.text(
        'Akun berhasil dibuat. Silakan login dengan email dan password yang '
        'baru didaftarkan.',
      ),
      findsOneWidget,
    );
    expect(authService.registeredUsers, hasLength(1));
    expect(
      authService.registeredUsers.single['email'],
      'akun.baru@example.com',
    );
    expect(authService.registeredUsers.single['className'], isEmpty);
    expect(authService.registeredUsers.single['password'], 'password pilihan');
  });
}
