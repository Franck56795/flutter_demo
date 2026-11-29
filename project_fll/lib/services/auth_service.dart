import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Obtenir l'utilisateur actuel
  User? get currentUser => _supabase.auth.currentUser;

  // Inscription simple + Insertion automatique dans votre table 'profiles'
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      // 1. Création directe du compte dans l'espace Auth de Supabase
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      final user = response.user;
      
      // 2. Si l'utilisateur est créé, on l'ajoute directement dans votre table profiles
      if (user != null) {
        await _supabase.from('profiles').insert({
          'id': user.id,          // Reste identique à l'id de auth.users
          'full_name': fullName,  // Nom complet de l'utilisateur
          'phone': phoneNumber,   // Numéro de téléphone
        });

        // 3. On déconnecte l'utilisateur pour éviter les conflits de session
        await _supabase.auth.signOut();
      }
    } catch (e) {
      // Détection des messages d'erreur sous forme de texte pour éviter les bugs d'importation
      String errorMsg = e.toString();
      
      if (errorMsg.contains('already registered') || errorMsg.contains('422')) {
        throw Exception("Cette adresse e-mail est déjà associée à un compte.");
      } else if (errorMsg.contains('weak_password')) {
        throw Exception("Le mot de passe choisi est trop faible.");
      } else if (errorMsg.contains('42501') || errorMsg.contains('row-level security')) {
        throw Exception("Erreur système : Autorisation refusée sur la base de données (Vérifiez le RLS dans Supabase).");
      }
      
      throw Exception("Erreur lors de l'inscription : $errorMsg");
    }
  }

  // Connexion classique avec Email et Mot de passe
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception("Identifiants incorrects ou problème de connexion.");
    }
  }
}