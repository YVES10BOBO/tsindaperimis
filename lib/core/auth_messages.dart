import 'package:supabase_flutter/supabase_flutter.dart';

const String kNoInternetMessage = 'Reba ko ufite internet, wongere ugerageze.';
const String kWrongLoginMessage = 'Imeri cyangwa ijambobanga si byo.';
const String kEmailTakenMessage = 'Iyi imeri isanzwe ifite konti. Kanda "Injira".';

/// Supabase's errors in words a learner understands. It never says whether the
/// email or the password was the wrong one.
String authMessage(AuthException error) {
  // The request did not reach the server (or the server was busy).
  if (error is AuthRetryableFetchException) return kNoInternetMessage;

  final String text = error.message.toLowerCase();
  bool has(String part) => text.contains(part);

  switch (error.code) {
    case 'invalid_credentials':
      return kWrongLoginMessage;
    case 'email_not_confirmed':
      return 'Banza wemeze imeri yawe. Reba muri inbox no muri spam.';
    case 'user_already_exists':
    case 'email_exists':
      return kEmailTakenMessage;
    case 'over_email_send_rate_limit':
    case 'over_request_rate_limit':
      return "Wagerageje kenshi. Ongera nyuma y'iminota mike.";
    case 'weak_password':
      return "Ijambobanga rigomba kugira nibura inyuguti 8, harimo inyuguti n'umubare.";
    case 'same_password':
      return "Ijambobanga rishya rigomba gutandukana n'irya mbere.";
    case 'otp_expired':
      return 'Kode si yo cyangwa yararangiye. Ongera uyandike cyangwa usabe indi.';
    case 'email_address_invalid':
    case 'validation_failed':
      return 'Reba ko imeri wanditse ari yo.';
    case 'signup_disabled':
      return 'Kwiyandikisha ntibikora ubu. Ongera ugerageze nyuma.';
    case 'user_banned':
      return 'Iyi konti yahagaritswe. Twandikire.';
    case 'reauthentication_needed':
    case 'session_not_found':
      return 'Ongera winjire, hanyuma wongere ugerageze.';
  }

  // Older answers have no code, only the English sentence.
  if (has('invalid login credentials')) return kWrongLoginMessage;
  if (has('email not confirmed')) {
    return 'Banza wemeze imeri yawe. Reba muri inbox no muri spam.';
  }
  if (has('already registered')) return kEmailTakenMessage;
  if (has('rate limit') || has('security purposes')) {
    return "Wagerageje kenshi. Ongera nyuma y'iminota mike.";
  }
  if (has('error sending')) {
    return 'Imeri ntiyashoboye koherezwa. Ongera ugerageze nyuma.';
  }
  return 'Ntibyakunze. Ongera ugerageze.';
}
