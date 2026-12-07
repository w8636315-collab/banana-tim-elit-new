import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

const appName = 'BANANA TIM ELIT';
const ownerUid = String.fromEnvironment('OWNER_UID');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const BananaApp());
}

class BananaApp extends StatelessWidget {
  const BananaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080D19),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF18D5E8),
          brightness: Brightness.dark,
        ),
        cardColor: const Color(0xFF121E31),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }
        if (!snapshot.hasData) return const LoginPage();
        return MemberGate(user: snapshot.data!);
      },
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class MemberGate extends StatelessWidget {
  final User user;
  const MemberGate({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const StatusPage(
            title: 'Akun belum terdaftar',
            message: 'Profil akun belum tersedia. Hubungi owner Banana Tim Elit.',
          );
        }
        final data = snapshot.data!.data()!;
        final status = data['status'] ?? 'pending';
        final role = data['role'] ?? 'member';

        if (user.uid == ownerUid || role == 'owner') {
          return const OwnerDashboard();
        }
        if (status != 'approved') {
          return StatusPage(
            title: 'Menunggu persetujuan',
            message: 'Pendaftaran kamu sudah diterima. Tunggu owner memeriksa akunmu.',
            showLogout: true,
          );
        }
        return MemberDashboard(user: user, username: data['username'] ?? 'Anggota', memberId: data['memberId'] ?? 'BTE-${user.uid.substring(0, 8).toUpperCase()}');
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  String get authAlias => '${username.text.trim().toLowerCase()}@bananatimelit.app';

  Future<void> login() async {
    setState(() { busy = true; error = null; });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: authAlias,
        password: password.text,
      );
    } on FirebaseAuthException catch (e) {
      setState(() => error = authMessage(e));
    } catch (_) {
      setState(() => error = 'Tidak dapat masuk. Periksa koneksi internet.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { username.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.emoji_food_beverage, color: Color(0xFFFFD329), size: 64),
          const SizedBox(height: 12),
          const Text(appName, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFFFFD329))),
          const Text('Masuk ke akun anggota', textAlign: TextAlign.center),
          const SizedBox(height: 28),
          TextField(controller: username, textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: true,
            decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline), border: OutlineInputBorder())),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 12),
            child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
          const SizedBox(height: 18),
          FilledButton(onPressed: busy ? null : login,
            child: busy ? const CircularProgressIndicator() : const Text('LOGIN')),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())),
            child: const Text('Belum punya akun? Daftar sekarang')),
        ],
      )),
    )),
  );
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final username = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> register() async {
    final u = username.text.trim().toLowerCase();
    final p = password.text;
    final n = name.text.trim();
    if (!RegExp(r'^[a-z0-9_]{4,20}$').hasMatch(u)) {
      setState(() => error = 'Username 4–20 karakter: huruf kecil, angka, atau garis bawah.');
      return;
    }
    if (p.length < 8) {
      setState(() => error = 'Password minimal 8 karakter.');
      return;
    }
    if (n.isEmpty) {
      setState(() => error = 'Nama lengkap wajib diisi.');
      return;
    }
    setState(() { busy = true; error = null; });
    UserCredential? credential;
    try {
      credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: '$u@bananatimelit.app',
        password: p,
      );
      final uid = credential.user!.uid;
      final memberId = 'BTE-${uid.substring(0, 8).toUpperCase()}';
      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final usernameRef = db.collection('usernames').doc(u);
        final userRef = db.collection('users').doc(uid);
        final existing = await tx.get(usernameRef);
        if (existing.exists) throw Exception('Username sudah digunakan.');
        tx.set(usernameRef, {'uid': uid});
        tx.set(userRef, {
          'uid': uid,
          'memberId': memberId,
          'username': u,
          'displayName': n,
          'role': 'member',
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pendaftaran berhasil. Akun menunggu persetujuan owner.')),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = authMessage(e));
      if (credential?.user != null) await credential!.user!.delete();
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      if (credential?.user != null) {
        await credential!.user!.delete();
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { username.dispose(); password.dispose(); name.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pendaftaran anggota')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Text('Buat akun Banana Tim Elit', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama lengkap', border: OutlineInputBorder())),
      const SizedBox(height: 14),
      TextField(controller: username, autocorrect: false, decoration: const InputDecoration(labelText: 'Buat username', helperText: '4–20 karakter; huruf kecil, angka, garis bawah', border: OutlineInputBorder())),
      const SizedBox(height: 14),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Buat password', helperText: 'Minimal 8 karakter', border: OutlineInputBorder())),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      const SizedBox(height: 18),
      FilledButton(onPressed: busy ? null : register, child: busy ? const CircularProgressIndicator() : const Text('DAFTAR')),
      const SizedBox(height: 8),
      const Text('Setelah daftar, akun dapat login untuk melihat status menunggu persetujuan.'),
    ]),
  );
}

class StatusPage extends StatelessWidget {
  final String title;
  final String message;
  final bool showLogout;
  const StatusPage({super.key, required this.title, required this.message, this.showLogout = false});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.hourglass_top_rounded, color: Color(0xFFFFD329), size: 58),
        const SizedBox(height: 18),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
        if (showLogout) TextButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('Keluar')),
      ],
    ))),
  );
}

class OwnerDashboard extends StatelessWidget {
  const OwnerDashboard({super.key});

  Future<void> setMemberStatus(String uid, String status) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({'status': status});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('BANANA OWNER'), actions: [
      IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout)),
    ]),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        final pending = docs.where((d) => d.data()['status'] == 'pending').toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text('Total anggota: ${docs.length}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text('Menunggu persetujuan: ${pending.length}'),
          const SizedBox(height: 18),
          const Text('PENDAFTARAN MENUNGGU', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFFD329))),
          if (pending.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Belum ada pendaftaran baru.')),
          ...pending.map((d) {
            final data = d.data();
            return Card(child: ListTile(
              title: Text(data['displayName'] ?? 'Tanpa nama'),
              subtitle: Text('ID: ${data['memberId'] ?? d.id}  •  @${data['username'] ?? '-'}'),
              trailing: Wrap(spacing: 4, children: [
                IconButton(tooltip: 'Tolak', onPressed: () => setMemberStatus(d.id, 'rejected'), icon: const Icon(Icons.close, color: Colors.redAccent)),
                IconButton(tooltip: 'Setujui', onPressed: () => setMemberStatus(d.id, 'approved'), icon: const Icon(Icons.check_circle, color: Colors.greenAccent)),
              ]),
            ));
          }),
          const SizedBox(height: 22),
          const Text('SEMUA ANGGOTA', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFFD329))),
          ...docs.map((d) {
            final data = d.data();
            return Card(child: ListTile(
              title: Text(data['displayName'] ?? 'Anggota'),
              subtitle: Text('ID: ${data['memberId'] ?? d.id} • @${data['username'] ?? '-'} • ${data['status'] ?? '-'}'),
            ));
          }),
        ]);
      },
    ),
  );
}

class MemberDashboard extends StatelessWidget {
  final User user;
  final String username;
  final String memberId;
  const MemberDashboard({super.key, required this.user, required this.username, required this.memberId});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('BANANA TIM ELIT'), actions: [
      IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout)),
    ]),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('tasks').where('active', isEqualTo: true).snapshots(),
      builder: (context, snapshot) {
        final tasks = snapshot.data?.docs ?? [];
        return ListView(padding: const EdgeInsets.all(18), children: [
          Text('Halo, $username!', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('ID anggota: $memberId', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Komisi hanya dicatat setelah tugas promosi yang sah diperiksa dan diverifikasi owner. Tidak ada jaminan penghasilan.'))),
          const SizedBox(height: 12),
          const Text('TUGAS TERSEDIA', style: TextStyle(color: Color(0xFFFFD329), fontWeight: FontWeight.bold)),
          if (snapshot.connectionState == ConnectionState.waiting) const LinearProgressIndicator(),
          if (tasks.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('Belum ada tugas tersedia.')),
          ...tasks.map((d) => Card(child: ListTile(
            title: Text(d.data()['title'] ?? 'Tugas promosi'),
            subtitle: Text(d.data()['description'] ?? ''),
            trailing: Text('Rp ${d.data()['commission'] ?? 0}'),
          ))),
        ]);
      },
    ),
  );
}

String authMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Username atau password salah.';
    case 'email-already-in-use':
      return 'Username sudah digunakan.';
    case 'weak-password':
      return 'Password terlalu mudah. Gunakan minimal 8 karakter.';
    case 'network-request-failed':
      return 'Koneksi internet bermasalah.';
    default:
      return e.message ?? 'Terjadi kesalahan autentikasi.';
  }
}
