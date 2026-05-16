import 'package:flutter/material.dart';
import 'package:buddyup/models/session_model.dart';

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
    final Color statusColor = isFull ? Colors.red : (isJoined ? const Color(0xFF1E88E5) : const Color(0xFF26A69A));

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
                child: Icon(isJoined ? Icons.verified_rounded : Icons.groups_rounded, color: statusColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.subject, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('${session.location}  •  ${session.hostName}', style: TextStyle(color: Colors.blueGrey.shade700)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${session.currentMembers}/${session.maxMembers}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text(isFull ? 'Full' : (isJoined ? 'Joined' : 'Open'), style: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 12)),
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

