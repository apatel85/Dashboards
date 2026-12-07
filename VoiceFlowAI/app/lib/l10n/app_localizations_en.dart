// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'VoiceFlow';

  @override
  String get navHome => 'Home';

  @override
  String get navStyle => 'Style';

  @override
  String get navDictionary => 'Dictionary';

  @override
  String get navPacks => 'Packs';

  @override
  String get navHistory => 'History';

  @override
  String get navSettings => 'Settings';

  @override
  String get comingLater =>
      'Not built yet. This page arrives in a later update.';

  @override
  String get stateIdle => 'Ready';

  @override
  String get stateListening => 'Listening…';

  @override
  String get stateProcessing => 'Transcribing…';

  @override
  String get statePolishing => 'Polishing…';

  @override
  String stateInserted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '✓ $_temp0';
  }

  @override
  String get undo => 'Undo';

  @override
  String get cancel => 'Cancel';

  @override
  String profileLabel(String name) {
    return 'Profile: $name';
  }

  @override
  String get noticeNoSpeech => 'Didn\'t catch that';

  @override
  String get noticeNoMicrophone => 'No microphone found';

  @override
  String get noticeModelMissing => 'Speech model not installed';

  @override
  String get noticeInsertFailed => 'Couldn\'t type here. Text saved.';

  @override
  String get noticeAdminWindow =>
      'This window needs VoiceFlow run as admin. Text saved.';

  @override
  String get noticePasswordField => 'Dictation is off in password fields';

  @override
  String get noticeCloudLimit => 'Free limit reached. Used on-device cleanup.';

  @override
  String get actionOpenSettings => 'Open settings';

  @override
  String get actionDownload => 'Download';

  @override
  String get actionCopy => 'Copy';

  @override
  String get homeStatusTitle => 'Status';

  @override
  String homeHotkeyReminder(String hotkey) {
    return 'Hold $hotkey and speak. Double-tap for hands-free.';
  }

  @override
  String get tryItTitle => 'Try it';

  @override
  String get tryItHint =>
      'Type or paste what you would say, for example: um we shipped twelve features';

  @override
  String get tryItOutput => 'Result';

  @override
  String get tryItEmpty => 'Your cleaned-up text appears here.';

  @override
  String get tryItCopied => 'Copied';

  @override
  String get recentTitle => 'Recent dictations';

  @override
  String recentEmpty(String hotkey) {
    return 'No dictations yet. Hold $hotkey and speak.';
  }

  @override
  String get styleTitle => 'Style';

  @override
  String get styleIntro =>
      'Pick how your words are cleaned up. Examples use the on-device formatter.';

  @override
  String get styleBefore => 'You say';

  @override
  String get styleAfter => 'You get';

  @override
  String get styleDefault => 'Default';

  @override
  String get styleMakeDefault => 'Make default';

  @override
  String get privacyPromise =>
      'Your audio and text stay on this device unless you switch on Cloud polish.';

  @override
  String get trayStillRunning => 'VoiceFlow is still running here';

  @override
  String get recordButton => 'Record';

  @override
  String get stopButton => 'Stop';

  @override
  String get recordHint =>
      'Press Record, speak, then press Stop. The text is copied for you.';

  @override
  String get onbTitle => 'Set up VoiceFlow';

  @override
  String onbStep(int n) {
    return 'Step $n of 4';
  }

  @override
  String get onbWelcomeTitle => 'Welcome';

  @override
  String get onbWelcomeBody => 'VoiceFlow turns your voice into clean text.';

  @override
  String get onbMicTitle => 'Choose your microphone';

  @override
  String get onbMicHint => 'Say something. The bar moves when we can hear you.';

  @override
  String get onbMicAllow => 'Allow microphone';

  @override
  String get onbMicNone => 'No microphone found';

  @override
  String get onbMicDenied =>
      'Microphone access is off. Turn it on in system settings.';

  @override
  String get onbModelTitle => 'Download the speech model';

  @override
  String onbModelBody(int size) {
    return 'One-time download, $size MB. After this, dictation works offline.';
  }

  @override
  String get onbDownload => 'Download';

  @override
  String get onbPause => 'Pause';

  @override
  String get onbRetry => 'Try again';

  @override
  String onbDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get onbVerifying => 'Checking the file…';

  @override
  String get onbExtracting =>
      'Unpacking… keep VoiceFlow open until it finishes.';

  @override
  String get onbInstalled => 'Speech model installed';

  @override
  String get onbPaused => 'Paused. Your progress is saved.';

  @override
  String get onbModelFailed =>
      'The download did not finish. Your progress is saved.';

  @override
  String get onbModelIntegrity =>
      'The file failed its safety check and was discarded. Try again.';

  @override
  String get onbTryTitle => 'Try it';

  @override
  String get onbTrySentence =>
      'Read this aloud: “Hi John, thanks for the update. Can we meet Thursday?”';

  @override
  String get onbNext => 'Next';

  @override
  String get onbBack => 'Back';

  @override
  String get onbSkip => 'Skip';

  @override
  String get onbDone => 'You\'re set';

  @override
  String get setupTitle => 'Set up VoiceFlow';

  @override
  String get setupIntro => 'Five quick steps. Your voice stays on this phone.';

  @override
  String get setupMic => 'Allow the microphone';

  @override
  String get setupMicBody =>
      'Needed to hear you. Audio is processed on this phone and never saved.';

  @override
  String get setupMicButton => 'Allow microphone';

  @override
  String get setupMicDenied =>
      'Microphone access is off. Turn it on in the system settings for VoiceFlow.';

  @override
  String get setupModel => 'Download the speech model';

  @override
  String get setupTry => 'Try it';

  @override
  String get setupTryBody =>
      'Tap the box, then tap the floating VoiceFlow button and speak.';

  @override
  String get setupTryHint => 'Dictate here';

  @override
  String get setupDone => 'Done';

  @override
  String get packsIntro =>
      'Packs teach VoiceFlow the words, abbreviations and note templates of your work. They only change what you dictate while they are on.';

  @override
  String get packsActive => 'On (top one wins a conflict)';

  @override
  String get packsAvailable => 'Available';

  @override
  String get packsNoneActive => 'No pack is on.';

  @override
  String get packsImport => 'Import a pack file';

  @override
  String packsImported(String name) {
    return 'Pack added: $name';
  }

  @override
  String get packsRefusedTitle => 'This pack could not be used';

  @override
  String packsRefusedFile(String file) {
    return 'File: $file';
  }

  @override
  String get packsOk => 'OK';

  @override
  String get packsLocalOnly => 'Stays on this device';

  @override
  String get packsMoveUp => 'Higher priority';

  @override
  String get packsMoveDown => 'Lower priority';

  @override
  String get packsRemove => 'Remove';

  @override
  String packsDetails(int words, String version) {
    return '$words words · version $version';
  }

  @override
  String get packsProblems => 'Packs that could not be loaded';

  @override
  String get packsDismiss => 'Dismiss';

  @override
  String packSuggest(String name) {
    return 'Turn on the $name pack?';
  }

  @override
  String get packSuggestOn => 'Turn on';

  @override
  String packSuggestWhy(String why) {
    return 'Suggested because of: $why';
  }

  @override
  String get setTitle => 'Settings';

  @override
  String get setCloudTitle => 'Cloud polish';

  @override
  String get setCloudBody =>
      'Optional. After the on-device formatting, VoiceFlow can ask an AI service to tidy your text a little more. Only text is sent, never audio. Off by default.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyIntro =>
      'Every dictation is saved here on this device: what the speech engine heard next to what was typed, so you can see where the conversion helps or goes wrong. Password fields are never saved. Kept for 7 days, up to 200 dictations.';

  @override
  String get historySave => 'Save history on this device';

  @override
  String get historySaveNote =>
      'Stored unencrypted in the app\'s private folder. Turn off to stop saving; Clear removes everything.';

  @override
  String get historyEmpty =>
      'Nothing saved yet. Dictate something and it will appear here.';

  @override
  String get historySearch => 'Search what was heard or typed';

  @override
  String get historyHeard => 'Heard (raw)';

  @override
  String get historyTyped => 'Typed (converted)';

  @override
  String get historyOlder =>
      '(not saved: this entry is from before raw text was kept)';

  @override
  String get historyCopyHeard => 'Copy heard';

  @override
  String get historyCopyTyped => 'Copy typed';

  @override
  String get historyRerun => 'Run today\'s rules again';

  @override
  String get historySame => 'Same result as when it was typed.';

  @override
  String get historyDiffers => 'Different result with today\'s rules:';

  @override
  String get historyCopyReport => 'Copy report';

  @override
  String get historyCopied => 'Copied';

  @override
  String get historyClear => 'Clear all';

  @override
  String get historyClearAsk =>
      'Remove every saved dictation from this device?';

  @override
  String get historyRefresh => 'Refresh';

  @override
  String get historyPolished => 'polished';

  @override
  String historyFellBack(String why) {
    return 'fell back: $why';
  }

  @override
  String get styleSpokenForms => 'Write \"gonna\" as \"going to\" in Casual';

  @override
  String get styleSpokenFormsNote =>
      'Turn this off to keep \"gonna\", \"wanna\" and \"gotta\" exactly as you say them.';

  @override
  String get styleToneLevel => 'Tone level';

  @override
  String get styleToneNeutral => 'Neutral';

  @override
  String get styleToneFormal => 'Formal';

  @override
  String get styleToneNote =>
      'Neutral keeps contractions and sounds direct and polite. Formal writes full sentences without contractions. You can also say \"make this formal\" or \"professional mode\" at the start of a dictation.';

  @override
  String get setCloudSwitch => 'Use cloud polish';

  @override
  String get setCloudPrivacyNote =>
      'Privacy: on Google\'s free Gemini tier, the terms allow submitted text and replies to be used to improve Google\'s products, and people may read them. Paid tiers do not carry that term. VoiceFlow always makes an offline result first and only replaces it with a polished one that passes its checks.';

  @override
  String get setMaskSwitch => 'Hide names and numbers from the cloud';

  @override
  String get setMaskNote =>
      'Names, numbers, amounts, dates, e-mail addresses and phone numbers are swapped for placeholders before sending, and put back on this device after the reply.';

  @override
  String get setConsentTitle => 'Send text for polishing?';

  @override
  String get setConsentBody =>
      'When this is on, the text you dictate (never your voice) is sent to a function run for this app (hosted by Supabase), which passes it to an AI service (Google Gemini\'s free tier, with Groq or OpenRouter as backups) and returns a tidier version. These services see your words, and Gemini\'s free tier may use them to improve Google\'s products. It is not used while a pack that keeps data on this device is on. You can turn it off at any time.';

  @override
  String get setConsentAgree => 'I agree, turn on';

  @override
  String get setCancel => 'Cancel';

  @override
  String get setPresetProxy => 'VoiceFlow service (hosted)';

  @override
  String get setPresetOllama => 'A server on this computer (Ollama)';

  @override
  String get setOllamaUrl => 'Server address';

  @override
  String get setOllamaModel => 'Model name';

  @override
  String get setTest => 'Test polish';

  @override
  String get setTesting => 'Testing…';

  @override
  String setTodayCount(int n) {
    return 'Requests today: $n';
  }

  @override
  String get setPrivacyTitle => 'Privacy';

  @override
  String get setPrivacyBody =>
      'Audio from dictation stays on this device and is not saved. If you do the voice setup, its recordings are kept on this device until you delete them. No accounts, analytics or crash reports. Dictated text is kept in the History page on this device (raw and converted, 7 days) unless you turn that off there. Settings and imported packs are stored in your user data folder.';

  @override
  String get setGeneralTitle => 'General';

  @override
  String get setSounds => 'Sounds';

  @override
  String get setBackupTitle => 'Back up and restore';

  @override
  String get setBackupBody =>
      'Settings, dictionary and pack choices as a small file. It never contains keys or dictated text, and it cannot turn cloud polish on: you do that here, on each device.';

  @override
  String get setExport => 'Copy settings to clipboard';

  @override
  String get setExported => 'Copied.';

  @override
  String get setImport => 'Restore from a file';

  @override
  String get setImported => 'Settings restored.';

  @override
  String get setImportRefused => 'This file could not be used';

  @override
  String get setAboutTitle => 'About';

  @override
  String setVersion(String v) {
    return 'Version $v';
  }

  @override
  String get setLicenses => 'Open-source licenses';

  @override
  String get setupOverlay => 'Allow the floating button';

  @override
  String get setupOverlayBody =>
      'Lets VoiceFlow show a small button over other apps. Find VoiceFlow in the list and switch it on.';

  @override
  String get setupOverlayButton => 'Open display settings';

  @override
  String get setupAccess => 'Turn on the typing service';

  @override
  String get setupAccessBody =>
      'VoiceFlow types your words into the box you are using through an Android accessibility service. It only inserts text you dictated, never reads or stores what is on screen, and refuses password fields. Open the list, choose VoiceFlow and switch it on.';

  @override
  String get setupAccessButton => 'Open accessibility settings';

  @override
  String get setupBubble => 'Show the floating button';

  @override
  String get setupBubbleBody =>
      'Puts the button on screen. Tap it to start dictating, tap again to stop. Drag it anywhere.';

  @override
  String get setupBubbleButton => 'Show button';

  @override
  String get setupAccessRestricted =>
      'If VoiceFlow is greyed out or says \"App was denied access\", Android is protecting you from apps installed outside the Play Store. Tap \"Open app info\", then the ⋮ menu at the top right, then \"Allow restricted settings\". After that, switch the service on.';

  @override
  String get setupAppInfoButton => 'Open app info';

  @override
  String get setAiTitle => 'AI Prompting';

  @override
  String get setAiBody =>
      'How a dictated AI prompt is laid out and how long its answer should be. Claude, ChatGPT and other AI apps are recognised automatically.';

  @override
  String get setPromptFormat => 'Prompt layout';

  @override
  String get setFormatAuto =>
      'Automatic (XML tags for Claude, ### sections for ChatGPT, labelled lines otherwise)';

  @override
  String get setFormatLabels => 'Labelled lines (Task: …)';

  @override
  String get setFormatXml => 'XML tags (<task>…</task>)';

  @override
  String get setFormatMarkdown => 'Markdown sections (### Task)';

  @override
  String get setAiLength => 'Answer length';

  @override
  String get setLengthConcise =>
      'Start concise (about 200 words) and offer more detail';

  @override
  String get setLengthAsSaid => 'Exactly what I say (no added length)';

  @override
  String get styleAppsTitle => 'Style for each app';

  @override
  String get styleAppsBody =>
      'VoiceFlow picks a style from the app you are typing in: email apps Professional, work chat Business, personal chat Casual, AI apps AI Prompting. Change any of them here. Apps not listed use your default style.';

  @override
  String get styleAppAuto => 'Automatic';

  @override
  String get styleAppAddTitle => 'Add another app';

  @override
  String get styleAppAddHint => 'Tap to choose an app';

  @override
  String get styleAppAddButton => 'Add';

  @override
  String get stylePickTitle => 'Choose an app';

  @override
  String get stylePickSearch => 'Search apps';

  @override
  String get stylePickLoading => 'Looking for apps…';

  @override
  String get stylePickEmpty =>
      'No app list is available here. Type the app id above to use it.';

  @override
  String stylePickUse(String id) {
    return 'Use \"$id\" as the app id';
  }

  @override
  String get legalTerms => 'Terms of Use';

  @override
  String get legalPrivacy => 'Privacy Notice';

  @override
  String get legalDisclaimers => 'Disclaimers';

  @override
  String get legalLoadFailed =>
      'This document could not be opened. Reinstall the app if this keeps happening.';

  @override
  String get legalAcceptTitle => 'Before you start';

  @override
  String get legalPoint1 =>
      'Dictation runs on this device. Your voice is never sent anywhere.';

  @override
  String get legalPoint2 =>
      'Cloud polish is off until you turn it on. When on, your text (not audio) goes to an AI service to be tidied.';

  @override
  String get legalPoint3 =>
      'The app can mishear words, names and numbers. Read the text before you send it.';

  @override
  String get legalPoint4 =>
      'VoiceFlow is provided as is, without warranties. The documents below explain the details.';

  @override
  String get legalAgree =>
      'I\'m 18 or older and I agree to the Terms of Use and the Privacy Notice';

  @override
  String get legalContinue => 'Continue';

  @override
  String get vsTitle => 'Voice setup';

  @override
  String get vsOpen => 'Tune to my voice';

  @override
  String get vsIntroTitle => 'Help VoiceFlow hear you better';

  @override
  String get vsIntroBody =>
      'Read up to 20 short sentences aloud, about 2 to 3 minutes. VoiceFlow checks how well it heard you, suggests spellings for words it gets wrong, and tells you if the more accurate speech model would help. You can stop after 5 sentences.';

  @override
  String get vsIntroPrivacy =>
      'Your recordings stay on this device. They are used only to score the setup and suggest fixes, are never uploaded, and you can delete them at any time in Settings.';

  @override
  String get vsConsent =>
      'I agree to VoiceFlow recording my voice on this device for this setup';

  @override
  String get vsStart => 'Start';

  @override
  String get vsNotNow => 'Not now';

  @override
  String vsProgress(int n, int total) {
    return 'Sentence $n of $total';
  }

  @override
  String get vsReadThis =>
      'Tap Record, read this in your normal voice, then tap Stop';

  @override
  String get vsRecord => 'Record';

  @override
  String get vsStop => 'Stop';

  @override
  String get vsListening => 'Listening… it stops by itself after 15 seconds.';

  @override
  String get vsChecking => 'Checking what VoiceFlow heard…';

  @override
  String get vsErrorMic =>
      'The microphone could not start. Check that VoiceFlow may use it, then try again.';

  @override
  String get vsErrorShort =>
      'That was too short to check. Tap Record and read the whole sentence.';

  @override
  String get vsErrorModel =>
      'The speech model could not check that recording. Try again, or finish with the sentences you have.';

  @override
  String vsLastHeard(String text) {
    return 'Last sentence, VoiceFlow heard: “$text”';
  }

  @override
  String get vsSkipSentence => 'Skip this sentence';

  @override
  String vsFinishNow(int count) {
    return 'Finish with $count read';
  }

  @override
  String get vsComparing =>
      'Checking your recordings with the more accurate model. This can take a minute.';

  @override
  String vsResultTitle(int pct) {
    return 'VoiceFlow heard $pct% of your words right';
  }

  @override
  String get vsResultGreat =>
      'That\'s very good. The fixes below sort out the few words it missed.';

  @override
  String get vsResultGood =>
      'Good. Keep the fixes below and it will get your usual words right.';

  @override
  String get vsResultLow =>
      'About one word in ten or more was wrong. The more accurate model and the fixes below should help.';

  @override
  String vsCompareSwitched(int standard, int bigger) {
    return 'Standard model: $standard%. More accurate model: $bigger%. VoiceFlow now uses the more accurate model.';
  }

  @override
  String vsCompareKept(int standard, int bigger) {
    return 'Standard model: $standard%. More accurate model: $bigger%. The standard model stays, as it did as well or better.';
  }

  @override
  String get vsFixesTitle => 'Word fixes';

  @override
  String get vsFixesBody =>
      'Ticked fixes are applied every time you dictate. Change them later on the Dictionary page.';

  @override
  String vsFixLine(String heard, String expected) {
    return '“$heard” → $expected';
  }

  @override
  String get vsFixCheck =>
      'Unticked: these are everyday words, so this fix could change other sentences.';

  @override
  String get vsTermsTitle => 'Add to your dictionary';

  @override
  String get vsSave => 'Save and finish';

  @override
  String get vsSaved => 'Voice setup saved';

  @override
  String get vsDeleteRecordings => 'Delete my recordings';

  @override
  String get vsRecordingsDeleted => 'Voice setup recordings deleted';

  @override
  String get vsBiggerSuggested => 'The more accurate model should help';

  @override
  String get vsBiggerOptional => 'Try the more accurate model';

  @override
  String vsBiggerBody(int size) {
    return 'A one-time download of $size MB. VoiceFlow re-checks your recordings with it and only switches if it hears you better. Each dictation takes a little longer to finish.';
  }

  @override
  String get vsDownloadBigger => 'Download it';

  @override
  String get vsCompare => 'Check my recordings with it';

  @override
  String get dictIntro =>
      'Teach VoiceFlow your names, terms and the words it keeps getting wrong.';

  @override
  String get dictEmpty =>
      'Nothing here yet. The quick voice setup can fill this in for you in about 2 minutes.';

  @override
  String get dictWordsTitle => 'Your words';

  @override
  String get dictWordsBody =>
      'Names and terms spelled your way, like Supabase or ChatGPT.';

  @override
  String get dictWordLabel => 'Word or name';

  @override
  String get dictAdd => 'Add';

  @override
  String get dictNoWords => 'No words yet.';

  @override
  String get dictRemove => 'Remove';

  @override
  String dictRemoved(String item) {
    return 'Removed “$item”';
  }

  @override
  String get dictFixesTitle => 'Word fixes';

  @override
  String get dictFixesBody =>
      'When VoiceFlow hears the first, it writes the second.';

  @override
  String get dictHeardLabel => 'When it hears';

  @override
  String get dictWriteLabel => 'Write';

  @override
  String get dictNoFixes => 'No fixes yet.';

  @override
  String get setVoiceTitle => 'Voice and accuracy';

  @override
  String get setVoiceBody =>
      'How well VoiceFlow hears you, and which speech model it uses.';

  @override
  String setVoiceScore(int pct) {
    return 'Last voice setup: $pct% of words heard right';
  }

  @override
  String get setVoiceNotDone =>
      'You haven\'t done the voice setup yet. It takes 2 to 3 minutes and is optional.';

  @override
  String get setVoiceRedo => 'Redo voice setup';

  @override
  String get setModelTitle => 'Speech model';

  @override
  String get setModelInUse => 'In use';

  @override
  String get setModelUse => 'Use this one';

  @override
  String setModelDownload(int size) {
    return 'Download ($size MB)';
  }

  @override
  String get setModelRemove => 'Remove';

  @override
  String get setModelRemoveTitle => 'Remove the more accurate model?';

  @override
  String setModelRemoveBody(int size) {
    return 'This frees up space. VoiceFlow goes back to the standard model. You can download it again later ($size MB).';
  }

  @override
  String get homeVoiceTitle => 'Make VoiceFlow hear you better';

  @override
  String get homeVoiceBody =>
      'Read a few sentences, about 2 to 3 minutes, and VoiceFlow learns the words it gets wrong for you. Optional.';

  @override
  String get homeVoiceDismiss => 'Not now';

  @override
  String get onbTuneVoice => 'Tune to my voice (2 to 3 min)';

  @override
  String packsRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get packsRemoveBody =>
      'The imported pack file is deleted from this device. To use it again, import the file again.';

  @override
  String get fixButton => 'Fix';

  @override
  String get fixLast => 'Fix last dictation';

  @override
  String get fixTitle => 'Fix this dictation';

  @override
  String get fixIntro =>
      'Change the words the app got wrong, then tap Next. Wrong words you fix are saved as word fixes on this device, so the next dictation gets them right. The speech model itself does not change.';

  @override
  String fixHeard(String raw) {
    return 'Heard: $raw';
  }

  @override
  String get fixField => 'Correct text';

  @override
  String get fixNext => 'Next';

  @override
  String get fixNone =>
      'No word fixes found. Fixes come from a few changed words (up to three in a row) that are also in what was heard. Rewritten sentences and layout changes are not learned.';

  @override
  String get fixReview => 'Word fixes learned';

  @override
  String get fixReviewIntro =>
      'Each fix was tested on your other saved dictations. Ticked fixes are saved; the ones that would change other dictations or common words start unticked, so check them first.';

  @override
  String fixRule(String heard, String expected) {
    return '“$heard” → $expected';
  }

  @override
  String get fixClean => 'Changes no other saved dictation.';

  @override
  String fixOthers(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Would also change $n other saved dictations:',
      one: 'Would also change 1 other saved dictation:',
    );
    return '$_temp0';
  }

  @override
  String get fixEveryday => 'Common word: it may change real speech elsewhere.';

  @override
  String get fixEverydayContext =>
      'Common word: only changed in sentences like this one.';

  @override
  String get fixSave => 'Save fixes';

  @override
  String fixSaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n word fixes saved',
      one: '1 word fix saved',
      zero: 'No fixes saved',
    );
    return '$_temp0';
  }

  @override
  String get fixBack => 'Back';

  @override
  String get fixNoHistory =>
      'No saved dictation to fix yet. Turn on Save history in History, then dictate.';

  @override
  String setModelChecking(int percent) {
    return 'Checking the file… $percent%';
  }

  @override
  String setModelUnpacking(int percent) {
    return 'Unpacking… $percent%';
  }

  @override
  String get setModelUnpackingNote =>
      'This takes a few minutes on a phone. Keep VoiceFlow open; Pause is not available while it unpacks.';

  @override
  String get historyChanged => 'Changed';

  @override
  String historyChange(String from, String to, String by) {
    return '$from → $to ($by)';
  }

  @override
  String get historyByFix => 'your fix';

  @override
  String get historyByTerm => 'sounds like a Dictionary word';

  @override
  String get historyByCloud => 'cloud polish';

  @override
  String get historyUndo => 'Undo';

  @override
  String get historyUndone => 'Undone';

  @override
  String historyUndoneNote(String from, String to) {
    return 'VoiceFlow won\'t change \"$from\" to \"$to\" again. Text already typed stays as it is.';
  }

  @override
  String dictFixContext(String words) {
    return 'Only in sentences with: $words';
  }

  @override
  String get dictUndoneTitle => 'Changes you undid';

  @override
  String get dictUndoneBody =>
      'VoiceFlow won\'t make these changes, on the phone or in cloud polish.';

  @override
  String get dictAllowAgain => 'Allow again';

  @override
  String get setCleanFlow => 'Clean flow';

  @override
  String get setCleanFlowNote =>
      'Puts rambling dictation in a clear order: groups your points and drops the back and forth, keeping every fact. Casual mode uses cloud polish only when this is on. History keeps what you said.';
}
