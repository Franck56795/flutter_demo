import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MemberDetailScreen extends StatefulWidget {
  final Map<String, dynamic> memberData;
  final Map<String, dynamic> tontineData;
  final bool isAdmin;
  final VoidCallback onRemove;

  const MemberDetailScreen({
    super.key,
    required this.memberData,
    required this.tontineData,
    required this.isAdmin,
    required this.onRemove,
  });

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  bool isLoadingCagnotte = true;
  double totalCagnotteGlobale = 0.0;
  double monTotalCotise = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchCagnotteEtCotisations();
  }

  // Calcule dynamiquement la cagnotte globale et les cotisations du membre
  Future<void> _fetchCagnotteEtCotisations() async {
    try {
      final tontineId = widget.tontineData['id'];
      final memberId = widget.memberData['member_id'] ?? widget.memberData['id'];

      // 1. Récupération de toutes les cotisations de la tontine (Cagnotte globale)
      final List<dynamic> responseGlobale = await supabase
          .from('contributions') 
          .select('amount') // Utilisation de ton champ exact 'amount'
          .eq('tontine_id', tontineId);

      double sumGlobale = 0.0;
      for (var item in responseGlobale) {
        sumGlobale += (item['amount'] ?? 0.0).toDouble();
      }

      // 2. Récupération des cotisations spécifiques de CE membre dans CETTE tontine
      final List<dynamic> responseMembre = await supabase
          .from('contributions')
          .select('amount')
          .eq('tontine_id', tontineId)
          .eq('member_id', memberId);

      double sumMembre = 0.0;
      for (var item in responseMembre) {
        sumMembre += (item['amount'] ?? 0.0).toDouble();
      }

      if (mounted) {
        setState(() {
          totalCagnotteGlobale = sumGlobale;
          monTotalCotise = sumMembre;
          isLoadingCagnotte = false;
        });
      }
    } catch (e) {
      debugPrint("Erreur lors du calcul dynamique des montants: $e");
      if (mounted) {
        setState(() => isLoadingCagnotte = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.memberData['profiles'] ?? {};
    final String fullName = profile['full_name'] ?? 'Utilisateur';
    final int position = widget.memberData['position'] ?? 1;
    final String datePayout = "31/07/2026"; // À rendre dynamique selon tes besoins de cycle

    return Scaffold(
      appBar: AppBar(
        title: Text(fullName),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Header Profil
            ListTile(
              leading: const CircleAvatar(
                radius: 30,
                child: Icon(Icons.person, size: 35),
              ),
              title: Text(
                fullName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              subtitle: Text("Tontine: ${widget.tontineData['nom'] ?? 'N/A'}"),
            ),
            const SizedBox(height: 20),
            const Divider(),

            // 1. Mon Total Cotisé (Dynamique)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Colors.green),
              title: const Text("Mon Total Cotisé"),
              trailing: isLoadingCagnotte
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
                    )
                  : Text(
                      "${monTotalCotise.toStringAsFixed(0)} FCFA",
                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
            ),

            // 2. Cagnotte Globale (Somme dynamique de tous les 'amount')
            ListTile(
              leading: const Icon(Icons.pie_chart, color: Colors.blue),
              title: const Text("Cagnotte Actuelle à Bouffer"),
              trailing: isLoadingCagnotte
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      "${totalCagnotteGlobale.toStringAsFixed(0)} FCFA",
                      style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
            ),

            // 3. Position dans le cycle
            ListTile(
              leading: const Icon(Icons.format_list_numbered, color: Colors.orange),
              title: const Text("Position dans le cycle"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("#$position", style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (widget.isAdmin)
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue, size: 18),
                      onPressed: () {
                        // Ta fonction pour modifier la position
                      },
                    ),
                ],
              ),
            ),

            // 4. Date de bénéfice
            ListTile(
              leading: const Icon(Icons.calendar_month, color: Colors.purple),
              title: const Text("Date de bénéfice\n(payout)"),
              trailing: Text(
                datePayout,
                style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
              ),
            ),

            const Spacer(),

            // Boutons d'action (Retirer / Cotiser)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.delete),
                    label: const Text("Retirer"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      // Ouvre ton formulaire ou dialogue pour ajouter une cotisation.
                      // Indice : Une fois la cotisation enregistrée en BDD, rappelle 
                      // _fetchCagnotteEtCotisations() pour rafraîchir l'écran instantanément.
                    },
                    icon: const Icon(Icons.credit_card),
                    label: const Text("Cotiser"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}