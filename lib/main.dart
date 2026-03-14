import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'branding/branding_config.dart';
import 'firebase_options.dart';
import 'screens/login_page.dart';
import 'screens/main_layout.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Temporarily disabled persistence to resolve "INTERNAL ASSERTION FAILED" and infinite load issues
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const AbissPortalApp());
}

class AbissPortalApp extends StatelessWidget {
  const AbissPortalApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${BrandingConfig.clientName} - ${BrandingConfig.projectName}',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        primarySwatch: BrandingConfig.primarySwatch,
        colorScheme: const ColorScheme.dark(
          primary: BrandingConfig.primaryColor,
          secondary: BrandingConfig.secondaryColor,
        ),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme).apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        return RoleResolver(user: user);
      },
    );
  }
}

class RoleResolver extends StatefulWidget {
  final User user;
  const RoleResolver({Key? key, required this.user}) : super(key: key);

  @override
  State<RoleResolver> createState() => _RoleResolverState();
}

class _RoleResolverState extends State<RoleResolver> {
  bool _isAdmin = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(widget.user.uid);

    try {
      // Single server fetch — avoids the cache/server double-listen that
      // causes the Firestore "INTERNAL ASSERTION FAILED" error.
      final doc = await docRef.get(const GetOptions(source: Source.server));

      if (!doc.exists) {
        // First time this user is seen — create a guest record
        await docRef.set({
          'email': widget.user.email,
          'isAdmin': false,
          'registeredAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      final data = doc.data() as Map<String, dynamic>?;
      final isAdmin = data?['isAdmin'] as bool? ?? false;

      if (mounted) {
        setState(() {
          _isAdmin = isAdmin;
          _loaded = true;
        });
      }
    } catch (_) {
      // Network failure — default to Guest for safety
      if (mounted) {
        setState(() {
          _isAdmin = false;
          _loaded = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: const Color(0xFF0B101E),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/logos/projectlogo.png', height: 80,
                errorBuilder: (_, __, ___) => const Icon(Icons.change_history_rounded, size: 80, color: Colors.orange)),
              const SizedBox(height: 24),
              Text(
                BrandingConfig.projectName,
                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              const SizedBox(width: 32, height: 32,
                child: CircularProgressIndicator(color: Colors.orangeAccent, strokeWidth: 3)),
            ],
          ),
        ),
      );
    }
    // isAdmin=true → 'Admin' (full access), isAdmin=false → 'Guest' (view only)
    return MainLayout(user: widget.user, role: _isAdmin ? 'Admin' : 'Guest');
  }
}
