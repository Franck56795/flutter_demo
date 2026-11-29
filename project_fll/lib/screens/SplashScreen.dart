import 'package:flutter/material.dart';
import 'package:project_fll/services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  void _navigateToNextScreen() async {
    // On attend 3 secondes pour laisser le grand T bleu bien visible (comme Facebook)
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // Vérification de l'état de connexion via Supabase
    final user = _authService.currentUser;

    if (user != null) {
      // Si l'utilisateur est connecté -> Direction l'accueil
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      // Si l'utilisateur n'est pas connecté -> Direction l'inscription
      Navigator.pushReplacementNamed(context, '/register');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white, // Fond blanc épuré
      body: Center(
        child: Text(
          'T',
          style: TextStyle(
            fontSize: 120, // Un très grand T
            fontWeight: FontWeight.bold,
            color: Colors.blue, // Bleu style Facebook
            letterSpacing: -5,
          ),
        ),
      ),
    );
  }
}