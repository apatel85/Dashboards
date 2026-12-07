import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get navStyle;

  /// No description provided for @navDictionary.
  ///
  /// In en, this message translates to:
  /// **'Dictionary'**
  String get navDictionary;

  /// No description provided for @navPacks.
  ///
  /// In en, this message translates to:
  /// **'Packs'**
  String get navPacks;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @comingLater.
  ///
  /// In en, this message translates to:
  /// **'Not built yet. This page arrives in a later update.'**
  String get comingLater;

  /// No description provided for @stateIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get stateIdle;

  /// No description provided for @stateListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get stateListening;

  /// No description provided for @stateProcessing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing…'**
  String get stateProcessing;

  /// No description provided for @statePolishing.
  ///
  /// In en, this message translates to:
  /// **'Polishing…'**
  String get statePolishing;

  /// No description provided for @stateInserted.
  ///
  /// In en, this message translates to:
  /// **'✓ {count, plural, =1{1 word} other{{count} words}}'**
  String stateInserted(int count);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @profileLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile: {name}'**
  String profileLabel(String name);

  /// No description provided for @noticeNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t catch that'**
  String get noticeNoSpeech;

  /// No description provided for @noticeNoMicrophone.
  ///
  /// In en, this message translates to:
  /// **'No microphone found'**
  String get noticeNoMicrophone;

  /// No description provided for @noticeModelMissing.
  ///
  /// In en, this message translates to:
  /// **'Speech model not installed'**
  String get noticeModelMissing;

  /// No description provided for @noticeInsertFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t type here. Text saved.'**
  String get noticeInsertFailed;

  /// No description provided for @noticeAdminWindow.
  ///
  /// In en, this message translates to:
  /// **'This window needs VoiceFlow run as admin. Text saved.'**
  String get noticeAdminWindow;

  /// No description provided for @noticePasswordField.
  ///
  /// In en, this message translates to:
  /// **'Dictation is off in password fields'**
  String get noticePasswordField;

  /// No description provided for @noticeCloudLimit.
  ///
  /// In en, this message translates to:
  /// **'Free limit reached. Used on-device cleanup.'**
  String get noticeCloudLimit;

  /// No description provided for @actionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get actionOpenSettings;

  /// No description provided for @actionDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get actionDownload;

  /// No description provided for @actionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get actionCopy;

  /// No description provided for @homeStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get homeStatusTitle;

  /// No description provided for @homeHotkeyReminder.
  ///
  /// In en, this message translates to:
  /// **'Hold {hotkey} and speak. Double-tap for hands-free.'**
  String homeHotkeyReminder(String hotkey);

  /// No description provided for @tryItTitle.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get tryItTitle;

  /// No description provided for @tryItHint.
  ///
  /// In en, this message translates to:
  /// **'Type or paste what you would say, for example: um we shipped twelve features'**
  String get tryItHint;

  /// No description provided for @tryItOutput.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get tryItOutput;

  /// No description provided for @tryItEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cleaned-up text appears here.'**
  String get tryItEmpty;

  /// No description provided for @tryItCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get tryItCopied;

  /// No description provided for @recentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent dictations'**
  String get recentTitle;

  /// No description provided for @recentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No dictations yet. Hold {hotkey} and speak.'**
  String recentEmpty(String hotkey);

  /// No description provided for @styleTitle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get styleTitle;

  /// No description provided for @styleIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick how your words are cleaned up. Examples use the on-device formatter.'**
  String get styleIntro;

  /// No description provided for @styleBefore.
  ///
  /// In en, this message translates to:
  /// **'You say'**
  String get styleBefore;

  /// No description provided for @styleAfter.
  ///
  /// In en, this message translates to:
  /// **'You get'**
  String get styleAfter;

  /// No description provided for @styleDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get styleDefault;

  /// No description provided for @styleMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make default'**
  String get styleMakeDefault;

  /// No description provided for @privacyPromise.
  ///
  /// In en, this message translates to:
  /// **'Your audio and text stay on this device unless you switch on Cloud polish.'**
  String get privacyPromise;

  /// No description provided for @trayStillRunning.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow is still running here'**
  String get trayStillRunning;

  /// No description provided for @recordButton.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recordButton;

  /// No description provided for @stopButton.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopButton;

  /// No description provided for @recordHint.
  ///
  /// In en, this message translates to:
  /// **'Press Record, speak, then press Stop. The text is copied for you.'**
  String get recordHint;

  /// No description provided for @onbTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up VoiceFlow'**
  String get onbTitle;

  /// No description provided for @onbStep.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of 4'**
  String onbStep(int n);

  /// No description provided for @onbWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onbWelcomeTitle;

  /// No description provided for @onbWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow turns your voice into clean text.'**
  String get onbWelcomeBody;

  /// No description provided for @onbMicTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your microphone'**
  String get onbMicTitle;

  /// No description provided for @onbMicHint.
  ///
  /// In en, this message translates to:
  /// **'Say something. The bar moves when we can hear you.'**
  String get onbMicHint;

  /// No description provided for @onbMicAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone'**
  String get onbMicAllow;

  /// No description provided for @onbMicNone.
  ///
  /// In en, this message translates to:
  /// **'No microphone found'**
  String get onbMicNone;

  /// No description provided for @onbMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off. Turn it on in system settings.'**
  String get onbMicDenied;

  /// No description provided for @onbModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the speech model'**
  String get onbModelTitle;

  /// No description provided for @onbModelBody.
  ///
  /// In en, this message translates to:
  /// **'One-time download, {size} MB. After this, dictation works offline.'**
  String onbModelBody(int size);

  /// No description provided for @onbDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get onbDownload;

  /// No description provided for @onbPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get onbPause;

  /// No description provided for @onbRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get onbRetry;

  /// No description provided for @onbDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String onbDownloading(int percent);

  /// No description provided for @onbVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking the file…'**
  String get onbVerifying;

  /// No description provided for @onbExtracting.
  ///
  /// In en, this message translates to:
  /// **'Unpacking… keep VoiceFlow open until it finishes.'**
  String get onbExtracting;

  /// No description provided for @onbInstalled.
  ///
  /// In en, this message translates to:
  /// **'Speech model installed'**
  String get onbInstalled;

  /// No description provided for @onbPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused. Your progress is saved.'**
  String get onbPaused;

  /// No description provided for @onbModelFailed.
  ///
  /// In en, this message translates to:
  /// **'The download did not finish. Your progress is saved.'**
  String get onbModelFailed;

  /// No description provided for @onbModelIntegrity.
  ///
  /// In en, this message translates to:
  /// **'The file failed its safety check and was discarded. Try again.'**
  String get onbModelIntegrity;

  /// No description provided for @onbTryTitle.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get onbTryTitle;

  /// No description provided for @onbTrySentence.
  ///
  /// In en, this message translates to:
  /// **'Read this aloud: “Hi John, thanks for the update. Can we meet Thursday?”'**
  String get onbTrySentence;

  /// No description provided for @onbNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onbNext;

  /// No description provided for @onbBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onbBack;

  /// No description provided for @onbSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onbSkip;

  /// No description provided for @onbDone.
  ///
  /// In en, this message translates to:
  /// **'You\'re set'**
  String get onbDone;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up VoiceFlow'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In en, this message translates to:
  /// **'Five quick steps. Your voice stays on this phone.'**
  String get setupIntro;

  /// No description provided for @setupMic.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone'**
  String get setupMic;

  /// No description provided for @setupMicBody.
  ///
  /// In en, this message translates to:
  /// **'Needed to hear you. Audio is processed on this phone and never saved.'**
  String get setupMicBody;

  /// No description provided for @setupMicButton.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone'**
  String get setupMicButton;

  /// No description provided for @setupMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off. Turn it on in the system settings for VoiceFlow.'**
  String get setupMicDenied;

  /// No description provided for @setupModel.
  ///
  /// In en, this message translates to:
  /// **'Download the speech model'**
  String get setupModel;

  /// No description provided for @setupTry.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get setupTry;

  /// No description provided for @setupTryBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the box, then tap the floating VoiceFlow button and speak.'**
  String get setupTryBody;

  /// No description provided for @setupTryHint.
  ///
  /// In en, this message translates to:
  /// **'Dictate here'**
  String get setupTryHint;

  /// No description provided for @setupDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get setupDone;

  /// No description provided for @packsIntro.
  ///
  /// In en, this message translates to:
  /// **'Packs teach VoiceFlow the words, abbreviations and note templates of your work. They only change what you dictate while they are on.'**
  String get packsIntro;

  /// No description provided for @packsActive.
  ///
  /// In en, this message translates to:
  /// **'On (top one wins a conflict)'**
  String get packsActive;

  /// No description provided for @packsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get packsAvailable;

  /// No description provided for @packsNoneActive.
  ///
  /// In en, this message translates to:
  /// **'No pack is on.'**
  String get packsNoneActive;

  /// No description provided for @packsImport.
  ///
  /// In en, this message translates to:
  /// **'Import a pack file'**
  String get packsImport;

  /// No description provided for @packsImported.
  ///
  /// In en, this message translates to:
  /// **'Pack added: {name}'**
  String packsImported(String name);

  /// No description provided for @packsRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'This pack could not be used'**
  String get packsRefusedTitle;

  /// No description provided for @packsRefusedFile.
  ///
  /// In en, this message translates to:
  /// **'File: {file}'**
  String packsRefusedFile(String file);

  /// No description provided for @packsOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get packsOk;

  /// No description provided for @packsLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Stays on this device'**
  String get packsLocalOnly;

  /// No description provided for @packsMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Higher priority'**
  String get packsMoveUp;

  /// No description provided for @packsMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Lower priority'**
  String get packsMoveDown;

  /// No description provided for @packsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get packsRemove;

  /// No description provided for @packsDetails.
  ///
  /// In en, this message translates to:
  /// **'{words} words · version {version}'**
  String packsDetails(int words, String version);

  /// No description provided for @packsProblems.
  ///
  /// In en, this message translates to:
  /// **'Packs that could not be loaded'**
  String get packsProblems;

  /// No description provided for @packsDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get packsDismiss;

  /// No description provided for @packSuggest.
  ///
  /// In en, this message translates to:
  /// **'Turn on the {name} pack?'**
  String packSuggest(String name);

  /// No description provided for @packSuggestOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get packSuggestOn;

  /// No description provided for @packSuggestWhy.
  ///
  /// In en, this message translates to:
  /// **'Suggested because of: {why}'**
  String packSuggestWhy(String why);

  /// No description provided for @setTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get setTitle;

  /// No description provided for @setCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud polish'**
  String get setCloudTitle;

  /// No description provided for @setCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Optional. After the on-device formatting, VoiceFlow can ask an AI service to tidy your text a little more. Only text is sent, never audio. Off by default.'**
  String get setCloudBody;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyIntro.
  ///
  /// In en, this message translates to:
  /// **'Every dictation is saved here on this device: what the speech engine heard next to what was typed, so you can see where the conversion helps or goes wrong. Password fields are never saved. Kept for 7 days, up to 200 dictations.'**
  String get historyIntro;

  /// No description provided for @historySave.
  ///
  /// In en, this message translates to:
  /// **'Save history on this device'**
  String get historySave;

  /// No description provided for @historySaveNote.
  ///
  /// In en, this message translates to:
  /// **'Stored unencrypted in the app\'s private folder. Turn off to stop saving; Clear removes everything.'**
  String get historySaveNote;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Dictate something and it will appear here.'**
  String get historyEmpty;

  /// No description provided for @historySearch.
  ///
  /// In en, this message translates to:
  /// **'Search what was heard or typed'**
  String get historySearch;

  /// No description provided for @historyHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard (raw)'**
  String get historyHeard;

  /// No description provided for @historyTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed (converted)'**
  String get historyTyped;

  /// No description provided for @historyOlder.
  ///
  /// In en, this message translates to:
  /// **'(not saved: this entry is from before raw text was kept)'**
  String get historyOlder;

  /// No description provided for @historyCopyHeard.
  ///
  /// In en, this message translates to:
  /// **'Copy heard'**
  String get historyCopyHeard;

  /// No description provided for @historyCopyTyped.
  ///
  /// In en, this message translates to:
  /// **'Copy typed'**
  String get historyCopyTyped;

  /// No description provided for @historyRerun.
  ///
  /// In en, this message translates to:
  /// **'Run today\'s rules again'**
  String get historyRerun;

  /// No description provided for @historySame.
  ///
  /// In en, this message translates to:
  /// **'Same result as when it was typed.'**
  String get historySame;

  /// No description provided for @historyDiffers.
  ///
  /// In en, this message translates to:
  /// **'Different result with today\'s rules:'**
  String get historyDiffers;

  /// No description provided for @historyCopyReport.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get historyCopyReport;

  /// No description provided for @historyCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get historyCopied;

  /// No description provided for @historyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get historyClear;

  /// No description provided for @historyClearAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove every saved dictation from this device?'**
  String get historyClearAsk;

  /// No description provided for @historyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get historyRefresh;

  /// No description provided for @historyPolished.
  ///
  /// In en, this message translates to:
  /// **'polished'**
  String get historyPolished;

  /// No description provided for @historyFellBack.
  ///
  /// In en, this message translates to:
  /// **'fell back: {why}'**
  String historyFellBack(String why);

  /// No description provided for @styleSpokenForms.
  ///
  /// In en, this message translates to:
  /// **'Write \"gonna\" as \"going to\" in Casual'**
  String get styleSpokenForms;

  /// No description provided for @styleSpokenFormsNote.
  ///
  /// In en, this message translates to:
  /// **'Turn this off to keep \"gonna\", \"wanna\" and \"gotta\" exactly as you say them.'**
  String get styleSpokenFormsNote;

  /// No description provided for @styleToneLevel.
  ///
  /// In en, this message translates to:
  /// **'Tone level'**
  String get styleToneLevel;

  /// No description provided for @styleToneNeutral.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get styleToneNeutral;

  /// No description provided for @styleToneFormal.
  ///
  /// In en, this message translates to:
  /// **'Formal'**
  String get styleToneFormal;

  /// No description provided for @styleToneNote.
  ///
  /// In en, this message translates to:
  /// **'Neutral keeps contractions and sounds direct and polite. Formal writes full sentences without contractions. You can also say \"make this formal\" or \"professional mode\" at the start of a dictation.'**
  String get styleToneNote;

  /// No description provided for @setCloudSwitch.
  ///
  /// In en, this message translates to:
  /// **'Use cloud polish'**
  String get setCloudSwitch;

  /// No description provided for @setCloudPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Privacy: on Google\'s free Gemini tier, the terms allow submitted text and replies to be used to improve Google\'s products, and people may read them. Paid tiers do not carry that term. VoiceFlow always makes an offline result first and only replaces it with a polished one that passes its checks.'**
  String get setCloudPrivacyNote;

  /// No description provided for @setMaskSwitch.
  ///
  /// In en, this message translates to:
  /// **'Hide names and numbers from the cloud'**
  String get setMaskSwitch;

  /// No description provided for @setMaskNote.
  ///
  /// In en, this message translates to:
  /// **'Names, numbers, amounts, dates, e-mail addresses and phone numbers are swapped for placeholders before sending, and put back on this device after the reply.'**
  String get setMaskNote;

  /// No description provided for @setConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Send text for polishing?'**
  String get setConsentTitle;

  /// No description provided for @setConsentBody.
  ///
  /// In en, this message translates to:
  /// **'When this is on, the text you dictate (never your voice) is sent to a function run for this app (hosted by Supabase), which passes it to an AI service (Google Gemini\'s free tier, with Groq or OpenRouter as backups) and returns a tidier version. These services see your words, and Gemini\'s free tier may use them to improve Google\'s products. It is not used while a pack that keeps data on this device is on. You can turn it off at any time.'**
  String get setConsentBody;

  /// No description provided for @setConsentAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree, turn on'**
  String get setConsentAgree;

  /// No description provided for @setCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get setCancel;

  /// No description provided for @setPresetProxy.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow service (hosted)'**
  String get setPresetProxy;

  /// No description provided for @setPresetOllama.
  ///
  /// In en, this message translates to:
  /// **'A server on this computer (Ollama)'**
  String get setPresetOllama;

  /// No description provided for @setOllamaUrl.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get setOllamaUrl;

  /// No description provided for @setOllamaModel.
  ///
  /// In en, this message translates to:
  /// **'Model name'**
  String get setOllamaModel;

  /// No description provided for @setTest.
  ///
  /// In en, this message translates to:
  /// **'Test polish'**
  String get setTest;

  /// No description provided for @setTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get setTesting;

  /// No description provided for @setTodayCount.
  ///
  /// In en, this message translates to:
  /// **'Requests today: {n}'**
  String setTodayCount(int n);

  /// No description provided for @setPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get setPrivacyTitle;

  /// No description provided for @setPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Audio from dictation stays on this device and is not saved. If you do the voice setup, its recordings are kept on this device until you delete them. No accounts, analytics or crash reports. Dictated text is kept in the History page on this device (raw and converted, 7 days) unless you turn that off there. Settings and imported packs are stored in your user data folder.'**
  String get setPrivacyBody;

  /// No description provided for @setGeneralTitle.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get setGeneralTitle;

  /// No description provided for @setSounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get setSounds;

  /// No description provided for @setBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up and restore'**
  String get setBackupTitle;

  /// No description provided for @setBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Settings, dictionary and pack choices as a small file. It never contains keys or dictated text, and it cannot turn cloud polish on: you do that here, on each device.'**
  String get setBackupBody;

  /// No description provided for @setExport.
  ///
  /// In en, this message translates to:
  /// **'Copy settings to clipboard'**
  String get setExport;

  /// No description provided for @setExported.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get setExported;

  /// No description provided for @setImport.
  ///
  /// In en, this message translates to:
  /// **'Restore from a file'**
  String get setImport;

  /// No description provided for @setImported.
  ///
  /// In en, this message translates to:
  /// **'Settings restored.'**
  String get setImported;

  /// No description provided for @setImportRefused.
  ///
  /// In en, this message translates to:
  /// **'This file could not be used'**
  String get setImportRefused;

  /// No description provided for @setAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get setAboutTitle;

  /// No description provided for @setVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {v}'**
  String setVersion(String v);

  /// No description provided for @setLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get setLicenses;

  /// No description provided for @setupOverlay.
  ///
  /// In en, this message translates to:
  /// **'Allow the floating button'**
  String get setupOverlay;

  /// No description provided for @setupOverlayBody.
  ///
  /// In en, this message translates to:
  /// **'Lets VoiceFlow show a small button over other apps. Find VoiceFlow in the list and switch it on.'**
  String get setupOverlayBody;

  /// No description provided for @setupOverlayButton.
  ///
  /// In en, this message translates to:
  /// **'Open display settings'**
  String get setupOverlayButton;

  /// No description provided for @setupAccess.
  ///
  /// In en, this message translates to:
  /// **'Turn on the typing service'**
  String get setupAccess;

  /// No description provided for @setupAccessBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow types your words into the box you are using through an Android accessibility service. It only inserts text you dictated, never reads or stores what is on screen, and refuses password fields. Open the list, choose VoiceFlow and switch it on.'**
  String get setupAccessBody;

  /// No description provided for @setupAccessButton.
  ///
  /// In en, this message translates to:
  /// **'Open accessibility settings'**
  String get setupAccessButton;

  /// No description provided for @setupBubble.
  ///
  /// In en, this message translates to:
  /// **'Show the floating button'**
  String get setupBubble;

  /// No description provided for @setupBubbleBody.
  ///
  /// In en, this message translates to:
  /// **'Puts the button on screen. Tap it to start dictating, tap again to stop. Drag it anywhere.'**
  String get setupBubbleBody;

  /// No description provided for @setupBubbleButton.
  ///
  /// In en, this message translates to:
  /// **'Show button'**
  String get setupBubbleButton;

  /// No description provided for @setupAccessRestricted.
  ///
  /// In en, this message translates to:
  /// **'If VoiceFlow is greyed out or says \"App was denied access\", Android is protecting you from apps installed outside the Play Store. Tap \"Open app info\", then the ⋮ menu at the top right, then \"Allow restricted settings\". After that, switch the service on.'**
  String get setupAccessRestricted;

  /// No description provided for @setupAppInfoButton.
  ///
  /// In en, this message translates to:
  /// **'Open app info'**
  String get setupAppInfoButton;

  /// No description provided for @setAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Prompting'**
  String get setAiTitle;

  /// No description provided for @setAiBody.
  ///
  /// In en, this message translates to:
  /// **'How a dictated AI prompt is laid out and how long its answer should be. Claude, ChatGPT and other AI apps are recognised automatically.'**
  String get setAiBody;

  /// No description provided for @setPromptFormat.
  ///
  /// In en, this message translates to:
  /// **'Prompt layout'**
  String get setPromptFormat;

  /// No description provided for @setFormatAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (XML tags for Claude, ### sections for ChatGPT, labelled lines otherwise)'**
  String get setFormatAuto;

  /// No description provided for @setFormatLabels.
  ///
  /// In en, this message translates to:
  /// **'Labelled lines (Task: …)'**
  String get setFormatLabels;

  /// No description provided for @setFormatXml.
  ///
  /// In en, this message translates to:
  /// **'XML tags (<task>…</task>)'**
  String get setFormatXml;

  /// No description provided for @setFormatMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown sections (### Task)'**
  String get setFormatMarkdown;

  /// No description provided for @setAiLength.
  ///
  /// In en, this message translates to:
  /// **'Answer length'**
  String get setAiLength;

  /// No description provided for @setLengthConcise.
  ///
  /// In en, this message translates to:
  /// **'Start concise (about 200 words) and offer more detail'**
  String get setLengthConcise;

  /// No description provided for @setLengthAsSaid.
  ///
  /// In en, this message translates to:
  /// **'Exactly what I say (no added length)'**
  String get setLengthAsSaid;

  /// No description provided for @styleAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Style for each app'**
  String get styleAppsTitle;

  /// No description provided for @styleAppsBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow picks a style from the app you are typing in: email apps Professional, work chat Business, personal chat Casual, AI apps AI Prompting. Change any of them here. Apps not listed use your default style.'**
  String get styleAppsBody;

  /// No description provided for @styleAppAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get styleAppAuto;

  /// No description provided for @styleAppAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add another app'**
  String get styleAppAddTitle;

  /// No description provided for @styleAppAddHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose an app'**
  String get styleAppAddHint;

  /// No description provided for @styleAppAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get styleAppAddButton;

  /// No description provided for @stylePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an app'**
  String get stylePickTitle;

  /// No description provided for @stylePickSearch.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get stylePickSearch;

  /// No description provided for @stylePickLoading.
  ///
  /// In en, this message translates to:
  /// **'Looking for apps…'**
  String get stylePickLoading;

  /// No description provided for @stylePickEmpty.
  ///
  /// In en, this message translates to:
  /// **'No app list is available here. Type the app id above to use it.'**
  String get stylePickEmpty;

  /// No description provided for @stylePickUse.
  ///
  /// In en, this message translates to:
  /// **'Use \"{id}\" as the app id'**
  String stylePickUse(String id);

  /// No description provided for @legalTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get legalTerms;

  /// No description provided for @legalPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Notice'**
  String get legalPrivacy;

  /// No description provided for @legalDisclaimers.
  ///
  /// In en, this message translates to:
  /// **'Disclaimers'**
  String get legalDisclaimers;

  /// No description provided for @legalLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This document could not be opened. Reinstall the app if this keeps happening.'**
  String get legalLoadFailed;

  /// No description provided for @legalAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get legalAcceptTitle;

  /// No description provided for @legalPoint1.
  ///
  /// In en, this message translates to:
  /// **'Dictation runs on this device. Your voice is never sent anywhere.'**
  String get legalPoint1;

  /// No description provided for @legalPoint2.
  ///
  /// In en, this message translates to:
  /// **'Cloud polish is off until you turn it on. When on, your text (not audio) goes to an AI service to be tidied.'**
  String get legalPoint2;

  /// No description provided for @legalPoint3.
  ///
  /// In en, this message translates to:
  /// **'The app can mishear words, names and numbers. Read the text before you send it.'**
  String get legalPoint3;

  /// No description provided for @legalPoint4.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow is provided as is, without warranties. The documents below explain the details.'**
  String get legalPoint4;

  /// No description provided for @legalAgree.
  ///
  /// In en, this message translates to:
  /// **'I\'m 18 or older and I agree to the Terms of Use and the Privacy Notice'**
  String get legalAgree;

  /// No description provided for @legalContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get legalContinue;

  /// No description provided for @vsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice setup'**
  String get vsTitle;

  /// No description provided for @vsOpen.
  ///
  /// In en, this message translates to:
  /// **'Tune to my voice'**
  String get vsOpen;

  /// No description provided for @vsIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Help VoiceFlow hear you better'**
  String get vsIntroTitle;

  /// No description provided for @vsIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Read up to 20 short sentences aloud, about 2 to 3 minutes. VoiceFlow checks how well it heard you, suggests spellings for words it gets wrong, and tells you if the more accurate speech model would help. You can stop after 5 sentences.'**
  String get vsIntroBody;

  /// No description provided for @vsIntroPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your recordings stay on this device. They are used only to score the setup and suggest fixes, are never uploaded, and you can delete them at any time in Settings.'**
  String get vsIntroPrivacy;

  /// No description provided for @vsConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to VoiceFlow recording my voice on this device for this setup'**
  String get vsConsent;

  /// No description provided for @vsStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get vsStart;

  /// No description provided for @vsNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get vsNotNow;

  /// No description provided for @vsProgress.
  ///
  /// In en, this message translates to:
  /// **'Sentence {n} of {total}'**
  String vsProgress(int n, int total);

  /// No description provided for @vsReadThis.
  ///
  /// In en, this message translates to:
  /// **'Tap Record, read this in your normal voice, then tap Stop'**
  String get vsReadThis;

  /// No description provided for @vsRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get vsRecord;

  /// No description provided for @vsStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get vsStop;

  /// No description provided for @vsListening.
  ///
  /// In en, this message translates to:
  /// **'Listening… it stops by itself after 15 seconds.'**
  String get vsListening;

  /// No description provided for @vsChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking what VoiceFlow heard…'**
  String get vsChecking;

  /// No description provided for @vsErrorMic.
  ///
  /// In en, this message translates to:
  /// **'The microphone could not start. Check that VoiceFlow may use it, then try again.'**
  String get vsErrorMic;

  /// No description provided for @vsErrorShort.
  ///
  /// In en, this message translates to:
  /// **'That was too short to check. Tap Record and read the whole sentence.'**
  String get vsErrorShort;

  /// No description provided for @vsErrorModel.
  ///
  /// In en, this message translates to:
  /// **'The speech model could not check that recording. Try again, or finish with the sentences you have.'**
  String get vsErrorModel;

  /// No description provided for @vsLastHeard.
  ///
  /// In en, this message translates to:
  /// **'Last sentence, VoiceFlow heard: “{text}”'**
  String vsLastHeard(String text);

  /// No description provided for @vsSkipSentence.
  ///
  /// In en, this message translates to:
  /// **'Skip this sentence'**
  String get vsSkipSentence;

  /// No description provided for @vsFinishNow.
  ///
  /// In en, this message translates to:
  /// **'Finish with {count} read'**
  String vsFinishNow(int count);

  /// No description provided for @vsComparing.
  ///
  /// In en, this message translates to:
  /// **'Checking your recordings with the more accurate model. This can take a minute.'**
  String get vsComparing;

  /// No description provided for @vsResultTitle.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow heard {pct}% of your words right'**
  String vsResultTitle(int pct);

  /// No description provided for @vsResultGreat.
  ///
  /// In en, this message translates to:
  /// **'That\'s very good. The fixes below sort out the few words it missed.'**
  String get vsResultGreat;

  /// No description provided for @vsResultGood.
  ///
  /// In en, this message translates to:
  /// **'Good. Keep the fixes below and it will get your usual words right.'**
  String get vsResultGood;

  /// No description provided for @vsResultLow.
  ///
  /// In en, this message translates to:
  /// **'About one word in ten or more was wrong. The more accurate model and the fixes below should help.'**
  String get vsResultLow;

  /// No description provided for @vsCompareSwitched.
  ///
  /// In en, this message translates to:
  /// **'Standard model: {standard}%. More accurate model: {bigger}%. VoiceFlow now uses the more accurate model.'**
  String vsCompareSwitched(int standard, int bigger);

  /// No description provided for @vsCompareKept.
  ///
  /// In en, this message translates to:
  /// **'Standard model: {standard}%. More accurate model: {bigger}%. The standard model stays, as it did as well or better.'**
  String vsCompareKept(int standard, int bigger);

  /// No description provided for @vsFixesTitle.
  ///
  /// In en, this message translates to:
  /// **'Word fixes'**
  String get vsFixesTitle;

  /// No description provided for @vsFixesBody.
  ///
  /// In en, this message translates to:
  /// **'Ticked fixes are applied every time you dictate. Change them later on the Dictionary page.'**
  String get vsFixesBody;

  /// No description provided for @vsFixLine.
  ///
  /// In en, this message translates to:
  /// **'“{heard}” → {expected}'**
  String vsFixLine(String heard, String expected);

  /// No description provided for @vsFixCheck.
  ///
  /// In en, this message translates to:
  /// **'Unticked: these are everyday words, so this fix could change other sentences.'**
  String get vsFixCheck;

  /// No description provided for @vsTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to your dictionary'**
  String get vsTermsTitle;

  /// No description provided for @vsSave.
  ///
  /// In en, this message translates to:
  /// **'Save and finish'**
  String get vsSave;

  /// No description provided for @vsSaved.
  ///
  /// In en, this message translates to:
  /// **'Voice setup saved'**
  String get vsSaved;

  /// No description provided for @vsDeleteRecordings.
  ///
  /// In en, this message translates to:
  /// **'Delete my recordings'**
  String get vsDeleteRecordings;

  /// No description provided for @vsRecordingsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Voice setup recordings deleted'**
  String get vsRecordingsDeleted;

  /// No description provided for @vsBiggerSuggested.
  ///
  /// In en, this message translates to:
  /// **'The more accurate model should help'**
  String get vsBiggerSuggested;

  /// No description provided for @vsBiggerOptional.
  ///
  /// In en, this message translates to:
  /// **'Try the more accurate model'**
  String get vsBiggerOptional;

  /// No description provided for @vsBiggerBody.
  ///
  /// In en, this message translates to:
  /// **'A one-time download of {size} MB. VoiceFlow re-checks your recordings with it and only switches if it hears you better. Each dictation takes a little longer to finish.'**
  String vsBiggerBody(int size);

  /// No description provided for @vsDownloadBigger.
  ///
  /// In en, this message translates to:
  /// **'Download it'**
  String get vsDownloadBigger;

  /// No description provided for @vsCompare.
  ///
  /// In en, this message translates to:
  /// **'Check my recordings with it'**
  String get vsCompare;

  /// No description provided for @dictIntro.
  ///
  /// In en, this message translates to:
  /// **'Teach VoiceFlow your names, terms and the words it keeps getting wrong.'**
  String get dictIntro;

  /// No description provided for @dictEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. The quick voice setup can fill this in for you in about 2 minutes.'**
  String get dictEmpty;

  /// No description provided for @dictWordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your words'**
  String get dictWordsTitle;

  /// No description provided for @dictWordsBody.
  ///
  /// In en, this message translates to:
  /// **'Names and terms spelled your way, like Supabase or ChatGPT.'**
  String get dictWordsBody;

  /// No description provided for @dictWordLabel.
  ///
  /// In en, this message translates to:
  /// **'Word or name'**
  String get dictWordLabel;

  /// No description provided for @dictAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get dictAdd;

  /// No description provided for @dictNoWords.
  ///
  /// In en, this message translates to:
  /// **'No words yet.'**
  String get dictNoWords;

  /// No description provided for @dictRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get dictRemove;

  /// No description provided for @dictRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed “{item}”'**
  String dictRemoved(String item);

  /// No description provided for @dictFixesTitle.
  ///
  /// In en, this message translates to:
  /// **'Word fixes'**
  String get dictFixesTitle;

  /// No description provided for @dictFixesBody.
  ///
  /// In en, this message translates to:
  /// **'When VoiceFlow hears the first, it writes the second.'**
  String get dictFixesBody;

  /// No description provided for @dictHeardLabel.
  ///
  /// In en, this message translates to:
  /// **'When it hears'**
  String get dictHeardLabel;

  /// No description provided for @dictWriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get dictWriteLabel;

  /// No description provided for @dictNoFixes.
  ///
  /// In en, this message translates to:
  /// **'No fixes yet.'**
  String get dictNoFixes;

  /// No description provided for @setVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice and accuracy'**
  String get setVoiceTitle;

  /// No description provided for @setVoiceBody.
  ///
  /// In en, this message translates to:
  /// **'How well VoiceFlow hears you, and which speech model it uses.'**
  String get setVoiceBody;

  /// No description provided for @setVoiceScore.
  ///
  /// In en, this message translates to:
  /// **'Last voice setup: {pct}% of words heard right'**
  String setVoiceScore(int pct);

  /// No description provided for @setVoiceNotDone.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t done the voice setup yet. It takes 2 to 3 minutes and is optional.'**
  String get setVoiceNotDone;

  /// No description provided for @setVoiceRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo voice setup'**
  String get setVoiceRedo;

  /// No description provided for @setModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Speech model'**
  String get setModelTitle;

  /// No description provided for @setModelInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get setModelInUse;

  /// No description provided for @setModelUse.
  ///
  /// In en, this message translates to:
  /// **'Use this one'**
  String get setModelUse;

  /// No description provided for @setModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Download ({size} MB)'**
  String setModelDownload(int size);

  /// No description provided for @setModelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get setModelRemove;

  /// No description provided for @setModelRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the more accurate model?'**
  String get setModelRemoveTitle;

  /// No description provided for @setModelRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This frees up space. VoiceFlow goes back to the standard model. You can download it again later ({size} MB).'**
  String setModelRemoveBody(int size);

  /// No description provided for @homeVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Make VoiceFlow hear you better'**
  String get homeVoiceTitle;

  /// No description provided for @homeVoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Read a few sentences, about 2 to 3 minutes, and VoiceFlow learns the words it gets wrong for you. Optional.'**
  String get homeVoiceBody;

  /// No description provided for @homeVoiceDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get homeVoiceDismiss;

  /// No description provided for @onbTuneVoice.
  ///
  /// In en, this message translates to:
  /// **'Tune to my voice (2 to 3 min)'**
  String get onbTuneVoice;

  /// No description provided for @packsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String packsRemoveTitle(String name);

  /// No description provided for @packsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The imported pack file is deleted from this device. To use it again, import the file again.'**
  String get packsRemoveBody;

  /// No description provided for @fixButton.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get fixButton;

  /// No description provided for @fixLast.
  ///
  /// In en, this message translates to:
  /// **'Fix last dictation'**
  String get fixLast;

  /// No description provided for @fixTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix this dictation'**
  String get fixTitle;

  /// No description provided for @fixIntro.
  ///
  /// In en, this message translates to:
  /// **'Change the words the app got wrong, then tap Next. Wrong words you fix are saved as word fixes on this device, so the next dictation gets them right. The speech model itself does not change.'**
  String get fixIntro;

  /// No description provided for @fixHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard: {raw}'**
  String fixHeard(String raw);

  /// No description provided for @fixField.
  ///
  /// In en, this message translates to:
  /// **'Correct text'**
  String get fixField;

  /// No description provided for @fixNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get fixNext;

  /// No description provided for @fixNone.
  ///
  /// In en, this message translates to:
  /// **'No word fixes found. Fixes come from a few changed words (up to three in a row) that are also in what was heard. Rewritten sentences and layout changes are not learned.'**
  String get fixNone;

  /// No description provided for @fixReview.
  ///
  /// In en, this message translates to:
  /// **'Word fixes learned'**
  String get fixReview;

  /// No description provided for @fixReviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Each fix was tested on your other saved dictations. Ticked fixes are saved; the ones that would change other dictations or common words start unticked, so check them first.'**
  String get fixReviewIntro;

  /// No description provided for @fixRule.
  ///
  /// In en, this message translates to:
  /// **'“{heard}” → {expected}'**
  String fixRule(String heard, String expected);

  /// No description provided for @fixClean.
  ///
  /// In en, this message translates to:
  /// **'Changes no other saved dictation.'**
  String get fixClean;

  /// No description provided for @fixOthers.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Would also change 1 other saved dictation:} other{Would also change {n} other saved dictations:}}'**
  String fixOthers(int n);

  /// No description provided for @fixEveryday.
  ///
  /// In en, this message translates to:
  /// **'Common word: it may change real speech elsewhere.'**
  String get fixEveryday;

  /// No description provided for @fixEverydayContext.
  ///
  /// In en, this message translates to:
  /// **'Common word: only changed in sentences like this one.'**
  String get fixEverydayContext;

  /// No description provided for @fixSave.
  ///
  /// In en, this message translates to:
  /// **'Save fixes'**
  String get fixSave;

  /// No description provided for @fixSaved.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No fixes saved} =1{1 word fix saved} other{{n} word fixes saved}}'**
  String fixSaved(int n);

  /// No description provided for @fixBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get fixBack;

  /// No description provided for @fixNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No saved dictation to fix yet. Turn on Save history in History, then dictate.'**
  String get fixNoHistory;

  /// No description provided for @setModelChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the file… {percent}%'**
  String setModelChecking(int percent);

  /// No description provided for @setModelUnpacking.
  ///
  /// In en, this message translates to:
  /// **'Unpacking… {percent}%'**
  String setModelUnpacking(int percent);

  /// No description provided for @setModelUnpackingNote.
  ///
  /// In en, this message translates to:
  /// **'This takes a few minutes on a phone. Keep VoiceFlow open; Pause is not available while it unpacks.'**
  String get setModelUnpackingNote;

  /// No description provided for @historyChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get historyChanged;

  /// No description provided for @historyChange.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to} ({by})'**
  String historyChange(String from, String to, String by);

  /// No description provided for @historyByFix.
  ///
  /// In en, this message translates to:
  /// **'your fix'**
  String get historyByFix;

  /// No description provided for @historyByTerm.
  ///
  /// In en, this message translates to:
  /// **'sounds like a Dictionary word'**
  String get historyByTerm;

  /// No description provided for @historyByCloud.
  ///
  /// In en, this message translates to:
  /// **'cloud polish'**
  String get historyByCloud;

  /// No description provided for @historyUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get historyUndo;

  /// No description provided for @historyUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get historyUndone;

  /// No description provided for @historyUndoneNote.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow won\'t change \"{from}\" to \"{to}\" again. Text already typed stays as it is.'**
  String historyUndoneNote(String from, String to);

  /// No description provided for @dictFixContext.
  ///
  /// In en, this message translates to:
  /// **'Only in sentences with: {words}'**
  String dictFixContext(String words);

  /// No description provided for @dictUndoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes you undid'**
  String get dictUndoneTitle;

  /// No description provided for @dictUndoneBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceFlow won\'t make these changes, on the phone or in cloud polish.'**
  String get dictUndoneBody;

  /// No description provided for @dictAllowAgain.
  ///
  /// In en, this message translates to:
  /// **'Allow again'**
  String get dictAllowAgain;

  /// No description provided for @setCleanFlow.
  ///
  /// In en, this message translates to:
  /// **'Clean flow'**
  String get setCleanFlow;

  /// No description provided for @setCleanFlowNote.
  ///
  /// In en, this message translates to:
  /// **'Puts rambling dictation in a clear order: groups your points and drops the back and forth, keeping every fact. Casual mode uses cloud polish only when this is on. History keeps what you said.'**
  String get setCleanFlowNote;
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
