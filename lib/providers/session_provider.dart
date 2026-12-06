import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/payslip_repository.dart';
import '../services/api_constants.dart';
import '../services/barom_api.dart';
import '../services/response_cache.dart';
import '../services/session_generation.dart';
import 'attendance_provider.dart';
import 'leave_provider.dart';
import 'outside_work_provider.dart';
import 'payslip_provider.dart';

final sessionProvider = StateProvider<bool>((ref) => false);

Future<void> refreshSession(WidgetRef ref) async {
  final api = BaromApi();
  final token = await api.storage.read(key: ApiConstants.tokenKey);
  ref.read(sessionProvider.notifier).state = token != null && token.isNotEmpty;
}

void setSession(WidgetRef ref, bool loggedIn) {
  // Requests still running for the old session drop their answers.
  SessionGeneration.bump();
  // Screens saved on the phone belong to one user: start every login and
  // logout empty. (Cleared in memory at once; the file follows.)
  ResponseCache.clear();
  // Downloaded payslip PDFs hold salaries: remove them too (never throws).
  unawaited(PayslipRepository.clearDownloads());
  ref.read(sessionProvider.notifier).state = loggedIn;
  if (!loggedIn) {
    // Drop the previous user's data so the next login starts clean.
    ref.invalidate(attendanceStatusProvider);
    ref.invalidate(attendanceHistoryProvider);
    ref.invalidate(leaveProvider);
    ref.invalidate(outsideWorkProvider);
    ref.invalidate(payslipListProvider);
    ref.invalidate(payslipDetailProvider);
  }
}
