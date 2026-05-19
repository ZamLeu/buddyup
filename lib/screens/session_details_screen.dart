import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/session_model.dart';

class SessionDetailsScreen extends StatefulWidget {
  final SessionModel session;
  const SessionDetailsScreen({super.key, required this.session});

  @override
  State<SessionDetailsScreen> createState() => _SessionDetailsScreenState();
}

class _SessionDetailsScreenState extends State<SessionDetailsScreen> {
  late final DatabaseReference _sessionRef;
  bool _isAdvancingPhase = false;

  @override
  void initState() {
    super.initState();
    _sessionRef = FirebaseDatabase.instance
        .ref()
        .child('study_sessions')
        .child(widget.session.id!);
  }

  Future<void> _joinSession(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final bool confirmed = await _confirmAction(
      title: 'Join Session?',
      message: 'You will be added to this study session.',
      confirmText: 'Join',
    );
    if (!confirmed) return;

    try {
      final DataSnapshot snap = await _sessionRef.get();
      if (snap.value == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session no longer exists.')),
        );
        return;
      }

      final Map<String, dynamic> currentData = Map<String, dynamic>.from(
        snap.value as Map,
      );
      final Map<String, dynamic> participants =
          currentData['participantIds'] != null
          ? Map<String, dynamic>.from(currentData['participantIds'] as Map)
          : <String, dynamic>{};
      final Map<String, dynamic> removedParticipants =
          currentData['removedParticipantIds'] != null
          ? Map<String, dynamic>.from(
              currentData['removedParticipantIds'] as Map,
            )
          : <String, dynamic>{};
      final int current = currentData['currentMembers'] ?? 0;
      final int max = currentData['maxMembers'] ?? 0;

      if (removedParticipants[user.uid] == true) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You were removed by host and cannot rejoin this session.',
            ),
          ),
        );
        return;
      }

      if (participants[user.uid] == true) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are already in this session.')),
        );
        return;
      }

      if (current >= max) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to join. Group might be full.')),
        );
        return;
      }

      await _sessionRef.runTransaction((Object? sessionData) {
        if (sessionData == null) return Transaction.abort();

        final Map<String, dynamic> data = Map<String, dynamic>.from(
          sessionData as Map,
        );
        final int currentMembers = data['currentMembers'] ?? 0;
        final int maxMembers = data['maxMembers'] ?? 0;
        final Map<String, dynamic> participantMap =
            data['participantIds'] != null
            ? Map<String, dynamic>.from(data['participantIds'] as Map)
            : <String, dynamic>{};
        final Map<String, dynamic> removedMap =
            data['removedParticipantIds'] != null
            ? Map<String, dynamic>.from(data['removedParticipantIds'] as Map)
            : <String, dynamic>{};

        if (removedMap[user.uid] == true ||
            participantMap[user.uid] == true ||
            currentMembers >= maxMembers) {
          return Transaction.abort();
        }

        participantMap[user.uid] = true;
        data['participantIds'] = participantMap;
        data['currentMembers'] = currentMembers + 1;
        return Transaction.success(data);
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully joined the session!')),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to join. Group might be full.')),
      );
    }
  }

  Future<void> _leaveSession(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final bool confirmed = await _confirmAction(
      title: 'Leave Session?',
      message: 'You will be removed from this study session.',
      confirmText: 'Leave',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await _sessionRef.runTransaction((Object? sessionData) {
        if (sessionData == null) return Transaction.abort();

        final Map<String, dynamic> data = Map<String, dynamic>.from(
          sessionData as Map,
        );
        final Map<String, dynamic> participants = data['participantIds'] != null
            ? Map<String, dynamic>.from(data['participantIds'] as Map)
            : <String, dynamic>{};

        if (participants[user.uid] != true) {
          return Transaction.success(data);
        }

        participants.remove(user.uid);
        final int current = data['currentMembers'] ?? 0;
        data['currentMembers'] = current > 0 ? current - 1 : 0;
        data['participantIds'] = participants;
        return Transaction.success(data);
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('You left this session.')));
      Navigator.pop(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to leave session. Try again.')),
      );
    }
  }

  Future<void> _removeParticipant({
    required String userId,
    required String hostId,
  }) async {
    if (userId == hostId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Host cannot be removed from their own session.'),
        ),
      );
      return;
    }

    final bool confirmed = await _confirmAction(
      title: 'Remove Participant?',
      message: 'This user will be removed from the study session.',
      confirmText: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;

    await _sessionRef.runTransaction((Object? sessionData) {
      if (sessionData == null) return Transaction.abort();

      final Map<String, dynamic> data = Map<String, dynamic>.from(
        sessionData as Map,
      );
      final Map<String, dynamic> participants = data['participantIds'] != null
          ? Map<String, dynamic>.from(data['participantIds'] as Map)
          : <String, dynamic>{};

      if (participants[userId] != true) {
        return Transaction.success(data);
      }

      participants.remove(userId);
      final Map<String, dynamic> removedParticipants =
          data['removedParticipantIds'] != null
          ? Map<String, dynamic>.from(data['removedParticipantIds'] as Map)
          : <String, dynamic>{};
      removedParticipants[userId] = true;
      final int current = data['currentMembers'] ?? 0;
      data['currentMembers'] = current > 0 ? current - 1 : 0;
      data['participantIds'] = participants;
      data['removedParticipantIds'] = removedParticipants;
      return Transaction.success(data);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Participant removed.')));
  }

  Future<void> _startPomodoro() async {
    final bool confirmed = await _confirmAction(
      title: 'Start Study Session?',
      message: 'Pomodoro timer will start for everyone in this session.',
      confirmText: 'Start',
    );
    if (!confirmed) return;

    await _sessionRef.update({
      'status': 'active',
      'timerRunning': true,
      'timerPhase': 'focus',
      'phaseStartAt': ServerValue.timestamp,
      'pausedRemainingSec': 0,
    });
  }

  Future<void> _editPomodoroSettings({
    required int currentFocusSec,
    required int currentBreakSec,
    required bool timerRunning,
  }) async {
    if (timerRunning) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pause timer first before editing durations.'),
        ),
      );
      return;
    }

    final TextEditingController focusController = TextEditingController(
      text: (currentFocusSec ~/ 60).toString(),
    );
    final TextEditingController breakController = TextEditingController(
      text: (currentBreakSec ~/ 60).toString(),
    );

    final bool? shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Pomodoro'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: focusController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Focus minutes'),
              ),
              TextField(
                controller: breakController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Break minutes'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave != true) return;
    if (!mounted) return;

    final int? focusMin = int.tryParse(focusController.text.trim());
    final int? breakMin = int.tryParse(breakController.text.trim());

    if (focusMin == null ||
        breakMin == null ||
        focusMin <= 0 ||
        breakMin <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid minutes (more than 0).'),
        ),
      );
      return;
    }

    final bool confirmed = await _confirmAction(
      title: 'Apply New Timer?',
      message:
          'This will update Pomodoro duration for everyone in this session.',
      confirmText: 'Apply',
    );
    if (!confirmed) return;

    await _sessionRef.update({
      'focusDurationSec': focusMin * 60,
      'breakDurationSec': breakMin * 60,
      'timerPhase': 'focus',
      'phaseStartAt': 0,
      'timerRunning': false,
      'pausedRemainingSec': 0,
      'completedFocusSessions': 0,
      'status': 'open',
    });

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Pomodoro settings updated.')));
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    String confirmText = 'Confirm',
    bool isDestructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: isDestructive
                  ? ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    )
                  : null,
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(confirmText),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _togglePause(bool currentlyRunning) async {
    final bool confirmed = await _confirmAction(
      title: currentlyRunning ? 'Pause Timer?' : 'Resume Timer?',
      message: currentlyRunning
          ? 'This will pause the timer for everyone in this session.'
          : 'This will resume the timer for everyone in this session.',
      confirmText: currentlyRunning ? 'Pause' : 'Resume',
    );
    if (!confirmed) return;

    final DataSnapshot snap = await _sessionRef.get();
    if (snap.value == null) return;
    final Map<String, dynamic> data = Map<String, dynamic>.from(
      snap.value as Map,
    );

    final String phase = data['timerPhase'] ?? 'focus';
    final int phaseDuration = phase == 'focus'
        ? (data['focusDurationSec'] ?? 1500)
        : (data['breakDurationSec'] ?? 300);
    final int phaseStartAt = data['phaseStartAt'] ?? 0;
    final int pausedRemainingSec = data['pausedRemainingSec'] ?? 0;

    if (currentlyRunning) {
      final int remaining = _remainingSeconds(
        timerRunning: true,
        phaseStartAt: phaseStartAt,
        phaseDuration: phaseDuration,
      );
      await _sessionRef.update({
        'timerRunning': false,
        'pausedRemainingSec': remaining,
      });
    } else {
      final int remaining = pausedRemainingSec > 0
          ? pausedRemainingSec
          : phaseDuration;
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      final int resumedPhaseStartAt =
          nowMs - ((phaseDuration - remaining) * 1000);
      await _sessionRef.update({
        'timerRunning': true,
        'phaseStartAt': resumedPhaseStartAt,
        'pausedRemainingSec': 0,
      });
    }
  }

  Future<void> _resetPomodoro() async {
    final bool confirmed = await _confirmAction(
      title: 'Reset Pomodoro?',
      message: 'This will reset the timer cycle for everyone in this session.',
      confirmText: 'Reset',
      isDestructive: true,
    );
    if (!confirmed) return;

    await _sessionRef.update({
      'timerRunning': false,
      'timerPhase': 'focus',
      'phaseStartAt': 0,
      'pausedRemainingSec': 0,
      'completedFocusSessions': 0,
      'status': 'open',
    });
  }

  Future<void> _advancePhase(Map<String, dynamic> data) async {
    if (_isAdvancingPhase) return;
    _isAdvancingPhase = true;

    final bool isFocus = (data['timerPhase'] ?? 'focus') == 'focus';
    final int completed = data['completedFocusSessions'] ?? 0;

    try {
      await _sessionRef.update({
        'timerPhase': isFocus ? 'break' : 'focus',
        'phaseStartAt': ServerValue.timestamp,
        'timerRunning': true,
        'pausedRemainingSec': 0,
        'completedFocusSessions': isFocus ? completed + 1 : completed,
      });
    } finally {
      _isAdvancingPhase = false;
    }
  }

  String _formatTime(int totalSeconds) {
    final int m = totalSeconds ~/ 60;
    final int s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int _remainingSeconds({
    required bool timerRunning,
    required int phaseStartAt,
    required int phaseDuration,
    int pausedRemainingSec = 0,
  }) {
    if (!timerRunning) {
      if (pausedRemainingSec > 0) {
        return pausedRemainingSec.clamp(0, phaseDuration);
      }
      return phaseDuration;
    }
    if (phaseStartAt <= 0) return phaseDuration;

    final int now = DateTime.now().millisecondsSinceEpoch;
    final int elapsedSec = ((now - phaseStartAt) / 1000).floor();
    return (phaseDuration - elapsedSec).clamp(0, phaseDuration);
  }

  Future<Map<String, String>> _loadParticipantNames({
    required List<String> participantIds,
    required String hostId,
    required String hostName,
  }) async {
    final Map<String, String> names = <String, String>{};

    for (final String uid in participantIds) {
      try {
        final DataSnapshot nameSnap = await FirebaseDatabase.instance
            .ref()
            .child('users')
            .child(uid)
            .child('name')
            .get();
        final String? fetchedName = nameSnap.value?.toString();

        if (fetchedName != null && fetchedName.trim().isNotEmpty) {
          names[uid] = fetchedName.trim();
        } else if (uid == hostId && hostName.trim().isNotEmpty) {
          names[uid] = hostName.trim();
        } else {
          names[uid] =
              'User (${uid.substring(0, uid.length >= 6 ? 6 : uid.length)})';
        }
      } catch (_) {
        if (uid == hostId && hostName.trim().isNotEmpty) {
          names[uid] = hostName.trim();
        } else {
          names[uid] =
              'User (${uid.substring(0, uid.length >= 6 ? 6 : uid.length)})';
        }
      }
    }
    return names;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Session Details',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _sessionRef.onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final raw = snapshot.data?.snapshot.value;
            if (raw == null) {
              return const Center(child: Text('Session no longer exists.'));
            }

            final data = Map<String, dynamic>.from(raw as Map);
            final String subject = data['subject'] ?? '';
            final String location = data['location'] ?? '';
            final String hostName = data['hostName'] ?? '';
            final String hostId = data['hostId'] ?? '';
            final int currentMembers = data['currentMembers'] ?? 0;
            final int maxMembers = data['maxMembers'] ?? 0;
            final bool isFull = currentMembers >= maxMembers;
            final bool isHost = currentUser?.uid == hostId;
            final Map<String, dynamic> participants =
                data['participantIds'] != null
                ? Map<String, dynamic>.from(data['participantIds'] as Map)
                : <String, dynamic>{};
            final Map<String, dynamic> removedParticipants =
                data['removedParticipantIds'] != null
                ? Map<String, dynamic>.from(
                    data['removedParticipantIds'] as Map,
                  )
                : <String, dynamic>{};
            final bool isJoined =
                currentUser?.uid != null &&
                participants[currentUser!.uid] == true;
            final bool isRemovedByHost =
                currentUser?.uid != null &&
                removedParticipants[currentUser!.uid] == true;

            final bool timerRunning = data['timerRunning'] ?? false;
            final String phase = data['timerPhase'] ?? 'focus';
            final int phaseStartAt = data['phaseStartAt'] ?? 0;
            final int focusDurationSec = data['focusDurationSec'] ?? 1500;
            final int breakDurationSec = data['breakDurationSec'] ?? 300;
            final int pausedRemainingSec = data['pausedRemainingSec'] ?? 0;
            final int completedFocusSessions =
                data['completedFocusSessions'] ?? 0;
            final int phaseDuration = phase == 'focus'
                ? focusDurationSec
                : breakDurationSec;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(label: Text('Location: $location')),
                  const SizedBox(height: 16),
                  Text(
                    'Hosted by: $hostName',
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text('Availability: $currentMembers / $maxMembers students'),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.blueGrey.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 18,
                              color: Color(0xFF1E88E5),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Participants',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${participants.length} members',
                              style: TextStyle(color: Colors.blueGrey.shade600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FutureBuilder<Map<String, String>>(
                          future: _loadParticipantNames(
                            participantIds:
                                participants.keys.cast<String>().toList()
                                  ..sort(),
                            hostId: hostId,
                            hostName: hostName,
                          ),
                          builder: (context, namesSnap) {
                            final List<String> participantIds =
                                participants.keys.cast<String>().toList()
                                  ..sort();

                            if (participantIds.isEmpty) {
                              return const Text('No participants yet.');
                            }

                            final Map<String, String> names =
                                namesSnap.data ?? <String, String>{};
                            return Column(
                              children: participantIds.map((participantId) {
                                final String displayName =
                                    names[participantId] ?? 'User';
                                final bool isParticipantHost =
                                    participantId == hostId;

                                return Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blueGrey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: const Color(
                                          0xFF1E88E5,
                                        ).withValues(alpha: 0.12),
                                        child: Icon(
                                          isParticipantHost
                                              ? Icons.workspace_premium_rounded
                                              : Icons.person_outline_rounded,
                                          color: const Color(0xFF1E88E5),
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              displayName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              isParticipantHost
                                                  ? 'Host'
                                                  : 'Member',
                                              style: TextStyle(
                                                color: Colors.blueGrey.shade600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isHost && !isParticipantHost)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.person_remove,
                                            color: Colors.red,
                                          ),
                                          tooltip: 'Remove user',
                                          onPressed: () => _removeParticipant(
                                            userId: participantId,
                                            hostId: hostId,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            phase == 'focus'
                                ? 'Focus Session'
                                : 'Break Session',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: phase == 'focus'
                                  ? Colors.blue
                                  : Colors.green,
                            ),
                          ),
                          const SizedBox(height: 10),
                          StreamBuilder<int>(
                            stream: Stream<int>.periodic(
                              const Duration(seconds: 1),
                              (tick) => tick,
                            ),
                            initialData: 0,
                            builder: (context, _) {
                              final int remaining = _remainingSeconds(
                                timerRunning: timerRunning,
                                phaseStartAt: phaseStartAt,
                                phaseDuration: phaseDuration,
                                pausedRemainingSec: pausedRemainingSec,
                              );

                              if (remaining == 0 && timerRunning) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  _advancePhase(data);
                                });
                              }

                              return Text(
                                _formatTime(remaining),
                                style: const TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Completed focus sessions: $completedFocusSessions',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isHost && !timerRunning && phaseStartAt == 0)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _startPomodoro,
                            icon: const Icon(Icons.play_circle_fill_rounded),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                              elevation: 2,
                              shadowColor: const Color(
                                0xFF1E88E5,
                              ).withValues(alpha: 0.35),
                            ),
                            label: const Text('Start Study Session'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _editPomodoroSettings(
                              currentFocusSec: focusDurationSec,
                              currentBreakSec: breakDurationSec,
                              timerRunning: timerRunning,
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Edit Timer'),
                          ),
                        ),
                      ],
                    ),
                  if (isHost && !timerRunning && phaseStartAt == 0)
                    const SizedBox(height: 12),
                  if (isHost && phaseStartAt > 0) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _togglePause(timerRunning),
                            icon: Icon(
                              timerRunning
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded,
                            ),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                              elevation: 2,
                              shadowColor: const Color(
                                0xFF1E88E5,
                              ).withValues(alpha: 0.35),
                            ),
                            label: Text(
                              timerRunning ? 'Pause Timer' : 'Resume Timer',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetPomodoro,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Reset'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _editPomodoroSettings(
                        currentFocusSec: focusDurationSec,
                        currentBreakSec: breakDurationSec,
                        timerRunning: timerRunning,
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text('Edit Timer Durations'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isHost)
                    ElevatedButton.icon(
                      onPressed: () => _endSession(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        elevation: 2,
                        shadowColor: Colors.red.withValues(alpha: 0.35),
                      ),
                      icon: const Icon(Icons.power_settings_new_rounded),
                      label: const Text(
                        'End Session (Host)',
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  else
                    Column(
                      children: [
                        ElevatedButton.icon(
                          onPressed: (isJoined || isRemovedByHost)
                              ? null
                              : (isFull ? null : () => _joinSession(context)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                (isFull || isJoined || isRemovedByHost)
                                ? Colors.grey
                                : Colors.blue,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 52),
                            elevation: 2,
                            shadowColor: const Color(
                              0xFF1E88E5,
                            ).withValues(alpha: 0.35),
                          ),
                          icon: Icon(
                            isRemovedByHost
                                ? Icons.block_rounded
                                : (isJoined
                                      ? Icons.check_circle_rounded
                                      : Icons.group_add_rounded),
                          ),
                          label: Text(
                            isRemovedByHost
                                ? 'Removed By Host'
                                : (isJoined
                                      ? 'Already Joined'
                                      : (isFull ? 'Session Full' : 'Join Now')),
                          ),
                        ),
                        if (isJoined) ...[
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () => _leaveSession(context),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Leave Session'),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _endSession(BuildContext context) async {
    final bool confirmed = await _confirmAction(
      title: 'End Session?',
      message:
          'This will close the session for everyone and remove it from the lobby.',
      confirmText: 'End Session',
      isDestructive: true,
    );
    if (!confirmed) return;

    await _sessionRef.remove();
    if (context.mounted) Navigator.pop(context);
  }
}
