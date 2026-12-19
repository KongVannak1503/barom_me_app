import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('km'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'BAROM.ME'**
  String get appName;

  /// No description provided for @signInToAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your account'**
  String get signInToAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @pleaseEnterEmailAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter email and password'**
  String get pleaseEnterEmailAndPassword;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get loginFailed;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @leaves.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get leaves;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @khmer.
  ///
  /// In en, this message translates to:
  /// **'Khmer'**
  String get khmer;

  /// No description provided for @telegram.
  ///
  /// In en, this message translates to:
  /// **'Telegram'**
  String get telegram;

  /// No description provided for @connectTelegramForNotifications.
  ///
  /// In en, this message translates to:
  /// **'Connect Telegram for notifications'**
  String get connectTelegramForNotifications;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemTheme;

  /// No description provided for @attendanceTemplate.
  ///
  /// In en, this message translates to:
  /// **'Attendance screen template'**
  String get attendanceTemplate;

  /// No description provided for @classicTemplate.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get classicTemplate;

  /// No description provided for @punchFirstTemplate.
  ///
  /// In en, this message translates to:
  /// **'Check-in first'**
  String get punchFirstTemplate;

  /// No description provided for @compactTemplate.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get compactTemplate;

  /// No description provided for @sessionsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Sessions list'**
  String get sessionsTemplate;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @working.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get working;

  /// No description provided for @notYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get notYet;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get appLock;

  /// No description provided for @lockAppWithPinAndBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Lock app with PIN and biometrics'**
  String get lockAppWithPinAndBiometrics;

  /// No description provided for @pinLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pinLabel;

  /// No description provided for @pinAndBiometricsLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN + biometrics'**
  String get pinAndBiometricsLabel;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @useFaceFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use Face / Fingerprint'**
  String get useFaceFingerprint;

  /// No description provided for @noBiometricsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No biometrics available on this device'**
  String get noBiometricsAvailable;

  /// No description provided for @manageBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Add / manage fingerprint or face'**
  String get manageBiometrics;

  /// No description provided for @openPhoneSecurityToEnroll.
  ///
  /// In en, this message translates to:
  /// **'Open your phone\'s security settings to enroll'**
  String get openPhoneSecurityToEnroll;

  /// No description provided for @disableAppLock.
  ///
  /// In en, this message translates to:
  /// **'Disable App Lock?'**
  String get disableAppLock;

  /// No description provided for @disableAppLockMessage.
  ///
  /// In en, this message translates to:
  /// **'Your PIN and biometric setting will be removed.'**
  String get disableAppLockMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @disable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get disable;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @addFingerprintOrFace.
  ///
  /// In en, this message translates to:
  /// **'Add fingerprint or face'**
  String get addFingerprintOrFace;

  /// No description provided for @iosEnrollInstructions.
  ///
  /// In en, this message translates to:
  /// **'On iOS, enroll your biometrics here:\n\nSettings → Face ID & Passcode (or Touch ID & Passcode) → Enroll a Face / Fingerprint.'**
  String get iosEnrollInstructions;

  /// No description provided for @androidEnrollInstructions.
  ///
  /// In en, this message translates to:
  /// **'Open your phone\'s Settings → Security → Fingerprint (or Face Unlock) and follow the on-screen steps to enroll.'**
  String get androidEnrollInstructions;

  /// No description provided for @setAppLockPin.
  ///
  /// In en, this message translates to:
  /// **'Set App Lock PIN'**
  String get setAppLockPin;

  /// No description provided for @confirmPin.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get confirmPin;

  /// No description provided for @chooseFourDigitPin.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit PIN to lock this app'**
  String get chooseFourDigitPin;

  /// No description provided for @reenterSamePin.
  ///
  /// In en, this message translates to:
  /// **'Re-enter the same PIN to confirm'**
  String get reenterSamePin;

  /// No description provided for @pinsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match. Try again.'**
  String get pinsDoNotMatch;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @appIsLocked.
  ///
  /// In en, this message translates to:
  /// **'BAROM.ME is locked'**
  String get appIsLocked;

  /// No description provided for @placeFingerToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Place your finger to unlock'**
  String get placeFingerToUnlock;

  /// No description provided for @enterPinOrUseBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN or use biometrics'**
  String get enterPinOrUseBiometrics;

  /// No description provided for @enterPinToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to unlock'**
  String get enterPinToUnlock;

  /// No description provided for @incorrectPin.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN. Try again.'**
  String get incorrectPin;

  /// No description provided for @biometricAuthenticationFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication failed. Use your PIN.'**
  String get biometricAuthenticationFailed;

  /// No description provided for @notRecognizedTapToRetry.
  ///
  /// In en, this message translates to:
  /// **'Not recognized. Tap to try again.'**
  String get notRecognizedTapToRetry;

  /// No description provided for @reAddFingerprintHint.
  ///
  /// In en, this message translates to:
  /// **'Not recognizing? Re-add your fingerprint in Settings → Security → Fingerprint.'**
  String get reAddFingerprintHint;

  /// No description provided for @scanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get scanning;

  /// No description provided for @enterPinInstead.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN instead'**
  String get enterPinInstead;

  /// No description provided for @forgotPin.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get forgotPin;

  /// No description provided for @tapAgainToSignOutResetPin.
  ///
  /// In en, this message translates to:
  /// **'Tap again to sign out & reset PIN'**
  String get tapAgainToSignOutResetPin;

  /// No description provided for @connectTelegram.
  ///
  /// In en, this message translates to:
  /// **'Connect Telegram'**
  String get connectTelegram;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWentWrong;

  /// No description provided for @couldNotOpenTelegram.
  ///
  /// In en, this message translates to:
  /// **'Could not open Telegram. Try again.'**
  String get couldNotOpenTelegram;

  /// No description provided for @telegramConnected.
  ///
  /// In en, this message translates to:
  /// **'Telegram Connected'**
  String get telegramConnected;

  /// No description provided for @telegramConnectedDescription.
  ///
  /// In en, this message translates to:
  /// **'You\'ll receive leave status updates and notifications via Telegram.'**
  String get telegramConnectedDescription;

  /// No description provided for @openTelegramAndLink.
  ///
  /// In en, this message translates to:
  /// **'Open Telegram & Link'**
  String get openTelegramAndLink;

  /// No description provided for @failedToDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Failed to disconnect'**
  String get failedToDisconnect;

  /// No description provided for @telegramBotNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Telegram bot not configured by your company.'**
  String get telegramBotNotConfigured;

  /// No description provided for @disconnectTelegram.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Telegram'**
  String get disconnectTelegram;

  /// No description provided for @disconnectTelegramTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Telegram?'**
  String get disconnectTelegramTitle;

  /// No description provided for @disconnectTelegramMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Telegram account will be unlinked. You can reconnect later with another account.'**
  String get disconnectTelegramMessage;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @linkTelegramDescription.
  ///
  /// In en, this message translates to:
  /// **'Link your Telegram account to receive notifications about your leave requests.'**
  String get linkTelegramDescription;

  /// No description provided for @afterOpeningTelegramInstruction.
  ///
  /// In en, this message translates to:
  /// **'After opening Telegram, press Start on the chat with our bot to link your account. Return here and your status will update automatically.'**
  String get afterOpeningTelegramInstruction;

  /// No description provided for @myAttendance.
  ///
  /// In en, this message translates to:
  /// **'My Attendance'**
  String get myAttendance;

  /// No description provided for @todaysLocation.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Location'**
  String get todaysLocation;

  /// No description provided for @showTodaysLocation.
  ///
  /// In en, this message translates to:
  /// **'Show today\'s location'**
  String get showTodaysLocation;

  /// No description provided for @showTodaysLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Map on the attendance screen'**
  String get showTodaysLocationSubtitle;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @allDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get allDates;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @failedToGetLocation.
  ///
  /// In en, this message translates to:
  /// **'Failed to get location'**
  String get failedToGetLocation;

  /// No description provided for @myLeaves.
  ///
  /// In en, this message translates to:
  /// **'My Leaves'**
  String get myLeaves;

  /// No description provided for @noLeaveRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No leave requests yet'**
  String get noLeaveRequestsYet;

  /// No description provided for @tapPlusToCreateOne.
  ///
  /// In en, this message translates to:
  /// **'Tap + to create one'**
  String get tapPlusToCreateOne;

  /// No description provided for @leaveBalance.
  ///
  /// In en, this message translates to:
  /// **'Leave balance'**
  String get leaveBalance;

  /// No description provided for @entitled.
  ///
  /// In en, this message translates to:
  /// **'Entitled'**
  String get entitled;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @failedToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh'**
  String get failedToRefresh;

  /// No description provided for @cancelLeave.
  ///
  /// In en, this message translates to:
  /// **'Cancel Leave'**
  String get cancelLeave;

  /// No description provided for @areYouSureCancelLeave.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel the {leaveType} request?'**
  String areYouSureCancelLeave(Object leaveType);

  /// No description provided for @leaveRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Leave request cancelled'**
  String get leaveRequestCancelled;

  /// No description provided for @failedToCancel.
  ///
  /// In en, this message translates to:
  /// **'Failed to cancel'**
  String get failedToCancel;

  /// No description provided for @yesCancel.
  ///
  /// In en, this message translates to:
  /// **'Yes, Cancel'**
  String get yesCancel;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @inReview.
  ///
  /// In en, this message translates to:
  /// **'In Review'**
  String get inReview;

  /// No description provided for @submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get submitted;

  /// No description provided for @newLeaveRequest.
  ///
  /// In en, this message translates to:
  /// **'New Leave Request'**
  String get newLeaveRequest;

  /// No description provided for @leaveTypeRequired.
  ///
  /// In en, this message translates to:
  /// **'Leave Type *'**
  String get leaveTypeRequired;

  /// No description provided for @dateRangeRequired.
  ///
  /// In en, this message translates to:
  /// **'Date Range *'**
  String get dateRangeRequired;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Reason *'**
  String get reasonRequired;

  /// No description provided for @phoneOrEmailOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone number or email (optional)'**
  String get phoneOrEmailOptional;

  /// No description provided for @selectLeaveType.
  ///
  /// In en, this message translates to:
  /// **'Select leave type'**
  String get selectLeaveType;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// No description provided for @contactDuringLeave.
  ///
  /// In en, this message translates to:
  /// **'Contact During Leave'**
  String get contactDuringLeave;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoon;

  /// No description provided for @halfDay.
  ///
  /// In en, this message translates to:
  /// **'Half Day'**
  String get halfDay;

  /// No description provided for @enterReasonForLeave.
  ///
  /// In en, this message translates to:
  /// **'Enter reason for leave'**
  String get enterReasonForLeave;

  /// No description provided for @pleaseSelectLeaveType.
  ///
  /// In en, this message translates to:
  /// **'Please select a leave type'**
  String get pleaseSelectLeaveType;

  /// No description provided for @pleaseSelectStartDate.
  ///
  /// In en, this message translates to:
  /// **'Please select start date'**
  String get pleaseSelectStartDate;

  /// No description provided for @pleaseSelectEndDate.
  ///
  /// In en, this message translates to:
  /// **'Please select end date'**
  String get pleaseSelectEndDate;

  /// No description provided for @pleaseEnterReason.
  ///
  /// In en, this message translates to:
  /// **'Please enter a reason'**
  String get pleaseEnterReason;

  /// No description provided for @leaveRequestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Leave request submitted successfully'**
  String get leaveRequestSubmitted;

  /// No description provided for @submitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit Request'**
  String get submitRequest;

  /// No description provided for @leaveDetails.
  ///
  /// In en, this message translates to:
  /// **'Leave Details'**
  String get leaveDetails;

  /// No description provided for @leaveRequest.
  ///
  /// In en, this message translates to:
  /// **'Leave Request'**
  String get leaveRequest;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date Range'**
  String get dateRange;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @leaveType.
  ///
  /// In en, this message translates to:
  /// **'Leave Type'**
  String get leaveType;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @attachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get attachment;

  /// No description provided for @adminRemark.
  ///
  /// In en, this message translates to:
  /// **'Admin Remark'**
  String get adminRemark;

  /// No description provided for @areYouSure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get areYouSure;

  /// No description provided for @cancelThisRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel This Request'**
  String get cancelThisRequest;

  /// No description provided for @leaveCancelled.
  ///
  /// In en, this message translates to:
  /// **'Leave cancelled'**
  String get leaveCancelled;

  /// No description provided for @outsideWork.
  ///
  /// In en, this message translates to:
  /// **'Outside Work'**
  String get outsideWork;

  /// No description provided for @myOutsideWork.
  ///
  /// In en, this message translates to:
  /// **'My Outside Work'**
  String get myOutsideWork;

  /// No description provided for @newOutsideWorkRequest.
  ///
  /// In en, this message translates to:
  /// **'New Outside Work Request'**
  String get newOutsideWorkRequest;

  /// No description provided for @noOutsideWorkRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No outside work requests yet'**
  String get noOutsideWorkRequestsYet;

  /// No description provided for @cancelOutsideWorkRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel Outside Work Request'**
  String get cancelOutsideWorkRequest;

  /// No description provided for @areYouSureCancelOutsideWork.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel the outside work request for {dates}?'**
  String areYouSureCancelOutsideWork(Object dates);

  /// No description provided for @outsideWorkRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Outside work request cancelled'**
  String get outsideWorkRequestCancelled;

  /// No description provided for @outsideWorkAutoApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved automatically'**
  String get outsideWorkAutoApproved;

  /// No description provided for @outsideWorkSubmittedForApproval.
  ///
  /// In en, this message translates to:
  /// **'Submitted for approval'**
  String get outsideWorkSubmittedForApproval;

  /// No description provided for @outsideWorkAllowedUntil.
  ///
  /// In en, this message translates to:
  /// **'Outside work allowed until {date}'**
  String outsideWorkAllowedUntil(Object date);

  /// No description provided for @requestOutsideWork.
  ///
  /// In en, this message translates to:
  /// **'Request outside work'**
  String get requestOutsideWork;

  /// No description provided for @endDateOptional.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get endDateOptional;

  /// No description provided for @enterReasonForOutsideWork.
  ///
  /// In en, this message translates to:
  /// **'e.g. client visit, field work'**
  String get enterReasonForOutsideWork;

  /// No description provided for @outsideWorkHint.
  ///
  /// In en, this message translates to:
  /// **'While approved, you can clock in and out outside your branch location.'**
  String get outsideWorkHint;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update the password you use to sign in'**
  String get changePasswordSubtitle;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @passwordRulesHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, different from your current password.'**
  String get passwordRulesHint;

  /// No description provided for @fillAllPasswordFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all three fields.'**
  String get fillAllPasswordFields;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The new password must be at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The new passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordMustBeDifferent.
  ///
  /// In en, this message translates to:
  /// **'The new password must be different from the current one.'**
  String get passwordMustBeDifferent;

  /// No description provided for @currentPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Your current password is incorrect.'**
  String get currentPasswordIncorrect;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Other devices have been signed out.'**
  String get passwordChanged;

  /// No description provided for @tooManyAttemptsTryLater.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a minute and try again.'**
  String get tooManyAttemptsTryLater;

  /// No description provided for @checkConnectionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get checkConnectionTryAgain;

  /// No description provided for @showPasswords.
  ///
  /// In en, this message translates to:
  /// **'Show passwords'**
  String get showPasswords;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version of the app is no longer supported. Install the new version to keep using it.'**
  String get updateRequiredBody;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version ({version}) is available.'**
  String updateAvailable(String version);

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateAskHr.
  ///
  /// In en, this message translates to:
  /// **'Ask your HR team for the new version of the app.'**
  String get updateAskHr;

  /// No description provided for @updateCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get updateCheckAgain;

  /// No description provided for @wrongEmailOrPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get wrongEmailOrPassword;

  /// No description provided for @filterAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get filterAllStatuses;

  /// No description provided for @filterAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get filterAllTypes;

  /// No description provided for @filterAllDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get filterAllDates;

  /// No description provided for @filterThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get filterThisMonth;

  /// No description provided for @filterLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get filterLastMonth;

  /// No description provided for @filterCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range…'**
  String get filterCustomRange;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @noRequestsMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No requests match these filters'**
  String get noRequestsMatchFilters;

  /// No description provided for @changePasswordUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Changing your password is not available yet. Please try again later.'**
  String get changePasswordUnavailable;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @night.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get night;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersFooter.
  ///
  /// In en, this message translates to:
  /// **'Uses your shift times. A reminder is skipped once you have punched.'**
  String get remindersFooter;

  /// No description provided for @reminderCheckInLabel.
  ///
  /// In en, this message translates to:
  /// **'Check-in reminder'**
  String get reminderCheckInLabel;

  /// No description provided for @reminderCheckOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Check-out reminder'**
  String get reminderCheckOutLabel;

  /// No description provided for @reminderWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get reminderWhen;

  /// No description provided for @reminderMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String reminderMinutesBefore(int minutes);

  /// No description provided for @reminderMinutesAfter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after'**
  String reminderMinutesAfter(int minutes);

  /// No description provided for @reminderCheckInNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to check in'**
  String get reminderCheckInNowTitle;

  /// No description provided for @reminderCheckInNowBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-in time: {time}'**
  String reminderCheckInNowBody(String session, String time);

  /// No description provided for @reminderMissedCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Did you forget to check in?'**
  String get reminderMissedCheckInTitle;

  /// No description provided for @reminderMissedCheckInBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-in was at {time} — {minutes} min ago'**
  String reminderMissedCheckInBody(String session, String time, int minutes);

  /// No description provided for @reminderMissedCheckOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Did you forget to check out?'**
  String get reminderMissedCheckOutTitle;

  /// No description provided for @reminderMissedCheckOutBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-out was at {time} — {minutes} min ago'**
  String reminderMissedCheckOutBody(String session, String time, int minutes);

  /// No description provided for @reminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'At the time'**
  String get reminderAtTime;

  /// No description provided for @reminderSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get reminderSound;

  /// No description provided for @reminderSoundAndVibrate.
  ///
  /// In en, this message translates to:
  /// **'Sound and vibrate'**
  String get reminderSoundAndVibrate;

  /// No description provided for @reminderVibrateOnly.
  ///
  /// In en, this message translates to:
  /// **'Vibrate only'**
  String get reminderVibrateOnly;

  /// No description provided for @reminderSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get reminderSilent;

  /// No description provided for @reminderOnTime.
  ///
  /// In en, this message translates to:
  /// **'On-time reminders'**
  String get reminderOnTime;

  /// No description provided for @reminderOnTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow \"Alarms & reminders\" so reminders are not late'**
  String get reminderOnTimeSubtitle;

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for BAROM.ME. Allow them in the phone\'s settings.'**
  String get reminderBlocked;

  /// No description provided for @reminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Check-in reminders'**
  String get reminderChannelName;

  /// No description provided for @reminderCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to check in soon'**
  String get reminderCheckInTitle;

  /// No description provided for @reminderCheckInBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-in at {time} — in {minutes} min'**
  String reminderCheckInBody(String session, String time, int minutes);

  /// No description provided for @reminderCheckOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to check out'**
  String get reminderCheckOutTitle;

  /// No description provided for @reminderCheckOutBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-out at {time} — in {minutes} min'**
  String reminderCheckOutBody(String session, String time, int minutes);

  /// No description provided for @reminderCheckOutNowBody.
  ///
  /// In en, this message translates to:
  /// **'{session} check-out time: {time}'**
  String reminderCheckOutNowBody(String session, String time);

  /// No description provided for @reminderOnTimeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow on-time reminders?'**
  String get reminderOnTimeDialogTitle;

  /// No description provided for @reminderOnTimeDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Without \"Alarms & reminders\", Android may show a reminder up to an hour late. Allow it on the next screen.'**
  String get reminderOnTimeDialogBody;

  /// No description provided for @reminderAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get reminderAllow;

  /// No description provided for @reminderNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get reminderNotNow;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @photoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get photoUpdated;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update your photo. Please try again.'**
  String get photoUploadFailed;

  /// No description provided for @photoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This photo is too large. Please choose a smaller one.'**
  String get photoTooLarge;

  /// No description provided for @photoAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow camera or photo access in your phone settings to change your photo.'**
  String get photoAccessDenied;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'km':
      return AppLocalizationsKm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
