class SessionModel {
  String? id;
  String subject;
  String location;
  String hostName;
  String hostId;
  int currentMembers;
  int maxMembers;
  String status;

  SessionModel({
    this.id,
    required this.subject,
    required this.location,
    required this.hostName,
    required this.hostId,
    required this.currentMembers,
    required this.maxMembers,
    this.status = 'open',
  });

  // Convert Firebase Map to SessionModel
  factory SessionModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return SessionModel(
      id: id,
      subject: map['subject'] ?? '',
      location: map['location'] ?? '',
      hostName: map['hostName'] ?? '',
      hostId: map['hostId'] ?? '',
      currentMembers: map['currentMembers'] ?? 0,
      maxMembers: map['maxMembers'] ?? 0,
      status: map['status'] ?? 'open',
    );
  }

  // Convert SessionModel to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'location': location,
      'hostName': hostName,
      'hostId': hostId,
      'currentMembers': currentMembers,
      'maxMembers': maxMembers,
      'status': status,
    };
  }
}