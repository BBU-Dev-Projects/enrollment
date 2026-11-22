/// Uses the device's local time for the home screen greeting.
String timeGreeting(DateTime time) {
  if (time.hour < 12) return 'Good morning,';
  if (time.hour < 17) return 'Good afternoon,';
  return 'Good evening,';
}
