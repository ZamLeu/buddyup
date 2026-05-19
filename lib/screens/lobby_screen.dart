import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/session_model.dart';
import 'create_session_screen.dart';
import 'session_details_screen.dart';
import 'profile_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child(
    'study_sessions',
  );
  String searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;
    final DatabaseReference? userNameRef = currentUid == null
        ? null
        : FirebaseDatabase.instance
              .ref()
              .child('users')
              .child(currentUid)
              .child('name');

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<DataSnapshot>(
          future: userNameRef?.get(),
          builder: (context, snapshot) {
            final String userName =
                (snapshot.data?.value?.toString().trim().isNotEmpty ?? false)
                ? snapshot.data!.value.toString().trim()
                : 'Buddy';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Hi, $userName',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Study Lobby',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blueGrey.shade600,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_rounded, size: 30),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(76),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              onChanged: (value) =>
                  setState(() => searchQuery = value.toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search by subject...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _dbRef.onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
              return const Center(
                child: Text('No study sessions yet. Be the first to host!'),
              );
            }

            final Map<dynamic, dynamic> data =
                snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            final List<({SessionModel session, bool isJoined})> joinedSessions =
                [];
            final List<({SessionModel session, bool isJoined})> otherSessions =
                [];

            data.forEach((key, value) {
              final SessionModel session = SessionModel.fromMap(key, value);
              if (!session.subject.toLowerCase().contains(searchQuery)) return;

              final Map<dynamic, dynamic> rawMap =
                  value as Map<dynamic, dynamic>;
              final Map<dynamic, dynamic> participants =
                  (rawMap['participantIds'] as Map<dynamic, dynamic>?) ??
                  <dynamic, dynamic>{};
              final bool isJoined =
                  currentUid != null && participants[currentUid] == true;

              if (isJoined) {
                joinedSessions.add((session: session, isJoined: true));
              } else {
                otherSessions.add((session: session, isJoined: false));
              }
            });

            final List<Widget> sections = [];

            if (joinedSessions.isNotEmpty) {
              sections.add(
                _sectionTitle(
                  'Your Joined Sessions',
                  Icons.verified_user_rounded,
                ),
              );
              for (final item in joinedSessions) {
                sections.add(
                  _SessionCard(
                    session: item.session,
                    isJoined: item.isJoined,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SessionDetailsScreen(session: item.session),
                      ),
                    ),
                  ),
                );
              }
            }

            if (otherSessions.isNotEmpty) {
              sections.add(_sectionTitle('Other Sessions', Icons.hub_rounded));
              for (final item in otherSessions) {
                sections.add(
                  _SessionCard(
                    session: item.session,
                    isJoined: item.isJoined,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SessionDetailsScreen(session: item.session),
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
              padding: const EdgeInsets.only(bottom: 90),
              children: sections,
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateSessionScreen()),
        ),
        label: const Text('Host Session'),
        icon: const Icon(Icons.add_circle_outline_rounded),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF1E88E5)),
          const SizedBox(width: 6),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback onTap;
  final bool isJoined;

  const _SessionCard({
    required this.session,
    required this.onTap,
    required this.isJoined,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFull = session.currentMembers >= session.maxMembers;
    final Color statusColor = isFull
        ? Colors.red
        : (isJoined ? const Color(0xFF1E88E5) : const Color(0xFF26A69A));

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withValues(alpha: 0.12),
                child: Icon(
                  isJoined ? Icons.verified_rounded : Icons.groups_rounded,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.subject,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${session.location}  •  ${session.hostName}',
                      style: TextStyle(color: Colors.blueGrey.shade700),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${session.currentMembers}/${session.maxMembers}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isFull ? 'Full' : (isJoined ? 'Joined' : 'Open'),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
