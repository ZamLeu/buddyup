import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreateSessionScreen extends StatefulWidget {
  const CreateSessionScreen({super.key});

  @override
  State<CreateSessionScreen> createState() => _CreateSessionScreenState();
}

class _CreateSessionScreenState extends State<CreateSessionScreen> {
  final _subjectController = TextEditingController();
  final _locationController = TextEditingController();
  final _maxController = TextEditingController();
  bool _isLoading = false;

  Future<void> _create() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _subjectController.text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final userSnap = await FirebaseDatabase.instance.ref().child('users').child(user.uid).get();
      final userData = userSnap.value as Map?;
      
      final newRef = FirebaseDatabase.instance.ref().child('study_sessions').push();
      await newRef.set({
        'subject': _subjectController.text.trim(),
        'location': _locationController.text.trim(),
        'hostName': userData?['name'] ?? "Anonymous",
        'hostId': user.uid,
        'currentMembers': 1,
        'maxMembers': int.tryParse(_maxController.text) ?? 4,
        'status': 'open',
        'timerRunning': false,
        'timerPhase': 'focus',
        'phaseStartAt': 0,
        'focusDurationSec': 25 * 60,
        'breakDurationSec': 5 * 60,
        'completedFocusSessions': 0,
        'participantIds': {user.uid: true},
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Session")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: _subjectController, decoration: const InputDecoration(labelText: "Subject")),
            TextField(controller: _locationController, decoration: const InputDecoration(labelText: "Location")),
            TextField(controller: _maxController, decoration: const InputDecoration(labelText: "Max Students"), keyboardType: TextInputType.number),
            const SizedBox(height: 20),
            _isLoading ? const CircularProgressIndicator() : ElevatedButton(
              onPressed: _create,
              child: const Text("Publish"),
            )
          ],
        ),
      ),
    );
  }
}

