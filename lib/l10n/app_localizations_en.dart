// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'BAROM.ME';

  @override
  String get signInToAccount => 'Sign in to your account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign In';

  @override
  String get pleaseEnterEmailAndPassword => 'Please enter email and password';

  @override
  String get loginFailed => 'Login failed';

  @override
  String get attendance => 'Attendance';

  @override
  String get leaves => 'Leaves';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get khmer => 'Khmer';

  @override
  String get telegram => 'Telegram';

  @override
  String get connectTelegramForNotifications =>
      'Connect Telegram for notifications';

  @override
  String get theme => 'Theme';

  @override
  String get lightMode => 'Light mode';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get systemTheme => 'System default';

  @override
  String get attendanceTemplate => 'Attendance screen template';

  @override
  String get classicTemplate => 'Classic';

  @override
  String get punchFirstTemplate => 'Check-in first';

  @override
  String get compactTemplate => 'Compact';

  @override
  String get sessionsTemplate => 'Sessions list';

  @override
  String get complete => 'Complete';

  @override
  String get working => 'Working';

  @override
  String get notYet => 'Not yet';

  @override
  String get signOut => 'Sign Out';

  @override
  String get appLock => 'App Lock';

  @override
  String get lockAppWithPinAndBiometrics => 'Lock app with PIN and biometrics';

  @override
  String get pinLabel => 'PIN';

  @override
  String get pinAndBiometricsLabel => 'PIN + biometrics';

  @override
  String get changePin => 'Change PIN';

  @override
  String get useFaceFingerprint => 'Use Face / Fingerprint';

  @override
  String get noBiometricsAvailable => 'No biometrics available on this device';

  @override
  String get manageBiometrics => 'Add / manage fingerprint or face';

  @override
  String get openPhoneSecurityToEnroll =>
      'Open your phone\'s security settings to enroll';

  @override
  String get disableAppLock => 'Disable App Lock?';

  @override
  String get disableAppLockMessage =>
      'Your PIN and biometric setting will be removed.';

  @override
  String get cancel => 'Cancel';

  @override
  String get disable => 'Disable';

  @override
  String get ok => 'OK';

  @override
  String get addFingerprintOrFace => 'Add fingerprint or face';

  @override
  String get iosEnrollInstructions =>
      'On iOS, enroll your biometrics here:\n\nSettings → Face ID & Passcode (or Touch ID & Passcode) → Enroll a Face / Fingerprint.';

  @override
  String get androidEnrollInstructions =>
      'Open your phone\'s Settings → Security → Fingerprint (or Face Unlock) and follow the on-screen steps to enroll.';

  @override
  String get setAppLockPin => 'Set App Lock PIN';

  @override
  String get confirmPin => 'Confirm PIN';

  @override
  String get chooseFourDigitPin => 'Choose a 4-digit PIN to lock this app';

  @override
  String get reenterSamePin => 'Re-enter the same PIN to confirm';

  @override
  String get pinsDoNotMatch => 'PINs do not match. Try again.';

  @override
  String get delete => 'Delete';

  @override
  String get appIsLocked => 'BAROM.ME is locked';

  @override
  String get placeFingerToUnlock => 'Place your finger to unlock';

  @override
  String get enterPinOrUseBiometrics => 'Enter your PIN or use biometrics';

  @override
  String get enterPinToUnlock => 'Enter your PIN to unlock';

  @override
  String get incorrectPin => 'Incorrect PIN. Try again.';

  @override
  String get biometricAuthenticationFailed =>
      'Biometric authentication failed. Use your PIN.';

  @override
  String get notRecognizedTapToRetry => 'Not recognized. Tap to try again.';

  @override
  String get reAddFingerprintHint =>
      'Not recognizing? Re-add your fingerprint in Settings → Security → Fingerprint.';

  @override
  String get scanning => 'Scanning...';

  @override
  String get enterPinInstead => 'Enter PIN instead';

  @override
  String get forgotPin => 'Forgot PIN?';

  @override
  String get tapAgainToSignOutResetPin => 'Tap again to sign out & reset PIN';

  @override
  String get connectTelegram => 'Connect Telegram';

  @override
  String get connected => 'Connected';

  @override
  String get retry => 'Retry';

  @override
  String get somethingWentWrong => 'Something went wrong.';

  @override
  String get couldNotOpenTelegram => 'Could not open Telegram. Try again.';

  @override
  String get telegramConnected => 'Telegram Connected';

  @override
  String get telegramConnectedDescription =>
      'You\'ll receive leave status updates and notifications via Telegram.';

  @override
  String get openTelegramAndLink => 'Open Telegram & Link';

  @override
  String get failedToDisconnect => 'Failed to disconnect';

  @override
  String get telegramBotNotConfigured =>
      'Telegram bot not configured by your company.';

  @override
  String get disconnectTelegram => 'Disconnect Telegram';

  @override
  String get disconnectTelegramTitle => 'Disconnect Telegram?';

  @override
  String get disconnectTelegramMessage =>
      'Your Telegram account will be unlinked. You can reconnect later with another account.';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get linkTelegramDescription =>
      'Link your Telegram account to receive notifications about your leave requests.';

  @override
  String get afterOpeningTelegramInstruction =>
      'After opening Telegram, press Start on the chat with our bot to link your account. Return here and your status will update automatically.';

  @override
  String get myAttendance => 'My Attendance';

  @override
  String get todaysLocation => 'Today\'s Location';

  @override
  String get showTodaysLocation => 'Show today\'s location';

  @override
  String get showTodaysLocationSubtitle => 'Map on the attendance screen';

  @override
  String get history => 'History';

  @override
  String get allDates => 'All dates';

  @override
  String get clear => 'Clear';

  @override
  String get failedToGetLocation => 'Failed to get location';

  @override
  String get myLeaves => 'My Leaves';

  @override
  String get noLeaveRequestsYet => 'No leave requests yet';

  @override
  String get tapPlusToCreateOne => 'Tap + to create one';

  @override
  String get leaveBalance => 'Leave balance';

  @override
  String get entitled => 'Entitled';

  @override
  String get remaining => 'Remaining';

  @override
  String get failedToRefresh => 'Could not refresh';

  @override
  String get cancelLeave => 'Cancel Leave';

  @override
  String areYouSureCancelLeave(Object leaveType) {
    return 'Are you sure you want to cancel the $leaveType request?';
  }

  @override
  String get leaveRequestCancelled => 'Leave request cancelled';

  @override
  String get failedToCancel => 'Failed to cancel';

  @override
  String get yesCancel => 'Yes, Cancel';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get pending => 'Pending';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get inReview => 'In Review';

  @override
  String get submitted => 'Submitted';

  @override
  String get newLeaveRequest => 'New Leave Request';

  @override
  String get leaveTypeRequired => 'Leave Type *';

  @override
  String get dateRangeRequired => 'Date Range *';

  @override
  String get reasonRequired => 'Reason *';

  @override
  String get phoneOrEmailOptional => 'Phone number or email (optional)';

  @override
  String get selectLeaveType => 'Select leave type';

  @override
  String get select => 'Select';

  @override
  String get startDate => 'Start Date';

  @override
  String get endDate => 'End Date';

  @override
  String get contactDuringLeave => 'Contact During Leave';

  @override
  String get morning => 'Morning';

  @override
  String get afternoon => 'Afternoon';

  @override
  String get halfDay => 'Half Day';

  @override
  String get enterReasonForLeave => 'Enter reason for leave';

  @override
  String get pleaseSelectLeaveType => 'Please select a leave type';

  @override
  String get pleaseSelectStartDate => 'Please select start date';

  @override
  String get pleaseSelectEndDate => 'Please select end date';

  @override
  String get pleaseEnterReason => 'Please enter a reason';

  @override
  String get leaveRequestSubmitted => 'Leave request submitted successfully';

  @override
  String get submitRequest => 'Submit Request';

  @override
  String get leaveDetails => 'Leave Details';

  @override
  String get leaveRequest => 'Leave Request';

  @override
  String get details => 'Details';

  @override
  String get dateRange => 'Date Range';

  @override
  String get status => 'Status';

  @override
  String get reason => 'Reason';

  @override
  String get leaveType => 'Leave Type';

  @override
  String get contact => 'Contact';

  @override
  String get attachment => 'Attachment';

  @override
  String get adminRemark => 'Admin Remark';

  @override
  String get areYouSure => 'Are you sure?';

  @override
  String get cancelThisRequest => 'Cancel This Request';

  @override
  String get leaveCancelled => 'Leave cancelled';

  @override
  String get outsideWork => 'Outside Work';

  @override
  String get myOutsideWork => 'My Outside Work';

  @override
  String get newOutsideWorkRequest => 'New Outside Work Request';

  @override
  String get noOutsideWorkRequestsYet => 'No outside work requests yet';

  @override
  String get cancelOutsideWorkRequest => 'Cancel Outside Work Request';

  @override
  String areYouSureCancelOutsideWork(Object dates) {
    return 'Are you sure you want to cancel the outside work request for $dates?';
  }

  @override
  String get outsideWorkRequestCancelled => 'Outside work request cancelled';

  @override
  String get outsideWorkAutoApproved => 'Approved automatically';

  @override
  String get outsideWorkSubmittedForApproval => 'Submitted for approval';

  @override
  String outsideWorkAllowedUntil(Object date) {
    return 'Outside work allowed until $date';
  }

  @override
  String get requestOutsideWork => 'Request outside work';

  @override
  String get endDateOptional => 'End date (optional)';

  @override
  String get enterReasonForOutsideWork => 'e.g. client visit, field work';

  @override
  String get outsideWorkHint =>
      'While approved, you can clock in and out outside your branch location.';

  @override
  String get changePassword => 'Change password';

  @override
  String get changePasswordSubtitle => 'Update the password you use to sign in';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get passwordRulesHint =>
      'At least 8 characters, different from your current password.';

  @override
  String get fillAllPasswordFields => 'Please fill in all three fields.';

  @override
  String get passwordTooShort =>
      'The new password must be at least 8 characters.';

  @override
  String get passwordsDoNotMatch => 'The new passwords do not match.';

  @override
  String get passwordMustBeDifferent =>
      'The new password must be different from the current one.';

  @override
  String get currentPasswordIncorrect => 'Your current password is incorrect.';

  @override
  String get passwordChanged =>
      'Password changed. Other devices have been signed out.';

  @override
  String get tooManyAttemptsTryLater =>
      'Too many attempts. Please wait a minute and try again.';

  @override
  String get checkConnectionTryAgain =>
      'Could not reach the server. Check your connection and try again.';

  @override
  String get showPasswords => 'Show passwords';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version of the app is no longer supported. Install the new version to keep using it.';

  @override
  String get updateNow => 'Update now';

  @override
  String updateAvailable(String version) {
    return 'A new version ($version) is available.';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateAskHr => 'Ask your HR team for the new version of the app.';

  @override
  String get updateCheckAgain => 'Check again';

  @override
  String get wrongEmailOrPassword => 'Wrong email or password.';

  @override
  String get filterAllStatuses => 'All statuses';

  @override
  String get filterAllTypes => 'All types';

  @override
  String get filterAllDates => 'All dates';

  @override
  String get filterThisMonth => 'This month';

  @override
  String get filterLastMonth => 'Last month';

  @override
  String get filterCustomRange => 'Custom range…';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get noRequestsMatchFilters => 'No requests match these filters';

  @override
  String get changePasswordUnavailable =>
      'Changing your password is not available yet. Please try again later.';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String get evening => 'Evening';

  @override
  String get night => 'Night';

  @override
  String get reminders => 'Reminders';

  @override
  String get remindersFooter =>
      'Uses your shift times. A reminder is skipped once you have punched.';

  @override
  String get reminderCheckInLabel => 'Check-in reminder';

  @override
  String get reminderCheckOutLabel => 'Check-out reminder';

  @override
  String get reminderWhen => 'When';

  @override
  String reminderMinutesBefore(int minutes) {
    return '$minutes min before';
  }

  @override
  String reminderMinutesAfter(int minutes) {
    return '$minutes min after';
  }

  @override
  String get reminderCheckInNowTitle => 'Time to check in';

  @override
  String reminderCheckInNowBody(String session, String time) {
    return '$session check-in time: $time';
  }

  @override
  String get reminderMissedCheckInTitle => 'Did you forget to check in?';

  @override
  String reminderMissedCheckInBody(String session, String time, int minutes) {
    return '$session check-in was at $time — $minutes min ago';
  }

  @override
  String get reminderMissedCheckOutTitle => 'Did you forget to check out?';

  @override
  String reminderMissedCheckOutBody(String session, String time, int minutes) {
    return '$session check-out was at $time — $minutes min ago';
  }

  @override
  String get reminderAtTime => 'At the time';

  @override
  String get reminderSound => 'Sound';

  @override
  String get reminderSoundAndVibrate => 'Sound and vibrate';

  @override
  String get reminderVibrateOnly => 'Vibrate only';

  @override
  String get reminderSilent => 'Silent';

  @override
  String get reminderOnTime => 'On-time reminders';

  @override
  String get reminderOnTimeSubtitle =>
      'Allow \"Alarms & reminders\" so reminders are not late';

  @override
  String get reminderBlocked =>
      'Notifications are turned off for BAROM.ME. Allow them in the phone\'s settings.';

  @override
  String get reminderChannelName => 'Check-in reminders';

  @override
  String get reminderCheckInTitle => 'Time to check in soon';

  @override
  String reminderCheckInBody(String session, String time, int minutes) {
    return '$session check-in at $time — in $minutes min';
  }

  @override
  String get reminderCheckOutTitle => 'Time to check out';

  @override
  String reminderCheckOutBody(String session, String time, int minutes) {
    return '$session check-out at $time — in $minutes min';
  }

  @override
  String reminderCheckOutNowBody(String session, String time) {
    return '$session check-out time: $time';
  }

  @override
  String get reminderOnTimeDialogTitle => 'Allow on-time reminders?';

  @override
  String get reminderOnTimeDialogBody =>
      'Without \"Alarms & reminders\", Android may show a reminder up to an hour late. Allow it on the next screen.';

  @override
  String get reminderAllow => 'Allow';

  @override
  String get reminderNotNow => 'Not now';

  @override
  String get changePhoto => 'Change profile photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get photoUpdated => 'Profile photo updated';

  @override
  String get photoUploadFailed =>
      'Could not update your photo. Please try again.';

  @override
  String get photoTooLarge =>
      'This photo is too large. Please choose a smaller one.';

  @override
  String get photoAccessDenied =>
      'Allow camera or photo access in your phone settings to change your photo.';
}
