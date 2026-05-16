import 'package:flutter/material.dart';
import '../models/session_model.dart';

class SessionCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback onTap;
  final bool isJoined;

  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    this.isJoined = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFull = session.currentMembers >= session.maxMembers;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: ListTile(
        title: Text(session.subject, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${session.location} • By ${session.hostName}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${session.currentMembers}/${session.maxMembers}'),
            Icon(
              Icons.circle,
              size: 12,
              color: isFull ? Colors.red : Colors.green,
            ),
          ],
        ),
        leading: isJoined
            ? const Icon(Icons.check_circle, color: Colors.blue)
            : const Icon(Icons.groups_outlined),
        onTap: onTap,
      ),
    );
  }
}

