/// Common misspellings of popular email providers. Only these exact domains are
/// questioned, so work and school addresses (and real providers such as
/// mail.com or ymail.com) are never touched.
const Map<String, String> _typos = <String, String>{
  'gmial.com': 'gmail.com',
  'gmai.com': 'gmail.com',
  'gmil.com': 'gmail.com',
  'gmal.com': 'gmail.com',
  'gamil.com': 'gmail.com',
  'gnail.com': 'gmail.com',
  'gmaill.com': 'gmail.com',
  'gmail.co': 'gmail.com',
  'gmail.con': 'gmail.com',
  'gmail.cm': 'gmail.com',
  'gmail.om': 'gmail.com',
  'gmail.comm': 'gmail.com',
  'gmail.cim': 'gmail.com',
  'gmail.vom': 'gmail.com',
  'gmail.rw': 'gmail.com',
  'gmailcom': 'gmail.com',
  'yaho.com': 'yahoo.com',
  'yahooo.com': 'yahoo.com',
  'yhoo.com': 'yahoo.com',
  'yahoo.con': 'yahoo.com',
  'yahoo.co': 'yahoo.com',
  'hotmial.com': 'hotmail.com',
  'hotmai.com': 'hotmail.com',
  'hotmail.con': 'hotmail.com',
  'hotmail.co': 'hotmail.com',
  'outlok.com': 'outlook.com',
  'outlook.con': 'outlook.com',
  'outlook.co': 'outlook.com',
  'icloud.con': 'icloud.com',
  'icloud.co': 'icloud.com',
};

/// The address the person probably meant, or null when nothing looks wrong.
String? suggestEmail(String email) {
  final String text = email.trim().toLowerCase();
  final int at = text.lastIndexOf('@');
  if (at < 1) return null;
  final String? domain = _typos[text.substring(at + 1)];
  return domain == null ? null : '${text.substring(0, at)}@$domain';
}
