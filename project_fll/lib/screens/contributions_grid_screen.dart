import 'package:flutter/material.dart'; // 👈 IMPORT FONDAMENTAL AJOUTÉ
import 'package:supabase_flutter/supabase_flutter.dart';

class ContributionsGridScreen extends StatefulWidget {
  final String tontineId;
  
  // Syntaxe moderne du constructeur avec super.key à l'intérieur des accolades
  const ContributionsGridScreen({
    super.key, 
    required this.tontineId,
  });

  @override
  State<ContributionsGridScreen> createState() => _ContributionsGridScreenState(); // 👈 Type de retour State<> standardisé
}

class _ContributionsGridScreenState extends State<ContributionsGridScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> contributions = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContributions();
  }

  Future<void> _fetchContributions() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final response = await supabase
          .from('contributions')
          .select('*, memberships(profiles(full_name))')
          .eq('tontine_id', widget.tontineId);
          
      if (mounted) {
        setState(() {
          contributions = response;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // Suppression complète en base de données
  Future<void> _deleteContribution(String id) async {
    try {
      await supabase.from('contributions').delete().eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Enregistrement supprimé définitivement.")),
        );
      }
      _fetchContributions();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur de suppression: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Détection de la taille d'écran pour adapter les colonnes (2 ou 3)
    double width = MediaQuery.of(context).size.width;
    int crossAxisCount = width < 400 ? 2 : 3;

    return Scaffold(
      appBar: AppBar(title: const Text("Grille des Cotisations")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.75, // Ajustement de la hauteur des boîtes
              ),
              itemCount: contributions.length,
              itemBuilder: (context, index) {
                final item = contributions[index];
                final memberName = item['memberships']?['profiles']?['full_name'] ?? 'Membre';

                return Card(
                  color: Colors.blueGrey.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(memberName, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 5),
                            Text("${item['amount']} FCFA", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                            Text("Le: ${item['session_date']}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18, color: Colors.orange),
                              onPressed: () {
                                // Logique ou redirection vers formulaire de modification
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                              onPressed: () => _deleteContribution(item['id']),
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