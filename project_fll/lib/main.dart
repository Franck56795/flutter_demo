import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

// Remplacement par les chemins absolus recommandés
import 'package:project_fll/screens/SplashScreen.dart';
import 'package:project_fll/screens/register_screen.dart';
import 'package:project_fll/screens/login_screen.dart';
import 'package:project_fll/screens/tontine_detail_screen.dart';
import 'package:project_fll/screens/user_tontines_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://exipqzrugbvukyidyuue.supabase.co',
    publishableKey: 'sb_publishable_YE1kVDtyzghHfU0cV3eDcg_gEFCX7S1',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tontine App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/register': (context) => const RegisterScreen(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const MainNavigationController(),
      },
    );
  }
}

class MainNavigationController extends StatefulWidget {
  const MainNavigationController({super.key});

  @override
  State<MainNavigationController> createState() => _MainNavigationControllerState();
}

class _MainNavigationControllerState extends State<MainNavigationController> {
  int _currentIndex = 0;
  final _supabase = Supabase.instance.client;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _meetingDayController = TextEditingController();
  String _selectedFrequency = 'hebdomadaire';

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _meetingDayController.dispose();
    super.dispose();
  }

  String _genererCodeUnique() {
    const chars = 'A346789BCDFGHJKLMNPQRSTVWXYZ';
    return List.generate(6, (index) => chars[Random().nextInt(chars.length)]).join();
  }

  Future<String> _genererCodeUniqueVerifie() async {
    String code;
    bool existe;
    do {
      code = _genererCodeUnique();
      final res = await _supabase
          .from('tontines')
          .select('id')
          .eq('invite_code', code)
          .maybeSingle();
      existe = res != null;
    } while (existe);
    return code;
  }

  void _partagerCodeTontine(String tontineName, String code) async {
    final message = "Salut ! Rejoins ma tontine '$tontineName' sur l'application Tontine App. Code d'invitation unique : * $code *";
    final whatsappUrl = Uri.parse("https://wa.me/?text=${Uri.encodeComponent(message)}");

    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _actionCreerTontine() async {
    if (_nameController.text.isEmpty || _amountController.text.isEmpty || _meetingDayController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs obligatoires')),
      );
      return;
    }

    final int? amount = int.tryParse(_amountController.text.trim().replaceAll(',', ''));
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Montant de la cotisation invalide')),
      );
      return;
    }

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      final String inviteCode = await _genererCodeUniqueVerifie();

      final response = await _supabase.from('tontines').insert({
        'name': _nameController.text.trim(),
        'amount': amount,
        'frequency': _selectedFrequency,
        'meeting_day': _meetingDayController.text.trim(),
        'invite_code': inviteCode,
        'owner_id': user.id,
      }).select().single();

      try {
        await _supabase.from('memberships').insert({
          'tontine_id': response['id'],
          'user_id': user.id,
          'status': 'valide',
        });
      } catch (membershipError) {
        debugPrint("Erreur d'adhésion automatique RLS : $membershipError");
      }

      if (mounted) {
        Navigator.pop(context);

        messenger.showSnackBar(
          SnackBar(
            content: Text('Tontine "${_nameController.text.trim()}" enregistrée !'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'PARTAGER LE CODE',
              textColor: Colors.white,
              onPressed: () => _partagerCodeTontine(response['name'], inviteCode),
            ),
          ),
        );
      }

      _nameController.clear();
      _amountController.clear();
      _meetingDayController.clear();
      setState(() {
        _selectedFrequency = 'hebdomadaire';
      });

    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Erreur : ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _creerTontineDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.add_box, color: Color(0xFF1E88E5)),
              SizedBox(width: 10),
              Text('Nouvelle Tontine', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la tontine',
                    prefixIcon: Icon(Icons.badge),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant de la cotisation (FCFA)',
                    prefixIcon: Icon(Icons.monetization_on),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  value: _selectedFrequency,
                  decoration: const InputDecoration(
                    labelText: 'Fréquence',
                    prefixIcon: Icon(Icons.loop),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'hebdomadaire', child: Text('Hebdomadaire')),
                    DropdownMenuItem(value: 'mensuelle', child: Text('Mensuelle')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setModalState(() => _selectedFrequency = value);
                    }
                  },
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _meetingDayController,
                  decoration: const InputDecoration(
                    labelText: 'Jour de séance (ex: Dimanche)',
                    prefixIcon: Icon(Icons.calendar_today),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: _actionCreerTontine,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Créer la tontine'),
            ),
          ],
        ),
      ),
    );
  }

  String _obtenirInitiales(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return 'UU';
    List<String> mots = fullName.trim().split(' ');
    if (mots.length >= 2) {
      String prenom = mots[0].isNotEmpty ? mots[0][0] : '';
      String nom = mots[1].isNotEmpty ? mots[1][0] : '';
      return (prenom + nom).toUpperCase();
    } else {
      return fullName.length >= 2
          ? fullName.substring(0, 2).toUpperCase()
          : fullName.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      // Home tab
      SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _supabase.from('tontines').stream(primaryKey: ['id']),
                builder: (context, snapshot) {
                  int totalTontines = snapshot.data?.length ?? 0;
                  return Card(
                    color: Colors.blue[50],
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tontines actives :',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '$totalTontines',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E88E5)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Membres inscrits',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 95,
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _supabase.from('profiles').stream(primaryKey: ['id']),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final users = snapshot.data!;

                    int elementsAffiches = users.length > 4 ? 4 : users.length;
                    bool aPlusDeMembres = users.length > 4;

                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: elementsAffiches + (aPlusDeMembres ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == elementsAffiches && aPlusDeMembres) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: Colors.grey[300],
                                  child: IconButton(
                                    icon: const Icon(Icons.add, color: Colors.black87),
                                    onPressed: () {},
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text('Voir plus', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          );
                        }

                        final user = users[index];
                        final String? fullName = user['full_name'] as String?;
                        final String initiales = _obtenirInitiales(fullName);

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: const Color(0xFFBBDEFB),
                                child: Text(
                                  initiales,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D47A1), fontSize: 14),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: 65,
                                child: Text(
                                  fullName ?? 'Inconnu',
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Vos Tontines en cours',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _supabase.from('tontines').stream(primaryKey: ['id']).order('created_at', ascending: false),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final tontines = snapshot.data!;

                  if (tontines.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text('Aucune tontine créée pour le moment.', style: TextStyle(color: Colors.grey)),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: tontines.length,
                    itemBuilder: (context, index) {
                      final tontine = tontines[index];
                      final DateTime createdAt = DateTime.parse(tontine['created_at'] ?? DateTime.now().toString());
                      final String dateFormatee = "${createdAt.day}/${createdAt.month}/${createdAt.year}";

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 3,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      tontine['name'] ?? 'Sans Nom',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0)),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8F5E9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      tontine['frequency']?.toUpperCase() ?? '',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green),
                                    ),
                                  )
                                ],
                              ),
                              const Divider(height: 20),
                              Row(
                                children: [
                                  const Icon(Icons.monetization_on, color: Colors.orange, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${tontine['amount'] ?? 0} FCFA',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today, color: Colors.grey, size: 18),
                                      const SizedBox(width: 6),
                                      Text('Réunion : ${tontine['meeting_day'] ?? 'Non spécifié'}', style: const TextStyle(color: Colors.black87)),
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(height: 15),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Créé le $dateFormatee',
                                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TontineDetailScreen(
                                            tontine: tontine,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.remove_red_eye, size: 16),
                                    label: const Text('Aperçu / Détails'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1E88E5),
                                      foregroundColor: Colors.white,
                                      elevation: 1,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Code d\'accès : ${tontine['invite_code'] ?? '---'}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
      // User Tontines tab
      UserTontinesScreen(
        onCreateTontine: () {
          setState(() {
            _currentIndex = 0;
          });
          // We need to wait for the frame to be rendered before showing the dialog.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _creerTontineDialog();
          });
        },
      ),
      // Profile tab
      Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Center(child: CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40))),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[50],
                foregroundColor: Colors.red,
                minimumSize: const Size(double.infinity, 50),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
              onPressed: () async {
                await _supabase.auth.signOut();
                if (context.mounted) {
                  Navigator.of(context).pushReplacementNamed('/login');
                }
              },
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tontine App', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: pages[_currentIndex],
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _creerTontineDialog,
              backgroundColor: const Color(0xFF1E88E5),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Mes tontines'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}