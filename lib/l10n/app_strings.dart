enum AppLanguage {
  english('English'),
  amharic('አማርኛ'),
  afaanOromo('Afaan Oromoo');

  const AppLanguage(this.label);
  final String label;
}

class AppStrings {
  const AppStrings._(this.lang);

  factory AppStrings.of(AppLanguage lang) => AppStrings._(lang);

  final AppLanguage lang;

  String _pick(String en, String am, String om) {
    switch (lang) {
      case AppLanguage.english:
        return en;
      case AppLanguage.amharic:
        return am;
      case AppLanguage.afaanOromo:
        return om;
    }
  }

  String get appName => 'Smart Facade';

  // Welcome screen
  String get welcomeHeadline => _pick(
    'Intelligent Shading.\nSmarter Living.',
    'ብልህ የፀሐይ መከላከያ።\nዘመናዊ ኑሮ።',
    'Gaaddisa Qaroome.\nJireenya Fooyya’aa.',
  );
  String get welcomeSubtitle => _pick(
    'An adaptive window shading system that automatically adjusts temperature and helps create a more comfortable indoor environment.',
    'ሙቀትን በራስ-ሰር በማስተካከል ምቹ የቤት ውስጥ ሁኔታን የሚፈጥር ዘመናዊ የመስኮት መከላከያ ስርዓት።',
    'Sirna gaaddisa foddaa haala qilleensaa ofumaan sirreessuun naannoo mana keessaa mijataa uumu.',
  );
  String get getStarted => _pick('Get Started', 'ጀምር', 'Jalqabi');

  // Sign up screen
  String get createAccount =>
      _pick('Create Account', 'መለያ ይፍጠሩ', 'Akkaawuntii Uumi');
  String get createAccountSubtitle => _pick(
    'Create an account to access your Smart Facade application.',
    'የSmart Facade መተግበሪያዎን ለመጠቀም መለያ ይፍጠሩ።',
    'Appilikeeshinii Smart Facade fayyadamuuf akkaawuntii uumi.',
  );
  String get fullNameLabel => _pick('FULL NAME', 'ሙሉ ስም', 'MAQAA GUUTUU');
  String get fullNameHint => _pick('e.g. Alex Morgan', 'ለምሳሌ፡ አቤል ከበደ', 'fkn. Alex Morgan');
  String get emailLabel =>
      _pick('EMAIL ADDRESS', 'የኢሜይል አድራሻ', 'TEESSOO IMEELII');
  String get emailHint => 'name@example.com';
  String get passwordLabel => _pick('PASSWORD', 'የይለፍ ቃል', 'JECHA DARBII');
  String get confirmPasswordLabel =>
      _pick('CONFIRM PASSWORD', 'የይለፍ ቃል ያረጋግጡ', 'JECHA DARBII MIRKANEESSI');
  String get telemetryBanner => _pick(
    "Connects directly to your zone's bioclimatic envelope sensors and solar heat gain telemetry.",
    'ከክፍልዎ የአየር ሁኔታ ዳሳሾች እና የፀሐይ ሙቀት መለኪያዎች ጋር በቀጥታ ይገናኛል።',
    'Seensaroota qilleensaa fi telemeetirii ho’a aduu naannoo keessanii waliin kallattiin walqabata.',
  );
  String get signUpAction => _pick('Sign Up', 'ተመዝገብ', 'Galmaa’i');
  String get alreadyHaveAccount =>
      _pick('Already have an account?', 'መለያ አለዎት?', 'Akkaawuntii qabduu?');
  String get logIn => _pick('Log In', 'ግባ', 'Seeni');

  // Log in screen
  String get welcomeBack => _pick('Welcome Back', 'እንኳን ደህና መጡ', 'Baga Nagaan Deebitan');
  String get logInSubtitle => _pick(
    'Log in to access your Smart Facade.',
    'የSmart Facade ስርዓትዎን ለመክፈት ይግቡ።',
    'Smart Facade keessan argachuuf seenaa.',
  );
  String get dontHaveAccount =>
      _pick("Don't have an account?", 'መለያ የለዎትም?', 'Akkaawuntii hin qabduu?');
  String get signUp => _pick('Sign Up', 'ተመዝገብ', 'Galmaa’i');

  // Home dashboard
  String get welcomeGreeting => _pick('Welcome!', 'እንኳን ደህና መጡ!', 'Baga Nagaan Dhuftan!');
  String get homeSubtitle => _pick(
    "Here's your window environment.",
    'የመስኮትዎ ወቅታዊ ሁኔታ ይህ ነው።',
    'Haalli foddaa keessanii kana fakkaata.',
  );
  String get currentLouverPosition =>
      _pick('CURRENT LOUVER POSITION', 'የአሁኑ የመስኮት አንግል', 'HAALA FODDAA AMMAA');
  String get optimizedForDaylighting => _pick(
    'Optimized for daylighting',
    'ለቀን ብርሃን የተመቻቸ',
    'Ifa guyyaatiif kan mijaa’e',
  );
  String get operatingMode => _pick('OPERATING MODE', 'የአሰራር ሁኔታ', 'HAALA HOJII');
  String get automatic => _pick('Automatic', 'ራስ-ሰር', 'Ofumaan');
  String get manual => _pick('Manual', 'በእጅ', 'Harkaan');
  String get automaticDescription => _pick(
    'The system adjusts the louvers based on environmental conditions.',
    'ስርዓቱ እንደ አየር ሁኔታው መስኮቱን በራስ-ሰር ያስተካክላል።',
    'Sirnichi haala naannoo irratti hundaa’uun ofumaan sirreessa.',
  );
  String get manualDescription => _pick(
    'Adjust the louver position yourself.',
    'የመስኮቱን አቀማመጥ እራስዎ ያስተካክሉ።',
    'Haala foddaa ofii keessaniin sirreessaa.',
  );
  String get temperature => _pick('Temperature', 'ሙቀት', 'Ho’a');
  String get humidity => _pick('Humidity', 'እርጥበት', 'Jiidhina');
  String get lightIntensity => _pick('Light', 'ብርሃን', 'Ifa');
  String get esp32Device => _pick('ESP32', 'ESP32', 'ESP32');
  String get waiting => _pick('Waiting', 'በመጠባበቅ ላይ', 'Eegaa jira');
  String get systemStatus => _pick('System Status', 'የስርዓት ሁኔታ', 'Haala Sirnaa');
  String get connected => _pick('Connected', 'ተገናኝቷል', 'Walqabateera');
  String get offline => _pick('Offline', 'ከመስመር ውጭ', 'Sarara Ala');
  String get reconnecting => _pick('Reconnecting...', 'በመገናኘት ላይ...', 'Walqabsiisaa jira...');

  // Control screen
  String get windowControl => _pick('Window Control', 'የመስኮት መቆጣጠሪያ', 'To’annoo Foddaa');
  String get windowControlSubtitle => _pick(
    'Manage how your louvers respond to sunlight.',
    'መስኮቶችዎ ለፀሐይ ብርሃን እንዴት ምላሽ እንደሚሰጡ ያስተዳድሩ።',
    'Foddaan keessan ifa aduutiif akkamitti deebii akka kennu to’adhaa.',
  );
  String get automaticActive =>
      _pick('Automatic Active', 'ራስ-ሰር ንቁ ነው', 'Ofumaan Hojjechaa Jira');
  String get manualActive =>
      _pick('Manual Active', 'በእጅ ንቁ ነው', 'Harkaan Hojjechaa Jira');
  String get currentPosition => _pick('CURRENT POSITION', 'የአሁኑ አቀማመጥ', 'BAKKA AMMAA');
  String get smartFacadePrototype =>
      _pick('Smart Facade Prototype', 'Smart Facade ፕሮቶታይፕ', 'Pirootootaayippii Smart Facade');
  String get currentLouverAngle =>
      _pick('Current louver angle', 'የአሁኑ የመስኮት አንግል', 'Kofa foddaa ammaa');
  String get optimizedForDaylightReg => _pick(
    'Optimized for daylight regulation',
    'ለቀን ብርሃን ቁጥጥር የተመቻቸ',
    'To’annoo ifa guyyaatiif mijaa’e',
  );
  String get adjustLouverAngle =>
      _pick('Adjust Louver Angle', 'የመስኮት አንግል ያስተካክሉ', 'Kofa Foddaa Sirreessi');
  String get autoLocked => _pick('Auto Locked', 'በራስ-ሰር የተቆለፈ', 'Ofumaan Cufame');
  String get switchToManualHint => _pick(
    'Switch to Manual mode to enable direct slider adjustment.',
    'በእጅ ለማስተካከል ወደ Manual ሁኔታ ይቀይሩ።',
    'Harkaan sirreessuuf gara haala Manual jijjiiraa.',
  );
  String get dragSliderHint => _pick(
    'Drag the slider to adjust the louver angle.',
    'የመስኮቱን አንግል ለማስተካከል ተንሸራታቹን ይጎትቱ።',
    'Kofa foddaa sirreessuuf sarara harkisaa.',
  );
  String get closedLabel => _pick('Closed', 'ዝግ', 'Cufaa');
  String get balancedLabel => _pick('Balanced', 'ሚዛናዊ', 'Madaalawaa');
  String get fullOpenLabel => _pick('Full Open', 'ሙሉ ክፍት', 'Guutuu Banaa');
  String get sensorRegulation => _pick(
    'TEMPERATURE & LIGHT REGULATION',
    'የሙቀት እና ብርሃን ቁጥጥር',
    'TO’ANNOO HO’AA FI IFAA',
  );
  String get calculatedAngle => _pick(
    'Calculated Angle',
    'የተሰላ አንግል',
    'Kofa Herregame',
  );
  String get actualServoPosition => _pick(
    'Actual Servo',
    'ትክክለኛ ሰርቮ',
    'Bakka Servo',
  );
  String get tempOpensHint => _pick(
    'Higher temp opens window',
    'ከፍተኛ ሙቀት መስኮቱን ይከፍታል',
    'Ho’i olaanaan foddaa bana',
  );
  String get lightReducesHint => _pick(
    'Higher light reduces glare',
    'ከፍተኛ ብርሃን መክፈቻውን ይቀንሳል',
    'Ifni olaanaan banaa hir’isa',
  );
  String get servoPositioned => _pick('Positioned', 'ተቀምጧል', 'Dhaabbateera');
  String get servoMoving => _pick('Moving', 'በመንቀሳቀስ ላይ', 'Socho’aa jira');
  String get servoIdle => _pick('Idle', 'ዝግጁ', 'Qophaa’aa');

  // Settings screen
  String get settings => _pick('Settings', 'ቅንብሮች', 'Qindaa’ina');
  String get settingsSubtitle => _pick(
    'Customize your app experience.',
    'የመተግበሪያዎን አጠቃቀም ያብጁ።',
    'Muuxannoo appilikeeshinii keessanii sirreessaa.',
  );
  String get deviceConnection =>
      _pick('DEVICE CONNECTION', 'የመሳሪያ ግንኙነት', 'WALQUNNAMTII MEESHAA');
  String get nodeMcuName => 'Smart Facade Node MCU';
  String get localWifiOnline =>
      _pick('Local Wi-Fi • Online', 'የአካባቢ Wi-Fi • መስመር ላይ', 'Wi-Fi Naannoo • Online');
  String get localWifiOffline =>
      _pick('Local Wi-Fi • Offline', 'የአካባቢ Wi-Fi • ከመስመር ውጭ', 'Wi-Fi Naannoo • Sarara Ala');
  String get deviceIpLabel =>
      _pick('NodeMCU IP Address', 'የNodeMCU IP አድራሻ', 'Teessoo IP NodeMCU');
  String get save => _pick('Save', 'አስቀምጥ', 'Olkaa’i');
  String get reconnectDevice =>
      _pick('Reconnect Device', 'መሳሪያውን እንደገና ያገናኙ', 'Meeshaa Irra Deebi’ii Walqabsiisi');
  String get languageSection => _pick('LANGUAGE', 'ቋንቋ', 'AFAAN');
  String get appLanguage => _pick('App Language', 'የመተግበሪያ ቋንቋ', 'Afaan Appii');
  String get selected => _pick('Selected', 'የተመረጠ', 'Kan filatame');
  String get appearance => _pick('APPEARANCE', 'ገጽታ', 'BIFA');
  String get themeMode => _pick('Theme Mode', 'የገጽታ ሁኔታ', 'Haala Bifa');
  String get lightMode => _pick('Light Mode', 'ብርሃን', 'Ifa');
  String get darkMode => _pick('Dark Mode', 'ጨለማ', 'Dukkana');
  String get lightShort => _pick('Light', 'ብርሃን', 'Ifa');
  String get darkShort => _pick('Dark', 'ጨለማ', 'Dukkana');
  String get about => _pick('ABOUT', 'ስለ መተግበሪያው', 'WAA’EE');
  String get versionTag => 'Version 1.0';
  String get aboutDescription => _pick(
    'An adaptive window shading system designed to regulate sunlight and improve indoor comfort.',
    'የፀሐይ ብርሃንን ለመቆጣጠር እና የቤት ውስጥ ምቾትን ለማሻሻል የተነደፈ ዘመናዊ የመስኮት መከላከያ ስርዓት።',
    'Sirna gaaddisa foddaa ifa aduu to’achuu fi mijatina mana keessaa fooyyessuuf qophaa’e.',
  );

  // Logout
  String get logOut => _pick('Log Out', 'ውጣ', 'Ba’i');
  String get logOutQuestion => _pick('Log Out?', 'መውጣት ይፈልጋሉ?', 'Ba’uu Barbaadduu?');
  String get logOutConfirmation => _pick(
    'Are you sure you want to log out of your account?',
    'ከመለያዎ መውጣት እንደሚፈልጉ እርግጠኛ ነዎት?',
    'Akkaawuntii keessan keessaa ba’uu akka barbaaddan mirkaneeffattaniittuu?',
  );
  String get cancel => _pick('Cancel', 'ሰርዝ', 'Haqi');
  String get facadePersistsSafely => _pick(
    'Façade automation persists safely',
    'የመስኮት አውቶሜሽን በአስተማማኝ ሁኔታ ይቀጥላል',
    'Hojii ofumaan foddaa nageenyaan itti fufa',
  );

  // Bottom Navigation
  String get navHome => _pick('Home', 'መነሻ', 'Mana');
  String get navControl => _pick('Control', 'መቆጣጠሪያ', 'To’annoo');
  String get navSettings => _pick('Settings', 'ቅንብሮች', 'Qindaa’ina');
}
