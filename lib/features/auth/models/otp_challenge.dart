/// An ephemeral email verification challenge. Never persist OTP digits.
class OtpChallenge {
  const OtpChallenge({required this.id, required this.maskedEmail,
    required this.expiresAt});

  final String id;
  final String maskedEmail;
  final DateTime expiresAt;

  factory OtpChallenge.fromJson(Map<dynamic, dynamic> data) {
    final id = data['challenge_id']?.toString() ?? '';
    if (id.isEmpty) throw const FormatException('Missing OTP challenge ID.');
    final seconds = (data['expires_in'] as num?)?.toInt() ?? 300;
    return OtpChallenge(
      id: id,
      maskedEmail: data['email_masked']?.toString() ?? 'your email',
      expiresAt: DateTime.now().add(Duration(seconds: seconds)),
    );
  }
}
