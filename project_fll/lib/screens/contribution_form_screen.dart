import 'package:flutter/material.dart'; 
import 'package:supabase_flutter/supabase_flutter.dart';

class ContributionFormScreen extends StatefulWidget {
  final String memberId;
  final String tontineId;

  const ContributionFormScreen({
    super.key, 
    required this.memberId, 
    required this.tontineId,
  });

  @override
  State<ContributionFormScreen> createState() => _ContributionFormScreenState(); 
}

class _ContributionFormScreenState extends State<ContributionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool isSubmitting = false;

  Future<void> _submitContribution() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSubmitting = true);
    final supabase = Supabase.instance.client;
    final currentAdminId = supabase.auth.currentUser?.id;
    final String todayDate = DateTime.now().toIso8601String().substring(0, 10);

    try {
      // 1. Vérification côté Front-end avant insertion
      final existingContribution = await supabase
          .from('contributions')
          .select()
          .eq('tontine_id', widget.tontineId)
          .eq('member_id', widget.memberId)
          .eq('session_date', todayDate)
          .maybeSingle();

      if (existingContribution != null) {
        throw 'Cet utilisateur a déjà cotisé pour cette séance aujourd\'hui.';
      }

      // 2. Insertion en base de données
      await supabase.from('contributions').insert({
        'tontine_id': widget.tontineId,
        'member_id': widget.memberId,
        'amount': int.parse(_amountController.text),
        'session_date': todayDate,
        'note': _noteController.text,
        'recorded_by': currentAdminId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Cotisation enregistrée avec succès !"),
            backgroundColor: Colors.green,
          ),
        );
        // On retourne 'true' pour notifier l'écran précédent qu'un changement a eu lieu
        Navigator.pop(context, true); 
      }
    } catch (e) {
      setState(() => isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().contains('unique_member_session_contribution') 
                ? "Cet utilisateur a déjà cotisé pour cette séance." 
                : e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Formulaire de Contribution"),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Montant cotisé (FCFA)", 
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.money),
                ),
                validator: (val) => val == null || val.isEmpty ? "Veuillez entrer un montant" : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: "Note / Motif (Optionnel)", 
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                ),
              ),
              const SizedBox(height: 30),
              isSubmitting
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      icon: const Icon(Icons.save, color: Colors.white),
                      onPressed: _submitContribution,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: Colors.green,
                      ),
                      label: const Text("Soumettre la Cotisation", style: TextStyle(color: Colors.white, fontSize: 16)),
                    )
            ],
          ),
        ),
      ),
    );
  }
}