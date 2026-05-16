import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/session_model.dart';
import '../widgets/session_card.dart';
import 'create_session_screen.dart';
import 'session_details_screen.dart';
import 'profile_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child('study_sessions');
  String searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Lobby'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, size: 30),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              onChanged: (value) => setState(() => searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search subject...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: _dbRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: Text('No study sessions yet. Be the first to host!'));
          }

          final Map<dynamic, dynamic> data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final List<({SessionModel session, bool isJoined})> joinedSessions = [];
          final List<({SessionModel session, bool isJoined})> otherSessions = [];

          data.forEach((key, value) {
            final SessionModel session = SessionModel.fromMap(key, value);
            if (!session.subject.toLowerCase().contains(searchQuery)) return;

            final Map<dynamic, dynamic> rawMap = value as Map<dynamic, dynamic>;
            final Map<dynamic, dynamic> participants =
                (rawMap['participantIds'] as Map<dynamic, dynamic>?) ?? <dynamic, dynamic>{};
            final bool isJoined = currentUid != null && participants[currentUid] == true;

            if (isJoined) {
              joinedSessions.add((session: session, isJoined: true));
            } else {
              otherSessions.add((session: session, isJoined: false));
            }
          });

          final List<Widget> sections = [];

          if (joinedSessions.isNotEmpty) {
            sections.add(
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text('Your Joined Sessions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            );
            for (final item in joinedSessions) {
              sections.add(
                SessionCard(
                  session: item.session,
                  isJoined: item.isJoined,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SessionDetailsScreen(session: item.session),
                    ),
                  ),
                ),
              );
            }
          }

          if (otherSessions.isNotEmpty) {
            sections.add(
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text('Other Sessions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            );
            for (final item in otherSessions) {
              sections.add(
                SessionCard(
                  session: item.session,
                  isJoined: item.isJoined,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SessionDetailsScreen(session: item.session),
                    ),
                  ),
                ),
              );
            }
          }

          if (sections.isEmpty) {
            return const Center(child: Text('No matching sessions found.'));
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: sections,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreateSessionScreen()),
        ),
        label: const Text('Host Session'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}

