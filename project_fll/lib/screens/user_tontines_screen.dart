import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:project_fll/screens/tontine_detail_screen.dart';

class UserTontinesScreen extends StatefulWidget {
  final VoidCallback onCreateTontine;

  const UserTontinesScreen({super.key, required this.onCreateTontine});

  @override
  State<UserTontinesScreen> createState() => _UserTontinesScreenState();
}

class _UserTontinesScreenState extends State<UserTontinesScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _userTontines = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserTontines();
  }

  Future<void> _loadUserTontines() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Utilisateur non connecté';
        });
        return;
      }

      // 1. Récupérer les adhésions de l'utilisateur connecté
      final membershipsResponse = await _supabase
          .from('memberships')
          .select('tontine_id, status')
          .eq('user_id', user.id);

      if (!mounted) return;
      final List<dynamic> memberships = membershipsResponse;

      if (memberships.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _userTontines = [];
        });
        return;
      }

      // 2. Extraire les IDs des tontines où l'utilisateur est membre (valide, actif ou en attente)
      final List<String> tontineIds = memberships
          .where((m) =>
              m['status'] == 'valide' ||
              m['status'] == 'actif' ||
              m['status'] == 'en_attente')
          .map((m) => m['tontine_id'].toString())
          .toList();

      if (tontineIds.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _userTontines = [];
        });
        return;
      }

      // 3. Récupérer la liste des tontines correspondantes
      final tontinesResponse = await _supabase
          .from('tontines')
          .select('*')
          .filter('id', 'in', tontineIds)
          .order('created_at', ascending: false);

      if (!mounted) return;
      final List<dynamic> tontines = tontinesResponse;

      setState(() {
        _isLoading = false;
        _userTontines =
            tontines.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors du chargement: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mes Tontines',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadUserTontines,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E88E5),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : _userTontines.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.account_balance_wallet,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          const Padding(
                            padding:
                                EdgeInsets.symmetric(horizontal: 24.0),
                            child: Text(
                              'Vous n\'êtes membre d\'aucune tontine pour le moment',
                              style:
                                  TextStyle(fontSize: 16, color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: widget.onCreateTontine,
                            icon: const Icon(Icons.add),
                            label: const Text('Créer ma première tontine'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E88E5),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadUserTontines,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _userTontines.length,
                        itemBuilder: (context, index) {
                          final tontine = _userTontines[index];

                          // Formatage sécurisé de la date
                          DateTime createdAt;
                          try {
                            createdAt = DateTime.parse(
                                tontine['created_at']?.toString() ?? '');
                          } catch (_) {
                            createdAt = DateTime.now();
                          }

                          final String dateFormatee =
                              '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          tontine['name']?.toString() ??
                                              'Sans Nom',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1565C0),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5E9),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          (tontine['frequency']
                                                      ?.toString() ??
                                                  'N/A')
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  Row(
                                    children: [
                                      const Icon(Icons.monetization_on,
                                          color: Colors.orange, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${tontine['amount'] ?? 0} FCFA',
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.calendar_today,
                                              color: Colors.grey, size: 18),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Réunion : ${tontine['meeting_day'] ?? 'Non spécifié'}',
                                            style: const TextStyle(
                                                color: Colors.black87),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.blue[50],
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'Membre',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E88E5),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 15),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Créé le $dateFormatee',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 11),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  TontineDetailScreen(
                                                tontine: tontine,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.remove_red_eye,
                                            size: 16),
                                        label: const Text('Aperçu / Détails'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF1E88E5),
                                          foregroundColor: Colors.white,
                                          elevation: 1,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Code d\'accès : ${tontine['invite_code'] ?? '---'}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: widget.onCreateTontine,
        backgroundColor: const Color(0xFF1E88E5),
        child: const Icon(Icons.add),
      ),
    );
  }
}