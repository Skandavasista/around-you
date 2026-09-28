/// Shared input validation.
///
/// Kept in one place because the same rule is enforced from two different
/// cubits — creating an organization profile and editing it later. Neither had
/// any phone validation, so a profile could be saved with an empty or
/// part-typed number.
abstract class Validators {
  /// Indian mobile numbers are 10 digits.
  static const int phoneNumberLength = 10;

  /// Returns an error message for [phone], or null when it is acceptable.
  ///
  /// The input fields already apply `FilteringTextInputFormatter.digitsOnly`
  /// and cap the length, but formatters only constrain typing — they never
  /// stop a short or empty value being submitted, which is what was reaching
  /// the API.
  static String? phoneNumber(String? phone) {
    final value = (phone ?? '').trim();
    if (value.isEmpty) return 'Please enter your phone number';
    if (value.length != phoneNumberLength) {
      return 'Phone number must be $phoneNumberLength digits';
    }
    if (!RegExp(r'^\d+$').hasMatch(value)) {
      // Reachable when a value arrives by paste or autofill rather than
      // typing, which bypasses the digits-only formatter.
      return 'Phone number can only contain digits';
    }
    return null;
  }
}
