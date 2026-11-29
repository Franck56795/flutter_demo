import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'member_detail_screen.dart';
import 'contributions_grid_screen.dart';

class TontineDetailScreen extends StatefulWidget {
  final Map<String, dynamic> tontine;

  const TontineDetailScreen({super.key, required this.tontine});

  @override
  State<TontineDetailScreen> createState() => _TontineDetailScreenState();
}

class _TontineDetailScreenState extends State<TontineDetailScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<dynamic> members = [];
  bool isLoading = true;
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = supabase.auth.currentUser?.id;
    _checkAndAddCreatorAsAdmin();
    _fetchMembers();
  }

  Future<void> _checkAndAddCreatorAsAdmin() async {
    try {
      final tontineId = widget.tontine['id'];
      final ownerId = widget.tontine['owner_id'];

      final existing = await supabase
          .from('memberships')
          .select()
          .eq('tontine_id', tontineId)
          .eq('user_id', ownerId)
          .maybeSingle();

      if (existing == null) {
        await supabase.from('memberships').insert({
          'tontine_id': tontineId,
          'user_id': ownerId,
          'status': 'valide', 
          'position': 1, // Position 1 d'office pour l'admin fondateur
        });
      }
    } catch (e) {
      debugPrint("Erreur initialisation admin: $e");
    }
  }

  Future<void> _fetchMembers() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final tontineId = widget.tontine['id'];
      final response = await supabase
          .from('memberships')
          .select('*, profiles!inner(*)') 
          .eq('tontine_id', tontineId);

      if (!mounted) return;
      setState(() {
        members = response;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de chargement des membres : $e")),
      );
    }
  }

  void _inviteMember() {
    final String inviteCode = widget.tontine['invite_code'] ?? 'AUCUN';
    final String tontineName = widget.tontine['nom'] ?? 'Notre Tontine';
    
    final String message = 
        "Rejoins ma tontine '$tontineName' sur TontineApp ! "
        "Voici mon code d'invitation unique : *$inviteCode*. "
        "Télécharge l'application, entre ce code et attends mon approbation !";

    Share.share(message, subject: "Invitation à rejoindre ma tontine");
  }

  // Nouvelle logique : Calcule la position par ordre d'arrivée de façon 100% automatisée
  Future<void> _approveMemberAutomatically(String membershipId) async {
    setState(() => isLoading = true);
    try {
      int nextPosition = 2; // Débute à 2 car l'admin fondateur possède la place #1

      // Filtrer les positions déjà affectées aux membres validés
      List<int> takenPositions = members
          .where((m) => m['status'] == 'valide' && m['position'] != null)
          .map<int>((m) => m['position'] as int)
          .toList();

      if (takenPositions.isNotEmpty) {
        takenPositions.sort();
        // La position suivante est la valeur maximum existante + 1
        nextPosition = takenPositions.last + 1;
      }

      if (nextPosition > 50) {
        throw "La limite maximale de 50 membres pour cette tontine a été atteinte.";
      }

      // Enregistrement de la validation et attribution de sa position dans Supabase
      await supabase.from('memberships').update({
        'status': 'valide',
        'position': nextPosition,
      }).eq('id', membershipId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Membre approuvé automatiquement à la position #$nextPosition !"),
          backgroundColor: Colors.green,
        ),
      );
      _fetchMembers();
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de l'approbation : $e"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _removeMember(String membershipId) async {
    try {
      await supabase.from('memberships').delete().eq('id', membershipId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Membre retiré avec succès.")),
      );
      _fetchMembers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur : $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isAdmin = widget.tontine['owner_id'] == currentUserId;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tontine['nom'] ?? 'Détails Tontine'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: _inviteMember, tooltip: "Inviter"),
          IconButton(
            icon: const Icon(Icons.grid_view),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ContributionsGridScreen(tontineId: widget.tontine['id']),
                ),
              );
            },
            tooltip: "Grille des cotisations",
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : members.isEmpty
              ? const Center(child: Text("Aucun membre dans cette tontine."))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: members.length,
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final profile = member['profiles'] ?? {};
                    final String status = member['status'] ?? 'en_attente';
                    final int? position = member['position'];

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  profile['full_name'] ?? 'Utilisateur Anonyme',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: status == 'valide' ? Colors.green.shade100 : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      color: status == 'valide' ? Colors.green.shade800 : Colors.orange.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text("Position de bouffe : ${position ?? 'Non définie'}"),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.visibility, size: 16),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => MemberDetailScreen(
                                          memberData: member,
                                          tontineData: widget.tontine,
                                          isAdmin: isAdmin,
                                          onRemove: () => _removeMember(member['id']),
                                        ),
                                      ),
                                    ).then((_) => _fetchMembers());
                                  },
                                  label: const Text("DÉCOUVRIR"),
                                ),
                                if (status == 'en_attente' && isAdmin)
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.check_circle, size: 16, color: Colors.white),
                                    onPressed: () => _approveMemberAutomatically(member['id']),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                    label: const Text("Approuver"),
                                  ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}