bool isValidEmail(String v) {
  final r = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  return r.hasMatch(v);
}

/// Return null if age is valid (>=18), otherwise an error message.
String? validateDob({required int dd, required int mm, required int yyyy}) {
  if (dd < 1 || dd > 31 || mm < 1 || mm > 12 || yyyy < 1900) return 'Invalid date';
  final DateTime dob;
  try {
    dob = DateTime(yyyy, mm, dd);
    if (dob.day != dd || dob.month != mm) return 'Invalid date';
  } catch (_) {
    return 'Invalid date';
  }
  return validateDobDate(dob);
}

/// Validate a calendar-picked date of birth.
String? validateDobDate(DateTime dob) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final birth = DateTime(dob.year, dob.month, dob.day);
  if (birth.isAfter(today)) return 'Invalid date';
  int age = today.year - birth.year;
  if (today.month < birth.month ||
      (today.month == birth.month && today.day < birth.day)) {
    age--;
  }
  if (age < 18) return 'You must be 18+ to use AmoraLiv';
  if (age > 100) return 'Please enter a valid date of birth';
  return null;
}
