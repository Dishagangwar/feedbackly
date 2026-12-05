/// Pure validation rules. Each returns an error message, or null when valid.
abstract final class Validators {
  static const int maxName = 80;
  static const int maxEmail = 254;
  static const int maxContact = 20;
  static const int maxTitle = 100;
  static const int maxDescription = 4000;
  static const int minDescription = 10;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _phoneSeparators = RegExp(r'[\s\-()]');
  static final RegExp _phone = RegExp(r'^\+?\d{7,15}$');

  static String? name(String value) => _length(value, 'Name', 2, maxName);

  static String? email(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'Email is required';
    if (text.length > maxEmail || !_email.hasMatch(text)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? contact(String value) {
    final text = value.trim().replaceAll(_phoneSeparators, '');
    if (text.isEmpty) return 'Contact number is required';
    if (!_phone.hasMatch(text)) return 'Enter a valid phone number';
    return null;
  }

  static String? title(String value) => _length(value, 'Title', 4, maxTitle);

  static String? description(String value) =>
      _length(value, 'Description', minDescription, maxDescription);

  static String? device(String value) => _length(value, 'Device', 2, 160);

  static String? _length(String value, String label, int min, int max) {
    final length = value.trim().length;
    if (length == 0) return '$label is required';
    if (length < min) return '$label needs at least $min characters';
    if (length > max) return '$label must be under $max characters';
    return null;
  }
}
