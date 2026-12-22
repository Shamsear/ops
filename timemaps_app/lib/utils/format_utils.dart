import 'package:flutter/widgets.dart';

String formatTimeSafe(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '—';
  if (trimmed.length >= 5 && trimmed[2] == ':') {
    return trimmed.substring(0, 5);
  }
  return trimmed;
}

String formatShiftRange(String start, String end) {
  return '${formatTimeSafe(start)} – ${formatTimeSafe(end)}';
}

String formatRoleLabel(String role) {
  switch (role.trim().toUpperCase()) {
    case 'OPS_ADMIN':
      return 'Ops Director';
    case 'SUPERVISOR':
      return 'Supervisor';
    case 'PROMOTER':
      return 'Promoter';
    default:
      final clean = role.trim().toLowerCase().replaceAll('_', ' ');
      if (clean.isEmpty) return 'Operator';
      return '${clean[0].toUpperCase()}${clean.substring(1)}';
  }
}

String timeAwareGreeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

Duration appMotionDuration(BuildContext context, int milliseconds) {
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return reduce ? Duration.zero : Duration(milliseconds: milliseconds);
}
