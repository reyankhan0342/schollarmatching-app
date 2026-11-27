class OutreachMessage {
  const OutreachMessage({required this.id, required this.professorEmail,
    required this.subject, required this.body, required this.status,
    this.professorName = '', this.universityName = '', this.sentAt,
    this.attachCv = false});

  final int id;
  final String professorEmail, professorName, universityName, subject, body, status;
  final String? sentAt;
  final bool attachCv;

  factory OutreachMessage.fromJson(Map<dynamic, dynamic> json) => OutreachMessage(
    id: (json['id'] as num?)?.toInt() ?? 0,
    professorEmail: json['professor_email']?.toString() ?? '',
    professorName: json['professor_name']?.toString() ?? '',
    universityName: json['university_name']?.toString() ?? '',
    subject: json['subject']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    status: json['status']?.toString() ?? 'draft',
    sentAt: json['sent_at']?.toString(),
    attachCv: json['attach_cv'] == true || json['attach_cv'] == 1,
  );
}
