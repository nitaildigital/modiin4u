import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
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
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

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
    Locale('he'),
  ];

  /// No description provided for @appName.
  ///
  /// In he, this message translates to:
  /// **'מודיעין בשבילך'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In he, this message translates to:
  /// **'בית'**
  String get navHome;

  /// No description provided for @navBusinesses.
  ///
  /// In he, this message translates to:
  /// **'עסקים'**
  String get navBusinesses;

  /// No description provided for @navMap.
  ///
  /// In he, this message translates to:
  /// **'מפה'**
  String get navMap;

  /// No description provided for @navNews.
  ///
  /// In he, this message translates to:
  /// **'חדשות'**
  String get navNews;

  /// No description provided for @navMunicipal.
  ///
  /// In he, this message translates to:
  /// **'עירייה'**
  String get navMunicipal;

  /// No description provided for @goodMorning.
  ///
  /// In he, this message translates to:
  /// **'בוקר טוב'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In he, this message translates to:
  /// **'צהריים טובים'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In he, this message translates to:
  /// **'ערב טוב'**
  String get goodEvening;

  /// No description provided for @whatAreYouLookingFor.
  ///
  /// In he, this message translates to:
  /// **'מה אתה מחפש היום?'**
  String get whatAreYouLookingFor;

  /// No description provided for @searchPlaceholder.
  ///
  /// In he, this message translates to:
  /// **'חיפוש במודיעין...'**
  String get searchPlaceholder;

  /// No description provided for @ask.
  ///
  /// In he, this message translates to:
  /// **'שאל'**
  String get ask;

  /// No description provided for @discoverModiin.
  ///
  /// In he, this message translates to:
  /// **'גלו את מודיעין'**
  String get discoverModiin;

  /// No description provided for @popularNearYou.
  ///
  /// In he, this message translates to:
  /// **'פופולרי בקרבתך'**
  String get popularNearYou;

  /// No description provided for @upcomingEvents.
  ///
  /// In he, this message translates to:
  /// **'אירועים קרובים'**
  String get upcomingEvents;

  /// No description provided for @latestNews.
  ///
  /// In he, this message translates to:
  /// **'חדשות אחרונות'**
  String get latestNews;

  /// No description provided for @apartmentsNearYou.
  ///
  /// In he, this message translates to:
  /// **'דירות בקרבתך'**
  String get apartmentsNearYou;

  /// No description provided for @seeAll.
  ///
  /// In he, this message translates to:
  /// **'ראה הכל'**
  String get seeAll;

  /// No description provided for @restaurants.
  ///
  /// In he, this message translates to:
  /// **'מסעדות'**
  String get restaurants;

  /// No description provided for @events.
  ///
  /// In he, this message translates to:
  /// **'אירועים'**
  String get events;

  /// No description provided for @realEstate.
  ///
  /// In he, this message translates to:
  /// **'נדל\"ן'**
  String get realEstate;

  /// No description provided for @news.
  ///
  /// In he, this message translates to:
  /// **'חדשות'**
  String get news;

  /// No description provided for @deals.
  ///
  /// In he, this message translates to:
  /// **'מבצעים'**
  String get deals;

  /// No description provided for @signIn.
  ///
  /// In he, this message translates to:
  /// **'התחברות'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In he, this message translates to:
  /// **'הרשמה'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In he, this message translates to:
  /// **'התנתקות'**
  String get signOut;

  /// No description provided for @email.
  ///
  /// In he, this message translates to:
  /// **'אימייל'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In he, this message translates to:
  /// **'הזינו את כתובת האימייל'**
  String get emailHint;

  /// No description provided for @welcomeBack.
  ///
  /// In he, this message translates to:
  /// **'ברוכים השבים! 👋'**
  String get welcomeBack;

  /// No description provided for @signInSubtitle.
  ///
  /// In he, this message translates to:
  /// **'שמחים לראות אתכם שוב!'**
  String get signInSubtitle;

  /// No description provided for @noAccount.
  ///
  /// In he, this message translates to:
  /// **'אין לכם חשבון?'**
  String get noAccount;

  /// No description provided for @confirm.
  ///
  /// In he, this message translates to:
  /// **'אישור'**
  String get confirm;

  /// No description provided for @errEnterEmail.
  ///
  /// In he, this message translates to:
  /// **'הזינו כתובת אימייל'**
  String get errEnterEmail;

  /// No description provided for @errTooMany.
  ///
  /// In he, this message translates to:
  /// **'יותר מדי ניסיונות. המתינו רגע ונסו שוב.'**
  String get errTooMany;

  /// No description provided for @errNoConnection.
  ///
  /// In he, this message translates to:
  /// **'אין חיבור. בדקו את הרשת ונסו שוב.'**
  String get errNoConnection;

  /// No description provided for @errCouldNotSave.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לשמור. נסו שוב.'**
  String get errCouldNotSave;

  /// No description provided for @somethingWentWrong.
  ///
  /// In he, this message translates to:
  /// **'משהו השתבש'**
  String get somethingWentWrong;

  /// No description provided for @tryAgain.
  ///
  /// In he, this message translates to:
  /// **'נסו שוב'**
  String get tryAgain;

  /// No description provided for @settings.
  ///
  /// In he, this message translates to:
  /// **'הגדרות'**
  String get settings;

  /// No description provided for @notifications.
  ///
  /// In he, this message translates to:
  /// **'התראות'**
  String get notifications;

  /// No description provided for @access.
  ///
  /// In he, this message translates to:
  /// **'גישה'**
  String get access;

  /// No description provided for @account.
  ///
  /// In he, this message translates to:
  /// **'חשבון'**
  String get account;

  /// No description provided for @display.
  ///
  /// In he, this message translates to:
  /// **'תצוגה'**
  String get display;

  /// No description provided for @language.
  ///
  /// In he, this message translates to:
  /// **'שפה'**
  String get language;

  /// No description provided for @receiveNotifications.
  ///
  /// In he, this message translates to:
  /// **'קבלת התראות'**
  String get receiveNotifications;

  /// No description provided for @receiveNotificationsHint.
  ///
  /// In he, this message translates to:
  /// **'כבו כדי להפסיק לקבל התראות'**
  String get receiveNotificationsHint;

  /// No description provided for @notifyNews.
  ///
  /// In he, this message translates to:
  /// **'חדשות ועדכונים'**
  String get notifyNews;

  /// No description provided for @notifyNewsHint.
  ///
  /// In he, this message translates to:
  /// **'חדשות מקומיות, עדכוני עירייה'**
  String get notifyNewsHint;

  /// No description provided for @notifyDeals.
  ///
  /// In he, this message translates to:
  /// **'הטבות ומבצעים'**
  String get notifyDeals;

  /// No description provided for @notifyDealsHint.
  ///
  /// In he, this message translates to:
  /// **'קופונים חדשים מעסקים'**
  String get notifyDealsHint;

  /// No description provided for @notifyNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'עדכוני שכונה'**
  String get notifyNeighborhood;

  /// No description provided for @notifyNeighborhoodHint.
  ///
  /// In he, this message translates to:
  /// **'אירועים ועדכונים רלוונטיים לשכונה שלך'**
  String get notifyNeighborhoodHint;

  /// No description provided for @accessLocation.
  ///
  /// In he, this message translates to:
  /// **'מיקום'**
  String get accessLocation;

  /// No description provided for @accessLocationHint.
  ///
  /// In he, this message translates to:
  /// **'למציאת עסקים ואירועים קרובים אליכם'**
  String get accessLocationHint;

  /// No description provided for @accessHealth.
  ///
  /// In he, this message translates to:
  /// **'נתוני כושר'**
  String get accessHealth;

  /// No description provided for @accessHealthHint.
  ///
  /// In he, this message translates to:
  /// **'לספירת צעדים ואתגרים'**
  String get accessHealthHint;

  /// No description provided for @darkMode.
  ///
  /// In he, this message translates to:
  /// **'מצב כהה'**
  String get darkMode;

  /// No description provided for @signInToSavePrefs.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לשמור את ההעדפות שלכם'**
  String get signInToSavePrefs;

  /// No description provided for @deleteAccount.
  ///
  /// In he, this message translates to:
  /// **'מחיקת חשבון'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In he, this message translates to:
  /// **'פעולה זו תמחק את כל הנתונים שלך לצמיתות. האם להמשיך?'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה למחוק את החשבון. נסו שוב מאוחר יותר.'**
  String get deleteAccountFailed;

  /// No description provided for @cancel.
  ///
  /// In he, this message translates to:
  /// **'ביטול'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In he, this message translates to:
  /// **'מחיקה'**
  String get delete;

  /// No description provided for @favorites.
  ///
  /// In he, this message translates to:
  /// **'מועדפים'**
  String get favorites;

  /// No description provided for @signInToSave.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לשמור'**
  String get signInToSave;

  /// No description provided for @noFavoritesYet.
  ///
  /// In he, this message translates to:
  /// **'אין עדיין מועדפים'**
  String get noFavoritesYet;

  /// No description provided for @noFavoritesHint.
  ///
  /// In he, this message translates to:
  /// **'שמרו מקומות ופריטים שאהבתם'**
  String get noFavoritesHint;

  /// No description provided for @signInToSeeFavorites.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לראות את המועדפים שלכם'**
  String get signInToSeeFavorites;

  /// No description provided for @openingHours.
  ///
  /// In he, this message translates to:
  /// **'שעות פתיחה'**
  String get openingHours;

  /// No description provided for @closed.
  ///
  /// In he, this message translates to:
  /// **'סגור'**
  String get closed;

  /// No description provided for @about.
  ///
  /// In he, this message translates to:
  /// **'אודות {name}'**
  String about(String name);

  /// No description provided for @reviewsFor.
  ///
  /// In he, this message translates to:
  /// **'ביקורות על {name}'**
  String reviewsFor(String name);

  /// No description provided for @noReviewsYet.
  ///
  /// In he, this message translates to:
  /// **'אין עדיין ביקורות'**
  String get noReviewsYet;

  /// No description provided for @noReviewsHint.
  ///
  /// In he, this message translates to:
  /// **'היו הראשונים לכתוב ביקורת על המקום הזה'**
  String get noReviewsHint;

  /// No description provided for @noPhotosYet.
  ///
  /// In he, this message translates to:
  /// **'אין עדיין תמונות'**
  String get noPhotosYet;

  /// No description provided for @basedOnReviews.
  ///
  /// In he, this message translates to:
  /// **'מבוסס על {count} ביקורות'**
  String basedOnReviews(int count);

  /// No description provided for @seeMore.
  ///
  /// In he, this message translates to:
  /// **'הצג עוד'**
  String get seeMore;

  /// No description provided for @seeLess.
  ///
  /// In he, this message translates to:
  /// **'הצג פחות'**
  String get seeLess;

  /// No description provided for @haveYouVisited.
  ///
  /// In he, this message translates to:
  /// **'ביקרתם ב{name}?'**
  String haveYouVisited(String name);

  /// No description provided for @searchResults.
  ///
  /// In he, this message translates to:
  /// **'תוצאות חיפוש'**
  String get searchResults;

  /// No description provided for @resultsCount.
  ///
  /// In he, this message translates to:
  /// **'{count} תוצאות'**
  String resultsCount(int count);

  /// No description provided for @noResults.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו תוצאות'**
  String get noResults;

  /// No description provided for @noResultsHint.
  ///
  /// In he, this message translates to:
  /// **'נסו חיפוש אחר'**
  String get noResultsHint;

  /// No description provided for @all.
  ///
  /// In he, this message translates to:
  /// **'הכל'**
  String get all;

  /// No description provided for @noAdminAccess.
  ///
  /// In he, this message translates to:
  /// **'אין לך גישה לאזור הניהול'**
  String get noAdminAccess;

  /// No description provided for @backHome.
  ///
  /// In he, this message translates to:
  /// **'חזרה לדף הבית'**
  String get backHome;

  /// No description provided for @password.
  ///
  /// In he, this message translates to:
  /// **'סיסמה'**
  String get password;

  /// No description provided for @passwordHint.
  ///
  /// In he, this message translates to:
  /// **'הזינו סיסמה'**
  String get passwordHint;

  /// No description provided for @rememberMe.
  ///
  /// In he, this message translates to:
  /// **'זכור אותי'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In he, this message translates to:
  /// **'שכחתם סיסמה?'**
  String get forgotPassword;

  /// No description provided for @errEnterPassword.
  ///
  /// In he, this message translates to:
  /// **'הזינו סיסמה'**
  String get errEnterPassword;

  /// No description provided for @errEnterEmailFirst.
  ///
  /// In he, this message translates to:
  /// **'הזינו קודם את כתובת האימייל'**
  String get errEnterEmailFirst;

  /// No description provided for @resetLinkSent.
  ///
  /// In he, this message translates to:
  /// **'אם קיים חשבון עם הכתובת הזו, נשלח אליה קישור לאיפוס.'**
  String get resetLinkSent;

  /// No description provided for @errWrongCredentials.
  ///
  /// In he, this message translates to:
  /// **'האימייל או הסיסמה אינם נכונים.'**
  String get errWrongCredentials;

  /// No description provided for @errEmailNotConfirmed.
  ///
  /// In he, this message translates to:
  /// **'יש לאשר את כתובת האימייל. בדקו את תיבת הדואר.'**
  String get errEmailNotConfirmed;

  /// No description provided for @errPasswordsDoNotMatch.
  ///
  /// In he, this message translates to:
  /// **'הסיסמאות אינן תואמות'**
  String get errPasswordsDoNotMatch;

  /// No description provided for @errPasswordTooShort.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה חייבת להכיל לפחות 8 תווים'**
  String get errPasswordTooShort;

  /// No description provided for @createAccount.
  ///
  /// In he, this message translates to:
  /// **'יצירת חשבון'**
  String get createAccount;

  /// No description provided for @accountCreatedCheckEmail.
  ///
  /// In he, this message translates to:
  /// **'החשבון נוצר. אשרו את כתובת האימייל כדי להתחבר.'**
  String get accountCreatedCheckEmail;

  /// No description provided for @currentPassword.
  ///
  /// In he, this message translates to:
  /// **'סיסמה נוכחית'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In he, this message translates to:
  /// **'סיסמה חדשה'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In he, this message translates to:
  /// **'אימות סיסמה חדשה'**
  String get confirmNewPassword;

  /// No description provided for @changePassword.
  ///
  /// In he, this message translates to:
  /// **'שינוי סיסמה'**
  String get changePassword;

  /// No description provided for @passwordChanged.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה שונתה'**
  String get passwordChanged;

  /// No description provided for @errCurrentPasswordWrong.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה הנוכחית אינה נכונה'**
  String get errCurrentPasswordWrong;

  /// No description provided for @errAgreeToTerms.
  ///
  /// In he, this message translates to:
  /// **'יש לאשר את תנאי השימוש'**
  String get errAgreeToTerms;

  /// No description provided for @chooseStrongPassword.
  ///
  /// In he, this message translates to:
  /// **'למען האבטחה שלכם, בחרו סיסמה חזקה.'**
  String get chooseStrongPassword;

  /// No description provided for @resendConfirmation.
  ///
  /// In he, this message translates to:
  /// **'שליחת אימות שוב'**
  String get resendConfirmation;

  /// No description provided for @confirmationResent.
  ///
  /// In he, this message translates to:
  /// **'שלחנו שוב את הודעת האימות.'**
  String get confirmationResent;

  /// No description provided for @checkYourEmail.
  ///
  /// In he, this message translates to:
  /// **'בדקו את האימייל'**
  String get checkYourEmail;

  /// No description provided for @emailConfirmed.
  ///
  /// In he, this message translates to:
  /// **'האימייל אומת!'**
  String get emailConfirmed;

  /// No description provided for @emailConfirmedWeb.
  ///
  /// In he, this message translates to:
  /// **'כתובת האימייל שלכם אומתה. חזרו לאפליקציה והתחברו.'**
  String get emailConfirmedWeb;

  /// No description provided for @emailConfirmedApp.
  ///
  /// In he, this message translates to:
  /// **'כתובת האימייל שלכם אומתה. אפשר להתחיל.'**
  String get emailConfirmedApp;

  /// No description provided for @confirmationFailed.
  ///
  /// In he, this message translates to:
  /// **'האימות נכשל'**
  String get confirmationFailed;

  /// No description provided for @confirmationFailedHint.
  ///
  /// In he, this message translates to:
  /// **'ייתכן שהקישור פג תוקף או שכבר נעשה בו שימוש. נסו לשלוח אותו שוב.'**
  String get confirmationFailedHint;

  /// No description provided for @dealsNearYou.
  ///
  /// In he, this message translates to:
  /// **'מבצעים בקרבתך'**
  String get dealsNearYou;

  /// No description provided for @summerSpecial.
  ///
  /// In he, this message translates to:
  /// **'מבצע קיץ'**
  String get summerSpecial;

  /// No description provided for @kosher.
  ///
  /// In he, this message translates to:
  /// **'כשר'**
  String get kosher;

  /// No description provided for @forSale.
  ///
  /// In he, this message translates to:
  /// **'למכירה'**
  String get forSale;

  /// No description provided for @forRent.
  ///
  /// In he, this message translates to:
  /// **'להשכרה'**
  String get forRent;

  /// No description provided for @rooms.
  ///
  /// In he, this message translates to:
  /// **'{count} חדרים'**
  String rooms(int count);

  /// No description provided for @monthShortJan.
  ///
  /// In he, this message translates to:
  /// **'ינו'**
  String get monthShortJan;

  /// No description provided for @monthShortFeb.
  ///
  /// In he, this message translates to:
  /// **'פבר'**
  String get monthShortFeb;

  /// No description provided for @monthShortMar.
  ///
  /// In he, this message translates to:
  /// **'מרץ'**
  String get monthShortMar;

  /// No description provided for @monthShortApr.
  ///
  /// In he, this message translates to:
  /// **'אפר'**
  String get monthShortApr;

  /// No description provided for @monthShortMay.
  ///
  /// In he, this message translates to:
  /// **'מאי'**
  String get monthShortMay;

  /// No description provided for @monthShortJun.
  ///
  /// In he, this message translates to:
  /// **'יונ'**
  String get monthShortJun;

  /// No description provided for @monthShortJul.
  ///
  /// In he, this message translates to:
  /// **'יול'**
  String get monthShortJul;

  /// No description provided for @monthShortAug.
  ///
  /// In he, this message translates to:
  /// **'אוג'**
  String get monthShortAug;

  /// No description provided for @monthShortSep.
  ///
  /// In he, this message translates to:
  /// **'ספט'**
  String get monthShortSep;

  /// No description provided for @monthShortOct.
  ///
  /// In he, this message translates to:
  /// **'אוק'**
  String get monthShortOct;

  /// No description provided for @monthShortNov.
  ///
  /// In he, this message translates to:
  /// **'נוב'**
  String get monthShortNov;

  /// No description provided for @monthShortDec.
  ///
  /// In he, this message translates to:
  /// **'דצמ'**
  String get monthShortDec;

  /// No description provided for @monthJan.
  ///
  /// In he, this message translates to:
  /// **'ינואר'**
  String get monthJan;

  /// No description provided for @monthFeb.
  ///
  /// In he, this message translates to:
  /// **'פברואר'**
  String get monthFeb;

  /// No description provided for @monthMar.
  ///
  /// In he, this message translates to:
  /// **'מרץ'**
  String get monthMar;

  /// No description provided for @monthApr.
  ///
  /// In he, this message translates to:
  /// **'אפריל'**
  String get monthApr;

  /// No description provided for @monthMay.
  ///
  /// In he, this message translates to:
  /// **'מאי'**
  String get monthMay;

  /// No description provided for @monthJun.
  ///
  /// In he, this message translates to:
  /// **'יוני'**
  String get monthJun;

  /// No description provided for @monthJul.
  ///
  /// In he, this message translates to:
  /// **'יולי'**
  String get monthJul;

  /// No description provided for @monthAug.
  ///
  /// In he, this message translates to:
  /// **'אוגוסט'**
  String get monthAug;

  /// No description provided for @monthSep.
  ///
  /// In he, this message translates to:
  /// **'ספטמבר'**
  String get monthSep;

  /// No description provided for @monthOct.
  ///
  /// In he, this message translates to:
  /// **'אוקטובר'**
  String get monthOct;

  /// No description provided for @monthNov.
  ///
  /// In he, this message translates to:
  /// **'נובמבר'**
  String get monthNov;

  /// No description provided for @monthDec.
  ///
  /// In he, this message translates to:
  /// **'דצמבר'**
  String get monthDec;

  /// No description provided for @profile.
  ///
  /// In he, this message translates to:
  /// **'פרופיל'**
  String get profile;

  /// No description provided for @personalDetails.
  ///
  /// In he, this message translates to:
  /// **'פרטים אישיים'**
  String get personalDetails;

  /// No description provided for @editProfile.
  ///
  /// In he, this message translates to:
  /// **'עריכת פרופיל'**
  String get editProfile;

  /// No description provided for @manageYourAlerts.
  ///
  /// In he, this message translates to:
  /// **'ניהול ההתראות שלך'**
  String get manageYourAlerts;

  /// No description provided for @savedPlacesListings.
  ///
  /// In he, this message translates to:
  /// **'מקומות ומודעות שנשמרו'**
  String get savedPlacesListings;

  /// No description provided for @appPreferences.
  ///
  /// In he, this message translates to:
  /// **'העדפות אפליקציה'**
  String get appPreferences;

  /// No description provided for @stepsReviewsRewards.
  ///
  /// In he, this message translates to:
  /// **'הביקורות והתגובות שלך'**
  String get stepsReviewsRewards;

  /// No description provided for @stepsChallengesRewards.
  ///
  /// In he, this message translates to:
  /// **'צעדים, אתגרים ותגמולים'**
  String get stepsChallengesRewards;

  /// No description provided for @myActivity.
  ///
  /// In he, this message translates to:
  /// **'הפעילות שלי'**
  String get myActivity;

  /// No description provided for @propertiesYouPosted.
  ///
  /// In he, this message translates to:
  /// **'הנכסים שפרסמתם'**
  String get propertiesYouPosted;

  /// No description provided for @myApartments.
  ///
  /// In he, this message translates to:
  /// **'הדירות שלי'**
  String get myApartments;

  /// No description provided for @faqsContactUs.
  ///
  /// In he, this message translates to:
  /// **'שאלות נפוצות ויצירת קשר'**
  String get faqsContactUs;

  /// No description provided for @helpSupport.
  ///
  /// In he, this message translates to:
  /// **'עזרה ותמיכה'**
  String get helpSupport;

  /// No description provided for @manageContentUsers.
  ///
  /// In he, this message translates to:
  /// **'ניהול תכנים ומשתמשים'**
  String get manageContentUsers;

  /// No description provided for @controlCenter.
  ///
  /// In he, this message translates to:
  /// **'מרכז הבקרה'**
  String get controlCenter;

  /// No description provided for @realEstateBroker.
  ///
  /// In he, this message translates to:
  /// **'מתווך נדל״ן'**
  String get realEstateBroker;

  /// No description provided for @resident.
  ///
  /// In he, this message translates to:
  /// **'תושב'**
  String get resident;

  /// No description provided for @businesses.
  ///
  /// In he, this message translates to:
  /// **'עסקים'**
  String get businesses;

  /// No description provided for @business.
  ///
  /// In he, this message translates to:
  /// **'עסק'**
  String get business;

  /// No description provided for @event.
  ///
  /// In he, this message translates to:
  /// **'אירוע'**
  String get event;

  /// No description provided for @saveThingsYouLove.
  ///
  /// In he, this message translates to:
  /// **'שמרו מקומות ופריטים שאהבתם'**
  String get saveThingsYouLove;

  /// No description provided for @fullName.
  ///
  /// In he, this message translates to:
  /// **'שם מלא'**
  String get fullName;

  /// No description provided for @phone.
  ///
  /// In he, this message translates to:
  /// **'טלפון'**
  String get phone;

  /// No description provided for @enterYourPhone.
  ///
  /// In he, this message translates to:
  /// **'הזינו מספר טלפון'**
  String get enterYourPhone;

  /// No description provided for @neighborhood.
  ///
  /// In he, this message translates to:
  /// **'שכונה'**
  String get neighborhood;

  /// No description provided for @familyStatus.
  ///
  /// In he, this message translates to:
  /// **'מצב משפחתי'**
  String get familyStatus;

  /// No description provided for @single.
  ///
  /// In he, this message translates to:
  /// **'רווק/ה'**
  String get single;

  /// No description provided for @married.
  ///
  /// In he, this message translates to:
  /// **'נשוי/אה'**
  String get married;

  /// No description provided for @divorced.
  ///
  /// In he, this message translates to:
  /// **'גרוש/ה'**
  String get divorced;

  /// No description provided for @widowed.
  ///
  /// In he, this message translates to:
  /// **'אלמן/ה'**
  String get widowed;

  /// No description provided for @doYouHaveAPet.
  ///
  /// In he, this message translates to:
  /// **'יש לכם חיית מחמד?'**
  String get doYouHaveAPet;

  /// No description provided for @yes.
  ///
  /// In he, this message translates to:
  /// **'כן'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In he, this message translates to:
  /// **'לא'**
  String get no;

  /// No description provided for @dateOfBirth.
  ///
  /// In he, this message translates to:
  /// **'תאריך לידה'**
  String get dateOfBirth;

  /// No description provided for @saveChanges.
  ///
  /// In he, this message translates to:
  /// **'שמירת שינויים'**
  String get saveChanges;

  /// No description provided for @chooseStrongNewPassword.
  ///
  /// In he, this message translates to:
  /// **'לביטחונכם, בחרו סיסמה חדשה וחזקה.'**
  String get chooseStrongNewPassword;

  /// No description provided for @enterCurrentPassword.
  ///
  /// In he, this message translates to:
  /// **'הזינו סיסמה נוכחית'**
  String get enterCurrentPassword;

  /// No description provided for @enterNewPassword.
  ///
  /// In he, this message translates to:
  /// **'הזינו סיסמה חדשה'**
  String get enterNewPassword;

  /// No description provided for @reEnterNewPassword.
  ///
  /// In he, this message translates to:
  /// **'הזינו שוב את הסיסמה החדשה'**
  String get reEnterNewPassword;

  /// No description provided for @searchForHelp.
  ///
  /// In he, this message translates to:
  /// **'חיפוש עזרה'**
  String get searchForHelp;

  /// No description provided for @stillNeedHelp.
  ///
  /// In he, this message translates to:
  /// **'עדיין צריכים עזרה?'**
  String get stillNeedHelp;

  /// No description provided for @contactOurSupportTeam.
  ///
  /// In he, this message translates to:
  /// **'צרו קשר עם צוות התמיכה שלנו'**
  String get contactOurSupportTeam;

  /// No description provided for @contactUs.
  ///
  /// In he, this message translates to:
  /// **'צרו קשר'**
  String get contactUs;

  /// No description provided for @selectHint.
  ///
  /// In he, this message translates to:
  /// **'בחרו'**
  String get selectHint;

  /// No description provided for @addApartment.
  ///
  /// In he, this message translates to:
  /// **'הוספת דירה'**
  String get addApartment;

  /// No description provided for @stepBasics.
  ///
  /// In he, this message translates to:
  /// **'מידע בסיסי'**
  String get stepBasics;

  /// No description provided for @stepDetails.
  ///
  /// In he, this message translates to:
  /// **'פרטים'**
  String get stepDetails;

  /// No description provided for @stepPhotos.
  ///
  /// In he, this message translates to:
  /// **'תמונות'**
  String get stepPhotos;

  /// No description provided for @next.
  ///
  /// In he, this message translates to:
  /// **'הבא'**
  String get next;

  /// No description provided for @submitForApproval.
  ///
  /// In he, this message translates to:
  /// **'שליחה לאישור'**
  String get submitForApproval;

  /// No description provided for @basicInformation.
  ///
  /// In he, this message translates to:
  /// **'פרטים בסיסיים'**
  String get basicInformation;

  /// No description provided for @fillInPropertyDetails.
  ///
  /// In he, this message translates to:
  /// **'מלאו את הפרטים הבסיסיים על הדירה.'**
  String get fillInPropertyDetails;

  /// No description provided for @listingType.
  ///
  /// In he, this message translates to:
  /// **'סוג המודעה'**
  String get listingType;

  /// No description provided for @propertyType.
  ///
  /// In he, this message translates to:
  /// **'סוג הנכס'**
  String get propertyType;

  /// No description provided for @selectPropertyType.
  ///
  /// In he, this message translates to:
  /// **'בחרו סוג נכס'**
  String get selectPropertyType;

  /// No description provided for @listingTitle.
  ///
  /// In he, this message translates to:
  /// **'כותרת'**
  String get listingTitle;

  /// No description provided for @listingTitleHint.
  ///
  /// In he, this message translates to:
  /// **'לדוגמה: דירת 3 חדרים במרכז העיר'**
  String get listingTitleHint;

  /// No description provided for @price.
  ///
  /// In he, this message translates to:
  /// **'מחיר'**
  String get price;

  /// No description provided for @enterPrice.
  ///
  /// In he, this message translates to:
  /// **'הזינו מחיר'**
  String get enterPrice;

  /// No description provided for @pricePerMonth.
  ///
  /// In he, this message translates to:
  /// **'מחיר לחודש'**
  String get pricePerMonth;

  /// No description provided for @address.
  ///
  /// In he, this message translates to:
  /// **'כתובת'**
  String get address;

  /// No description provided for @enterAddress.
  ///
  /// In he, this message translates to:
  /// **'הזינו כתובת'**
  String get enterAddress;

  /// No description provided for @selectRooms.
  ///
  /// In he, this message translates to:
  /// **'בחרו מספר חדרים'**
  String get selectRooms;

  /// No description provided for @bathrooms.
  ///
  /// In he, this message translates to:
  /// **'חדרי רחצה'**
  String get bathrooms;

  /// No description provided for @selectBathrooms.
  ///
  /// In he, this message translates to:
  /// **'בחרו מספר חדרי רחצה'**
  String get selectBathrooms;

  /// No description provided for @propTypeApartment.
  ///
  /// In he, this message translates to:
  /// **'דירה'**
  String get propTypeApartment;

  /// No description provided for @propTypePenthouse.
  ///
  /// In he, this message translates to:
  /// **'פנטהאוז'**
  String get propTypePenthouse;

  /// No description provided for @propTypeGarden.
  ///
  /// In he, this message translates to:
  /// **'דירת גן'**
  String get propTypeGarden;

  /// No description provided for @propTypeDuplex.
  ///
  /// In he, this message translates to:
  /// **'דופלקס'**
  String get propTypeDuplex;

  /// No description provided for @propTypeVilla.
  ///
  /// In he, this message translates to:
  /// **'וילה'**
  String get propTypeVilla;

  /// No description provided for @propTypeStudio.
  ///
  /// In he, this message translates to:
  /// **'סטודיו'**
  String get propTypeStudio;

  /// No description provided for @propTypeOther.
  ///
  /// In he, this message translates to:
  /// **'אחר'**
  String get propTypeOther;

  /// No description provided for @apartmentDetails.
  ///
  /// In he, this message translates to:
  /// **'פרטי הדירה'**
  String get apartmentDetails;

  /// No description provided for @addMoreDetails.
  ///
  /// In he, this message translates to:
  /// **'הוסיפו פרטים נוספים על הדירה.'**
  String get addMoreDetails;

  /// No description provided for @description.
  ///
  /// In he, this message translates to:
  /// **'תיאור'**
  String get description;

  /// No description provided for @describeYourApartment.
  ///
  /// In he, this message translates to:
  /// **'תארו את הדירה, המאפיינים והיתרונות'**
  String get describeYourApartment;

  /// No description provided for @floor.
  ///
  /// In he, this message translates to:
  /// **'קומה'**
  String get floor;

  /// No description provided for @totalFloors.
  ///
  /// In he, this message translates to:
  /// **'סה״כ קומות'**
  String get totalFloors;

  /// No description provided for @areaSqm.
  ///
  /// In he, this message translates to:
  /// **'שטח (מ״ר)'**
  String get areaSqm;

  /// No description provided for @enterArea.
  ///
  /// In he, this message translates to:
  /// **'הזינו שטח'**
  String get enterArea;

  /// No description provided for @amenities.
  ///
  /// In he, this message translates to:
  /// **'מתקנים'**
  String get amenities;

  /// No description provided for @amenityBalcony.
  ///
  /// In he, this message translates to:
  /// **'מרפסת'**
  String get amenityBalcony;

  /// No description provided for @amenityParking.
  ///
  /// In he, this message translates to:
  /// **'חניה'**
  String get amenityParking;

  /// No description provided for @amenityElevator.
  ///
  /// In he, this message translates to:
  /// **'מעלית'**
  String get amenityElevator;

  /// No description provided for @amenityStorage.
  ///
  /// In he, this message translates to:
  /// **'מחסן'**
  String get amenityStorage;

  /// No description provided for @amenityMamad.
  ///
  /// In he, this message translates to:
  /// **'ממ״ד'**
  String get amenityMamad;

  /// No description provided for @addPhotos.
  ///
  /// In he, this message translates to:
  /// **'הוספת תמונות'**
  String get addPhotos;

  /// No description provided for @uploadApartmentPhotos.
  ///
  /// In he, this message translates to:
  /// **'הוסיפו תמונות ברורות ומושכות שיציגו את הדירה.'**
  String get uploadApartmentPhotos;

  /// No description provided for @mainImage.
  ///
  /// In he, this message translates to:
  /// **'תמונת שער'**
  String get mainImage;

  /// No description provided for @firstPhotoIsCover.
  ///
  /// In he, this message translates to:
  /// **'התמונה הראשונה תשמש כתמונת השער'**
  String get firstPhotoIsCover;

  /// No description provided for @listingSubmitted.
  ///
  /// In he, this message translates to:
  /// **'המודעה נשלחה!'**
  String get listingSubmitted;

  /// No description provided for @submittedForApproval.
  ///
  /// In he, this message translates to:
  /// **'הדירה שלכם נשלחה לאישור.'**
  String get submittedForApproval;

  /// No description provided for @listingBeingReviewed.
  ///
  /// In he, this message translates to:
  /// **'המודעה שלכם נמצאת כעת בבדיקה.'**
  String get listingBeingReviewed;

  /// No description provided for @checkStatusAnytime.
  ///
  /// In he, this message translates to:
  /// **'תוכלו לבדוק את סטטוס המודעה בכל עת'**
  String get checkStatusAnytime;

  /// No description provided for @backToMyApartments.
  ///
  /// In he, this message translates to:
  /// **'חזרה לדירות שלי'**
  String get backToMyApartments;

  /// No description provided for @statusPending.
  ///
  /// In he, this message translates to:
  /// **'ממתין לאישור'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In he, this message translates to:
  /// **'מאושר'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In he, this message translates to:
  /// **'נדחה'**
  String get statusRejected;

  /// No description provided for @noApartmentsYet.
  ///
  /// In he, this message translates to:
  /// **'עדיין אין דירות'**
  String get noApartmentsYet;

  /// No description provided for @addYourFirstApartment.
  ///
  /// In he, this message translates to:
  /// **'הוסיפו את הדירה הראשונה שלכם כדי להתחיל.'**
  String get addYourFirstApartment;

  /// No description provided for @searchApartments.
  ///
  /// In he, this message translates to:
  /// **'חיפוש דירות'**
  String get searchApartments;

  /// No description provided for @noApartmentsMatch.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו דירות מתאימות'**
  String get noApartmentsMatch;

  /// No description provided for @errTitleRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין כותרת'**
  String get errTitleRequired;

  /// No description provided for @errPriceRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין מחיר'**
  String get errPriceRequired;

  /// No description provided for @errCouldNotSubmit.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לשלוח. נסו שוב.'**
  String get errCouldNotSubmit;

  /// No description provided for @saveDraft.
  ///
  /// In he, this message translates to:
  /// **'שמירת טיוטה'**
  String get saveDraft;

  /// No description provided for @draftSaved.
  ///
  /// In he, this message translates to:
  /// **'הטיוטה נשמרה. אפשר להשלים אותה מ״הדירות שלי״.'**
  String get draftSaved;

  /// No description provided for @errCouldNotSaveDraft.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לשמור את הטיוטה. נסו שוב.'**
  String get errCouldNotSaveDraft;

  /// No description provided for @statusDraft.
  ///
  /// In he, this message translates to:
  /// **'טיוטה'**
  String get statusDraft;

  /// No description provided for @continueEditing.
  ///
  /// In he, this message translates to:
  /// **'המשך עריכה'**
  String get continueEditing;

  /// No description provided for @signInToPostListing.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לפרסם מודעה'**
  String get signInToPostListing;

  /// No description provided for @roomsLabel.
  ///
  /// In he, this message translates to:
  /// **'חדרים'**
  String get roomsLabel;

  /// No description provided for @submittedForApprovalLong.
  ///
  /// In he, this message translates to:
  /// **'הדירה שלכם נשלחה לאישור. נבדוק את הפרטים ונפרסם אותה לאחר האישור.'**
  String get submittedForApprovalLong;

  /// No description provided for @checkStatusAnytimeLong.
  ///
  /// In he, this message translates to:
  /// **'תוכלו לבדוק את סטטוס המודעה בכל עת בעמוד ״הדירות שלי״.'**
  String get checkStatusAnytimeLong;

  /// No description provided for @pendingApproval.
  ///
  /// In he, this message translates to:
  /// **'ממתין לאישור'**
  String get pendingApproval;

  /// No description provided for @submittedOn.
  ///
  /// In he, this message translates to:
  /// **'נשלח ב-{date}'**
  String submittedOn(String date);

  /// No description provided for @pricePerMonthValue.
  ///
  /// In he, this message translates to:
  /// **'{price} לחודש'**
  String pricePerMonthValue(String price);

  /// No description provided for @aboutThisProperty.
  ///
  /// In he, this message translates to:
  /// **'על הנכס'**
  String get aboutThisProperty;

  /// No description provided for @propertySpecs.
  ///
  /// In he, this message translates to:
  /// **'מפרט הנכס'**
  String get propertySpecs;

  /// No description provided for @agent.
  ///
  /// In he, this message translates to:
  /// **'איש קשר'**
  String get agent;

  /// No description provided for @contact.
  ///
  /// In he, this message translates to:
  /// **'צור קשר'**
  String get contact;

  /// No description provided for @readMore.
  ///
  /// In he, this message translates to:
  /// **'קראו עוד'**
  String get readMore;

  /// No description provided for @showLess.
  ///
  /// In he, this message translates to:
  /// **'הצג פחות'**
  String get showLess;

  /// No description provided for @aboutNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'על {name}'**
  String aboutNeighborhood(String name);

  /// No description provided for @propertiesIn.
  ///
  /// In he, this message translates to:
  /// **'נכסים ב{name}'**
  String propertiesIn(String name);

  /// No description provided for @listingNotFound.
  ///
  /// In he, this message translates to:
  /// **'המודעה לא נמצאה'**
  String get listingNotFound;

  /// No description provided for @sqmUnit.
  ///
  /// In he, this message translates to:
  /// **'מ״ר'**
  String get sqmUnit;

  /// No description provided for @bathroomsUnit.
  ///
  /// In he, this message translates to:
  /// **'חדרי רחצה'**
  String get bathroomsUnit;

  /// No description provided for @whereYoullBe.
  ///
  /// In he, this message translates to:
  /// **'איפה זה נמצא'**
  String get whereYoullBe;

  /// No description provided for @propertyLabel.
  ///
  /// In he, this message translates to:
  /// **'נדל״ן'**
  String get propertyLabel;

  /// No description provided for @viaBroker.
  ///
  /// In he, this message translates to:
  /// **'באמצעות מתווך'**
  String get viaBroker;

  /// No description provided for @brokerLink.
  ///
  /// In he, this message translates to:
  /// **'קישור לאתר המתווך'**
  String get brokerLink;

  /// No description provided for @brokerLinkNote.
  ///
  /// In he, this message translates to:
  /// **'יופיע ככפתור „לאתר המתווך” בכל מודעה שתפרסמו'**
  String get brokerLinkNote;

  /// No description provided for @brokerLinkInvalid.
  ///
  /// In he, this message translates to:
  /// **'יש להזין כתובת אתר מלאה, שמתחילה ב-https://'**
  String get brokerLinkInvalid;

  /// No description provided for @visitBrokerSite.
  ///
  /// In he, this message translates to:
  /// **'לאתר המתווך'**
  String get visitBrokerSite;

  /// No description provided for @newBadge.
  ///
  /// In he, this message translates to:
  /// **'חדש'**
  String get newBadge;

  /// No description provided for @floorLabel.
  ///
  /// In he, this message translates to:
  /// **'{n, select, 0{קומת קרקע} other{קומה {n}}}'**
  String floorLabel(String n);

  /// No description provided for @viewOnMap.
  ///
  /// In he, this message translates to:
  /// **'הצג במפה'**
  String get viewOnMap;

  /// No description provided for @forSaleBadge.
  ///
  /// In he, this message translates to:
  /// **'למכירה'**
  String get forSaleBadge;

  /// No description provided for @forRentBadge.
  ///
  /// In he, this message translates to:
  /// **'להשכרה'**
  String get forRentBadge;

  /// No description provided for @photoTooLarge.
  ///
  /// In he, this message translates to:
  /// **'הקובץ גדול מ-10MB'**
  String get photoTooLarge;

  /// No description provided for @uploadFailed.
  ///
  /// In he, this message translates to:
  /// **'ההעלאה נכשלה. נסו שוב.'**
  String get uploadFailed;

  /// No description provided for @maxPhotosReached.
  ///
  /// In he, this message translates to:
  /// **'ניתן להעלות עד {n} תמונות'**
  String maxPhotosReached(int n);

  /// No description provided for @exploreDealsByCategory.
  ///
  /// In he, this message translates to:
  /// **'מבצעים לפי קטגוריה'**
  String get exploreDealsByCategory;

  /// No description provided for @popularDealsInModiin.
  ///
  /// In he, this message translates to:
  /// **'מבצעים פופולריים במודיעין'**
  String get popularDealsInModiin;

  /// No description provided for @viewDeal.
  ///
  /// In he, this message translates to:
  /// **'לצפייה במבצע'**
  String get viewDeal;

  /// No description provided for @viewAll.
  ///
  /// In he, this message translates to:
  /// **'ראה הכל'**
  String get viewAll;

  /// No description provided for @timeLeft.
  ///
  /// In he, this message translates to:
  /// **'נותר'**
  String get timeLeft;

  /// No description provided for @residentsOnly.
  ///
  /// In he, this message translates to:
  /// **'לתושבים בלבד'**
  String get residentsOnly;

  /// No description provided for @noDealsYet.
  ///
  /// In he, this message translates to:
  /// **'אין מבצעים כרגע'**
  String get noDealsYet;

  /// No description provided for @noDealsYetBody.
  ///
  /// In he, this message translates to:
  /// **'כשעסקים במודיעין יוסיפו מבצעים, הם יופיעו כאן.'**
  String get noDealsYetBody;

  /// No description provided for @claimOffer.
  ///
  /// In he, this message translates to:
  /// **'קבלת המבצע'**
  String get claimOffer;

  /// No description provided for @offerClaimed.
  ///
  /// In he, this message translates to:
  /// **'המבצע נשמר'**
  String get offerClaimed;

  /// No description provided for @alreadyClaimed.
  ///
  /// In he, this message translates to:
  /// **'כבר קיבלתם את המבצע הזה'**
  String get alreadyClaimed;

  /// No description provided for @showThisCode.
  ///
  /// In he, this message translates to:
  /// **'הציגו את הקוד בבית העסק'**
  String get showThisCode;

  /// No description provided for @offerExpired.
  ///
  /// In he, this message translates to:
  /// **'המבצע הסתיים'**
  String get offerExpired;

  /// No description provided for @signInToClaim.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לקבל את המבצע'**
  String get signInToClaim;

  /// No description provided for @daysShort.
  ///
  /// In he, this message translates to:
  /// **'{n} ימים'**
  String daysShort(int n);

  /// No description provided for @hoursShort.
  ///
  /// In he, this message translates to:
  /// **'{n} שעות'**
  String hoursShort(int n);

  /// No description provided for @minutesShort.
  ///
  /// In he, this message translates to:
  /// **'{n} דקות'**
  String minutesShort(int n);

  /// No description provided for @dealsCount.
  ///
  /// In he, this message translates to:
  /// **'{n, plural, =1{מבצע אחד} other{{n} מבצעים}}'**
  String dealsCount(int n);

  /// No description provided for @validUntil.
  ///
  /// In he, this message translates to:
  /// **'בתוקף עד'**
  String get validUntil;

  /// No description provided for @terms.
  ///
  /// In he, this message translates to:
  /// **'תנאים'**
  String get terms;

  /// No description provided for @getDirections.
  ///
  /// In he, this message translates to:
  /// **'ניווט'**
  String get getDirections;

  /// No description provided for @businessCall.
  ///
  /// In he, this message translates to:
  /// **'התקשרו'**
  String get businessCall;

  /// No description provided for @businessWebsite.
  ///
  /// In he, this message translates to:
  /// **'לאתר'**
  String get businessWebsite;

  /// No description provided for @callBusiness.
  ///
  /// In he, this message translates to:
  /// **'התקשרו לעסק'**
  String get callBusiness;

  /// No description provided for @moreDealsFrom.
  ///
  /// In he, this message translates to:
  /// **'עוד מבצעים מ{name}'**
  String moreDealsFrom(String name);

  /// No description provided for @offerNotFound.
  ///
  /// In he, this message translates to:
  /// **'המבצע לא נמצא'**
  String get offerNotFound;

  /// No description provided for @close.
  ///
  /// In he, this message translates to:
  /// **'סגירה'**
  String get close;

  /// No description provided for @bestDealsHeading.
  ///
  /// In he, this message translates to:
  /// **'המבצעים הטובים\nביותר במודיעין'**
  String get bestDealsHeading;

  /// No description provided for @dealsHeroSubtitle.
  ///
  /// In he, this message translates to:
  /// **'גלו מבצעים, הנחות והטבות לזמן מוגבל ברחבי מודיעין.'**
  String get dealsHeroSubtitle;

  /// No description provided for @stepCounter.
  ///
  /// In he, this message translates to:
  /// **'מד צעדים'**
  String get stepCounter;

  /// No description provided for @everyStepBetter.
  ///
  /// In he, this message translates to:
  /// **'כל צעד עושה את מודיעין טובה יותר'**
  String get everyStepBetter;

  /// No description provided for @todaysProgress.
  ///
  /// In he, this message translates to:
  /// **'ההתקדמות היום'**
  String get todaysProgress;

  /// No description provided for @stepsUnit.
  ///
  /// In he, this message translates to:
  /// **'צעדים'**
  String get stepsUnit;

  /// No description provided for @streakDays.
  ///
  /// In he, this message translates to:
  /// **'רצף {n} ימים'**
  String streakDays(int n);

  /// No description provided for @percentOfGoal.
  ///
  /// In he, this message translates to:
  /// **'{percent}% מתוך {goal}'**
  String percentOfGoal(int percent, String goal);

  /// No description provided for @kmUnit.
  ///
  /// In he, this message translates to:
  /// **'ק״מ'**
  String get kmUnit;

  /// No description provided for @distanceEstimate.
  ///
  /// In he, this message translates to:
  /// **'מרחק משוער'**
  String get distanceEstimate;

  /// No description provided for @thisWeek.
  ///
  /// In he, this message translates to:
  /// **'השבוע'**
  String get thisWeek;

  /// No description provided for @leaderboard.
  ///
  /// In he, this message translates to:
  /// **'טבלת מובילים'**
  String get leaderboard;

  /// No description provided for @byNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'לפי שכונה'**
  String get byNeighborhood;

  /// No description provided for @byCity.
  ///
  /// In he, this message translates to:
  /// **'כל העיר'**
  String get byCity;

  /// No description provided for @you.
  ///
  /// In he, this message translates to:
  /// **'אתם'**
  String get you;

  /// No description provided for @stepsPermissionNeeded.
  ///
  /// In he, this message translates to:
  /// **'כדי לספור צעדים צריך אישור לזיהוי פעילות'**
  String get stepsPermissionNeeded;

  /// No description provided for @stepsUnsupported.
  ///
  /// In he, this message translates to:
  /// **'המכשיר הזה לא תומך בספירת צעדים'**
  String get stepsUnsupported;

  /// No description provided for @noStepsYet.
  ///
  /// In he, this message translates to:
  /// **'עדיין אין נתוני צעדים'**
  String get noStepsYet;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In he, this message translates to:
  /// **'אף אחד עדיין לא מודד צעדים'**
  String get leaderboardEmpty;

  /// No description provided for @leaderboardSignIn.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לראות את הטבלה'**
  String get leaderboardSignIn;

  /// No description provided for @enableHealthToJoin.
  ///
  /// In he, this message translates to:
  /// **'הפעילו ״נתוני כושר״ בהגדרות כדי להופיע בטבלה'**
  String get enableHealthToJoin;

  /// No description provided for @weekdayMon.
  ///
  /// In he, this message translates to:
  /// **'ב׳'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In he, this message translates to:
  /// **'ג׳'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In he, this message translates to:
  /// **'ד׳'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In he, this message translates to:
  /// **'ה׳'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In he, this message translates to:
  /// **'ו׳'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In he, this message translates to:
  /// **'ש׳'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In he, this message translates to:
  /// **'א׳'**
  String get weekdaySun;

  /// No description provided for @monthlyChallenge.
  ///
  /// In he, this message translates to:
  /// **'אתגר חודשי במודיעין'**
  String get monthlyChallenge;

  /// No description provided for @viewChallenge.
  ///
  /// In he, this message translates to:
  /// **'לצפייה באתגר'**
  String get viewChallenge;

  /// No description provided for @stepChallengeTitle.
  ///
  /// In he, this message translates to:
  /// **'אתגר הצעדים של מודיעין'**
  String get stepChallengeTitle;

  /// No description provided for @stepChallengeSub.
  ///
  /// In he, this message translates to:
  /// **'התחרו מול אחרים וטפסו בדירוג'**
  String get stepChallengeSub;

  /// No description provided for @municipal.
  ///
  /// In he, this message translates to:
  /// **'עירייה'**
  String get municipal;

  /// No description provided for @searchMunicipal.
  ///
  /// In he, this message translates to:
  /// **'חיפוש שירותי עירייה...'**
  String get searchMunicipal;

  /// No description provided for @quickInfo.
  ///
  /// In he, this message translates to:
  /// **'מידע מהיר'**
  String get quickInfo;

  /// No description provided for @municipalServices.
  ///
  /// In he, this message translates to:
  /// **'שירותי עירייה'**
  String get municipalServices;

  /// No description provided for @exploreServices.
  ///
  /// In he, this message translates to:
  /// **'שירותים ומידע'**
  String get exploreServices;

  /// No description provided for @upcomingShabbat.
  ///
  /// In he, this message translates to:
  /// **'שבת הקרובה'**
  String get upcomingShabbat;

  /// No description provided for @parkingInModiin.
  ///
  /// In he, this message translates to:
  /// **'חניה במודיעין'**
  String get parkingInModiin;

  /// No description provided for @comingSoon.
  ///
  /// In he, this message translates to:
  /// **'בקרוב'**
  String get comingSoon;

  /// No description provided for @svcParking.
  ///
  /// In he, this message translates to:
  /// **'חניה'**
  String get svcParking;

  /// No description provided for @svcShabbat.
  ///
  /// In he, this message translates to:
  /// **'שבת\nוחגים'**
  String get svcShabbat;

  /// No description provided for @svcInstitutions.
  ///
  /// In he, this message translates to:
  /// **'מוסדות\nציבור'**
  String get svcInstitutions;

  /// No description provided for @svcHealth.
  ///
  /// In he, this message translates to:
  /// **'מרפאות\nובתי מרקחת'**
  String get svcHealth;

  /// No description provided for @svcEducation.
  ///
  /// In he, this message translates to:
  /// **'חינוך'**
  String get svcEducation;

  /// No description provided for @svcTransport.
  ///
  /// In he, this message translates to:
  /// **'תחבורה'**
  String get svcTransport;

  /// No description provided for @svcEmergency.
  ///
  /// In he, this message translates to:
  /// **'חירום'**
  String get svcEmergency;

  /// No description provided for @svcParks.
  ///
  /// In he, this message translates to:
  /// **'פארקים'**
  String get svcParks;

  /// No description provided for @svcForms.
  ///
  /// In he, this message translates to:
  /// **'טפסים'**
  String get svcForms;

  /// No description provided for @tabOverview.
  ///
  /// In he, this message translates to:
  /// **'סקירה'**
  String get tabOverview;

  /// No description provided for @tabMenu.
  ///
  /// In he, this message translates to:
  /// **'תפריט'**
  String get tabMenu;

  /// No description provided for @tabPhotos.
  ///
  /// In he, this message translates to:
  /// **'תמונות'**
  String get tabPhotos;

  /// No description provided for @tabReviews.
  ///
  /// In he, this message translates to:
  /// **'מה חושבים תושבי העיר?'**
  String get tabReviews;

  /// No description provided for @callNow.
  ///
  /// In he, this message translates to:
  /// **'התקשרו עכשיו'**
  String get callNow;

  /// No description provided for @uploadPhoto.
  ///
  /// In he, this message translates to:
  /// **'העלאת תמונה'**
  String get uploadPhoto;

  /// No description provided for @shareYourExperience.
  ///
  /// In he, this message translates to:
  /// **'שתפו את החוויה שלכם עם הקהילה'**
  String get shareYourExperience;

  /// No description provided for @howWasExperience.
  ///
  /// In he, this message translates to:
  /// **'איך הייתה החוויה שלכם?'**
  String get howWasExperience;

  /// No description provided for @rateAndShare.
  ///
  /// In he, this message translates to:
  /// **'דרגו ושתפו את החוויה שלכם'**
  String get rateAndShare;

  /// No description provided for @ratePoor.
  ///
  /// In he, this message translates to:
  /// **'גרוע'**
  String get ratePoor;

  /// No description provided for @rateFair.
  ///
  /// In he, this message translates to:
  /// **'סביר'**
  String get rateFair;

  /// No description provided for @rateGood.
  ///
  /// In he, this message translates to:
  /// **'טוב'**
  String get rateGood;

  /// No description provided for @rateVeryGood.
  ///
  /// In he, this message translates to:
  /// **'טוב מאוד'**
  String get rateVeryGood;

  /// No description provided for @rateExcellent.
  ///
  /// In he, this message translates to:
  /// **'מצוין!'**
  String get rateExcellent;

  /// No description provided for @writeYourReview.
  ///
  /// In he, this message translates to:
  /// **'כתבו ביקורת'**
  String get writeYourReview;

  /// No description provided for @reviewHint.
  ///
  /// In he, this message translates to:
  /// **'שתפו פרטים על החוויה שלכם במקום הזה...'**
  String get reviewHint;

  /// No description provided for @submit.
  ///
  /// In he, this message translates to:
  /// **'שליחה'**
  String get submit;

  /// No description provided for @justNow.
  ///
  /// In he, this message translates to:
  /// **'הרגע'**
  String get justNow;

  /// No description provided for @yourReply.
  ///
  /// In he, this message translates to:
  /// **'התגובה שלכם'**
  String get yourReply;

  /// No description provided for @reply.
  ///
  /// In he, this message translates to:
  /// **'תגובה'**
  String get reply;

  /// No description provided for @writeReplyHint.
  ///
  /// In he, this message translates to:
  /// **'כתבו תגובה...'**
  String get writeReplyHint;

  /// No description provided for @replySent.
  ///
  /// In he, this message translates to:
  /// **'התגובה נשלחה!'**
  String get replySent;

  /// No description provided for @imGoing.
  ///
  /// In he, this message translates to:
  /// **'אני מגיע/ה'**
  String get imGoing;

  /// No description provided for @going.
  ///
  /// In he, this message translates to:
  /// **'מגיע/ה'**
  String get going;

  /// No description provided for @signInToRsvp.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי להירשם לאירוע'**
  String get signInToRsvp;

  /// No description provided for @eventSoldOut.
  ///
  /// In he, this message translates to:
  /// **'האירוע מלא'**
  String get eventSoldOut;

  /// No description provided for @rsvpFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לעדכן. נסו שוב.'**
  String get rsvpFailed;

  /// No description provided for @openInMaps.
  ///
  /// In he, this message translates to:
  /// **'פתיחה במפות'**
  String get openInMaps;

  /// No description provided for @reviewSubmitted.
  ///
  /// In he, this message translates to:
  /// **'הביקורת נשלחה ותפורסם לאחר אישור'**
  String get reviewSubmitted;

  /// No description provided for @alreadyReviewed.
  ///
  /// In he, this message translates to:
  /// **'כבר כתבתם ביקורת על העסק הזה'**
  String get alreadyReviewed;

  /// No description provided for @signInToReview.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לכתוב ביקורת'**
  String get signInToReview;

  /// No description provided for @chooseRating.
  ///
  /// In he, this message translates to:
  /// **'יש לבחור דירוג'**
  String get chooseRating;

  /// No description provided for @realEstateInModiin.
  ///
  /// In he, this message translates to:
  /// **'נדל״ן במודיעין'**
  String get realEstateInModiin;

  /// No description provided for @searchByLocation.
  ///
  /// In he, this message translates to:
  /// **'חיפוש לפי מיקום, שכונה...'**
  String get searchByLocation;

  /// No description provided for @viewOnMapBtn.
  ///
  /// In he, this message translates to:
  /// **'הצג במפה'**
  String get viewOnMapBtn;

  /// No description provided for @noListingsYet.
  ///
  /// In he, this message translates to:
  /// **'אין מודעות כרגע'**
  String get noListingsYet;

  /// No description provided for @noListingsYetBody.
  ///
  /// In he, this message translates to:
  /// **'כשתפורסמנה דירות במודיעין, הן יופיעו כאן.'**
  String get noListingsYetBody;

  /// No description provided for @noListingsMatch.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו מודעות מתאימות'**
  String get noListingsMatch;

  /// No description provided for @listView.
  ///
  /// In he, this message translates to:
  /// **'תצוגת רשימה'**
  String get listView;

  /// No description provided for @viewFullDetails.
  ///
  /// In he, this message translates to:
  /// **'לפרטים מלאים'**
  String get viewFullDetails;

  /// No description provided for @noListingsOnMap.
  ///
  /// In he, this message translates to:
  /// **'אין מודעות עם מיקום על המפה'**
  String get noListingsOnMap;

  /// No description provided for @listingFilters.
  ///
  /// In he, this message translates to:
  /// **'סינון'**
  String get listingFilters;

  /// No description provided for @filterPriceMin.
  ///
  /// In he, this message translates to:
  /// **'מינימום'**
  String get filterPriceMin;

  /// No description provided for @filterPriceMax.
  ///
  /// In he, this message translates to:
  /// **'מקסימום'**
  String get filterPriceMax;

  /// No description provided for @filterReset.
  ///
  /// In he, this message translates to:
  /// **'איפוס'**
  String get filterReset;

  /// No description provided for @filterShowResults.
  ///
  /// In he, this message translates to:
  /// **'הצגת תוצאות'**
  String get filterShowResults;

  /// No description provided for @createYourAccount.
  ///
  /// In he, this message translates to:
  /// **'יצירת חשבון'**
  String get createYourAccount;

  /// No description provided for @accountType.
  ///
  /// In he, this message translates to:
  /// **'סוג חשבון'**
  String get accountType;

  /// No description provided for @accountResident.
  ///
  /// In he, this message translates to:
  /// **'תושב/ת'**
  String get accountResident;

  /// No description provided for @accountResidentSub.
  ///
  /// In he, this message translates to:
  /// **'לתושבי מודיעין ולחברי הקהילה.'**
  String get accountResidentSub;

  /// No description provided for @accountBrokerSub.
  ///
  /// In he, this message translates to:
  /// **'אני מתווך/ת נדל״ן מורשה.'**
  String get accountBrokerSub;

  /// No description provided for @enterFullName.
  ///
  /// In he, this message translates to:
  /// **'הזינו שם מלא'**
  String get enterFullName;

  /// No description provided for @enterEmail.
  ///
  /// In he, this message translates to:
  /// **'הזינו אימייל'**
  String get enterEmail;

  /// No description provided for @selectNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'בחרו שכונה'**
  String get selectNeighborhood;

  /// No description provided for @familyStatusFamily.
  ///
  /// In he, this message translates to:
  /// **'משפחה'**
  String get familyStatusFamily;

  /// No description provided for @selectDateOfBirth.
  ///
  /// In he, this message translates to:
  /// **'בחרו תאריך לידה'**
  String get selectDateOfBirth;

  /// No description provided for @termsOfService.
  ///
  /// In he, this message translates to:
  /// **'תנאי השימוש'**
  String get termsOfService;

  /// No description provided for @privacyPolicy.
  ///
  /// In he, this message translates to:
  /// **'מדיניות הפרטיות'**
  String get privacyPolicy;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In he, this message translates to:
  /// **'יש לכם כבר חשבון?'**
  String get alreadyHaveAccount;

  /// No description provided for @fillRequiredFields.
  ///
  /// In he, this message translates to:
  /// **'יש למלא את שדות החובה'**
  String get fillRequiredFields;

  /// No description provided for @choosePassword.
  ///
  /// In he, this message translates to:
  /// **'בחרו סיסמה'**
  String get choosePassword;

  /// No description provided for @reenterPassword.
  ///
  /// In he, this message translates to:
  /// **'אשרו את הסיסמה'**
  String get reenterPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In he, this message translates to:
  /// **'אימות סיסמה'**
  String get confirmPassword;

  /// No description provided for @andConjunction.
  ///
  /// In he, this message translates to:
  /// **'ו'**
  String get andConjunction;

  /// No description provided for @privacyAndSecurity.
  ///
  /// In he, this message translates to:
  /// **'פרטיות ואבטחה'**
  String get privacyAndSecurity;

  /// No description provided for @changePasswordRow.
  ///
  /// In he, this message translates to:
  /// **'שינוי סיסמה'**
  String get changePasswordRow;

  /// No description provided for @searchEvents.
  ///
  /// In he, this message translates to:
  /// **'חפשו אירועים, הופעות, פעילויות...'**
  String get searchEvents;

  /// No description provided for @noEventsMatch.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו אירועים מתאימים'**
  String get noEventsMatch;

  /// No description provided for @eventInterestedCount.
  ///
  /// In he, this message translates to:
  /// **'{count} מתעניינים'**
  String eventInterestedCount(int count);

  /// No description provided for @noEventsOnMap.
  ///
  /// In he, this message translates to:
  /// **'אין אירועים עם מיקום על המפה'**
  String get noEventsOnMap;

  /// No description provided for @searchPlaces.
  ///
  /// In he, this message translates to:
  /// **'חיפוש מסעדה, מטבח או מקום'**
  String get searchPlaces;

  /// No description provided for @noPlacesOnMap.
  ///
  /// In he, this message translates to:
  /// **'אין מקומות עם מיקום על המפה'**
  String get noPlacesOnMap;

  /// No description provided for @noPlacesMatch.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו מקומות מתאימים'**
  String get noPlacesMatch;

  /// No description provided for @viewAsList.
  ///
  /// In he, this message translates to:
  /// **'תצוגת רשימה'**
  String get viewAsList;

  /// No description provided for @notRatedYet.
  ///
  /// In he, this message translates to:
  /// **'אין דירוג עדיין'**
  String get notRatedYet;

  /// No description provided for @shareRecommendation.
  ///
  /// In he, this message translates to:
  /// **'שתפו את ההמלצה שלכם עם קהילת מודיעין.'**
  String get shareRecommendation;

  /// No description provided for @mapLayerBusinesses.
  ///
  /// In he, this message translates to:
  /// **'עסקים'**
  String get mapLayerBusinesses;

  /// No description provided for @mapLayerEvents.
  ///
  /// In he, this message translates to:
  /// **'אירועים'**
  String get mapLayerEvents;

  /// No description provided for @mapLayerRealEstate.
  ///
  /// In he, this message translates to:
  /// **'נדל\"ן'**
  String get mapLayerRealEstate;

  /// No description provided for @mapLayerParkings.
  ///
  /// In he, this message translates to:
  /// **'חניונים'**
  String get mapLayerParkings;

  /// No description provided for @mapSearchHint.
  ///
  /// In he, this message translates to:
  /// **'חיפוש מקומות, עסקים ואירועים'**
  String get mapSearchHint;

  /// No description provided for @helpTitle.
  ///
  /// In he, this message translates to:
  /// **'עזרה ותמיכה'**
  String get helpTitle;

  /// No description provided for @helpSearchHint.
  ///
  /// In he, this message translates to:
  /// **'חיפוש בעזרה'**
  String get helpSearchHint;

  /// No description provided for @helpNoResults.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו תוצאות'**
  String get helpNoResults;

  /// No description provided for @helpContactTitle.
  ///
  /// In he, this message translates to:
  /// **'עדיין צריכים עזרה?'**
  String get helpContactTitle;

  /// No description provided for @helpContactBody.
  ///
  /// In he, this message translates to:
  /// **'כתבו לנו ונחזור אליכם.'**
  String get helpContactBody;

  /// No description provided for @helpContactButton.
  ///
  /// In he, this message translates to:
  /// **'צרו קשר'**
  String get helpContactButton;

  /// No description provided for @helpQEditProfile.
  ///
  /// In he, this message translates to:
  /// **'איך עורכים את פרטי הפרופיל?'**
  String get helpQEditProfile;

  /// No description provided for @helpAEditProfile.
  ///
  /// In he, this message translates to:
  /// **'פתחו את הפרופיל ולחצו על “עריכת פרופיל”. אפשר לשנות שם, אימייל, טלפון, שכונה, מצב משפחתי ותאריך לידה, ואז ללחוץ על שמירה.'**
  String get helpAEditProfile;

  /// No description provided for @helpQPassword.
  ///
  /// In he, this message translates to:
  /// **'איך משנים סיסמה?'**
  String get helpQPassword;

  /// No description provided for @helpAPassword.
  ///
  /// In he, this message translates to:
  /// **'היכנסו להגדרות ← שינוי סיסמה. הזינו את הסיסמה הנוכחית ואז את החדשה פעמיים.'**
  String get helpAPassword;

  /// No description provided for @helpQLanguage.
  ///
  /// In he, this message translates to:
  /// **'איך משנים את שפת האפליקציה?'**
  String get helpQLanguage;

  /// No description provided for @helpALanguage.
  ///
  /// In he, this message translates to:
  /// **'היכנסו להגדרות ← שפה ובחרו עברית או אנגלית. האפליקציה מתעדכנת מיד.'**
  String get helpALanguage;

  /// No description provided for @helpQFavorites.
  ///
  /// In he, this message translates to:
  /// **'איך שומרים פריט במועדפים?'**
  String get helpQFavorites;

  /// No description provided for @helpAFavorites.
  ///
  /// In he, this message translates to:
  /// **'לחצו על הלב בכל עסק, אירוע, כתבה או נכס. כדי שהשמירה תתבצע צריך להיות מחוברים.'**
  String get helpAFavorites;

  /// No description provided for @helpQFindFavorites.
  ///
  /// In he, this message translates to:
  /// **'איפה המועדפים שלי?'**
  String get helpQFindFavorites;

  /// No description provided for @helpAFindFavorites.
  ///
  /// In he, this message translates to:
  /// **'פתחו את הפרופיל ולחצו על מועדפים. אפשר לסנן לפי עסקים, אירועים, חדשות או נכסים, או לראות הכול יחד.'**
  String get helpAFindFavorites;

  /// No description provided for @helpQBusinesses.
  ///
  /// In he, this message translates to:
  /// **'איך מוצאים עסקים במודיעין?'**
  String get helpQBusinesses;

  /// No description provided for @helpABusinesses.
  ///
  /// In he, this message translates to:
  /// **'השתמשו בלשונית העסקים. אפשר לחפש לפי שם, לעיין לפי קטגוריה, או לפתוח את לשונית המפה כדי לראות אותם לפי מיקום.'**
  String get helpABusinesses;

  /// No description provided for @helpQEvents.
  ///
  /// In he, this message translates to:
  /// **'איך מוצאים אירועים?'**
  String get helpQEvents;

  /// No description provided for @helpAEvents.
  ///
  /// In he, this message translates to:
  /// **'פתחו את מדור האירועים מהמסך הראשי. אפשר לחפש, או לעבור למפה כדי לראות איפה כל אירוע מתקיים.'**
  String get helpAEvents;

  /// No description provided for @helpQRealEstate.
  ///
  /// In he, this message translates to:
  /// **'איך מחפשים דירות?'**
  String get helpQRealEstate;

  /// No description provided for @helpARealEstate.
  ///
  /// In he, this message translates to:
  /// **'פתחו את הנדל\"ן מהמסך הראשי. סננו לפי שכונה, מחיר, חדרים וגודל, או עיינו במפה.'**
  String get helpARealEstate;

  /// No description provided for @helpQAccount.
  ///
  /// In he, this message translates to:
  /// **'איך מוחקים חשבון?'**
  String get helpQAccount;

  /// No description provided for @helpAAccount.
  ///
  /// In he, this message translates to:
  /// **'היכנסו להגדרות ובחרו מחיקת חשבון. הפעולה מוחקת את הפרופיל ואי אפשר לבטל אותה.'**
  String get helpAAccount;

  /// No description provided for @onboardingTitle.
  ///
  /// In he, this message translates to:
  /// **'כל מודיעין,\nבמקום אחד.'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In he, this message translates to:
  /// **'מסעדות, עסקים, אירועים, מבצעים, נדל\"ן ועוד.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingSkip.
  ///
  /// In he, this message translates to:
  /// **'דילוג'**
  String get onboardingSkip;

  /// No description provided for @continueWithGoogle.
  ///
  /// In he, this message translates to:
  /// **'המשך עם Google'**
  String get continueWithGoogle;

  /// No description provided for @dontHaveAccount.
  ///
  /// In he, this message translates to:
  /// **'אין לכם חשבון?'**
  String get dontHaveAccount;

  /// No description provided for @onboardingTerms.
  ///
  /// In he, this message translates to:
  /// **'בהרשמה אתם מסכימים ל'**
  String get onboardingTerms;

  /// No description provided for @onboardingTermsFull.
  ///
  /// In he, this message translates to:
  /// **'בהרשמה אתם מסכימים לתנאי השימוש ומדיניות הפרטיות'**
  String get onboardingTermsFull;

  /// No description provided for @resendAgainIn.
  ///
  /// In he, this message translates to:
  /// **'אפשר לשלוח שוב בעוד {seconds} שניות.'**
  String resendAgainIn(String seconds);

  /// No description provided for @resendAgainSoon.
  ///
  /// In he, this message translates to:
  /// **'אפשר לשלוח שוב בעוד רגע.'**
  String get resendAgainSoon;

  /// No description provided for @filter.
  ///
  /// In he, this message translates to:
  /// **'סינון'**
  String get filter;

  /// No description provided for @delivery.
  ///
  /// In he, this message translates to:
  /// **'משלוחים'**
  String get delivery;

  /// No description provided for @clearFilter.
  ///
  /// In he, this message translates to:
  /// **'נקו סינון'**
  String get clearFilter;

  /// No description provided for @inModiinSuffix.
  ///
  /// In he, this message translates to:
  /// **' במודיעין'**
  String get inModiinSuffix;

  /// No description provided for @openNowBadge.
  ///
  /// In he, this message translates to:
  /// **'פתוח עכשיו'**
  String get openNowBadge;

  /// No description provided for @openNow.
  ///
  /// In he, this message translates to:
  /// **'פתוח עכשיו'**
  String get openNow;

  /// No description provided for @showAllPhotos.
  ///
  /// In he, this message translates to:
  /// **'הצג את כל התמונות'**
  String get showAllPhotos;

  /// No description provided for @businessGallery.
  ///
  /// In he, this message translates to:
  /// **'גלריית העסק'**
  String get businessGallery;

  /// No description provided for @eventCategories.
  ///
  /// In he, this message translates to:
  /// **'קטגוריות אירועים'**
  String get eventCategories;

  /// No description provided for @eventsInModiin.
  ///
  /// In he, this message translates to:
  /// **'אירועים במודיעין'**
  String get eventsInModiin;

  /// No description provided for @noUpcomingEvents.
  ///
  /// In he, this message translates to:
  /// **'אין אירועים קרובים'**
  String get noUpcomingEvents;

  /// No description provided for @newEventsAppearHere.
  ///
  /// In he, this message translates to:
  /// **'אירועים חדשים יופיעו כאן'**
  String get newEventsAppearHere;

  /// No description provided for @peopleInterestedSuffix.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{ מתעניין} other{ מתעניינים}}'**
  String peopleInterestedSuffix(int count);

  /// No description provided for @organizedBy.
  ///
  /// In he, this message translates to:
  /// **'מארגנים'**
  String get organizedBy;

  /// No description provided for @aboutThisEvent.
  ///
  /// In he, this message translates to:
  /// **'על האירוע'**
  String get aboutThisEvent;

  /// No description provided for @whereIsIt.
  ///
  /// In he, this message translates to:
  /// **'איפה זה?'**
  String get whereIsIt;

  /// No description provided for @youMayAlsoLike.
  ///
  /// In he, this message translates to:
  /// **'אולי יעניין אתכם גם'**
  String get youMayAlsoLike;

  /// No description provided for @allEvents.
  ///
  /// In he, this message translates to:
  /// **'כל האירועים'**
  String get allEvents;

  /// No description provided for @free.
  ///
  /// In he, this message translates to:
  /// **'חינם'**
  String get free;

  /// No description provided for @noStoriesYet.
  ///
  /// In he, this message translates to:
  /// **'אין כתבות להצגה'**
  String get noStoriesYet;

  /// No description provided for @newStoriesAppearHere.
  ///
  /// In he, this message translates to:
  /// **'כתבות חדשות יופיעו כאן'**
  String get newStoriesAppearHere;

  /// No description provided for @latestStories.
  ///
  /// In he, this message translates to:
  /// **'הכתבות האחרונות'**
  String get latestStories;

  /// No description provided for @newsSeeAll.
  ///
  /// In he, this message translates to:
  /// **'הצג הכל'**
  String get newsSeeAll;

  /// No description provided for @nowInModiin.
  ///
  /// In he, this message translates to:
  /// **'עכשיו במודיעין'**
  String get nowInModiin;

  /// No description provided for @moreRelatedNews.
  ///
  /// In he, this message translates to:
  /// **'עוד חדשות קשורות'**
  String get moreRelatedNews;

  /// No description provided for @share.
  ///
  /// In he, this message translates to:
  /// **'שיתוף'**
  String get share;

  /// No description provided for @edit.
  ///
  /// In he, this message translates to:
  /// **'עריכה'**
  String get edit;

  /// No description provided for @nothingMatchesFilter.
  ///
  /// In he, this message translates to:
  /// **'אין תוצאות לסינון הזה'**
  String get nothingMatchesFilter;

  /// No description provided for @searchInPlace.
  ///
  /// In he, this message translates to:
  /// **'חיפוש ב{place}...'**
  String searchInPlace(String place);

  /// No description provided for @parkingEmpty.
  ///
  /// In he, this message translates to:
  /// **'החניונים יתווספו בקרוב'**
  String get parkingEmpty;

  /// No description provided for @parkingSpaces.
  ///
  /// In he, this message translates to:
  /// **'{n} מקומות חניה'**
  String parkingSpaces(int n);

  /// No description provided for @parkingLotCount.
  ///
  /// In he, this message translates to:
  /// **'{n, plural, =1{חניון אחד} other{{n} חניונים}}'**
  String parkingLotCount(int n);

  /// No description provided for @parkingLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא הצלחנו לטעון את החניונים'**
  String get parkingLoadError;

  /// No description provided for @parkingIntro.
  ///
  /// In he, this message translates to:
  /// **'כל החניונים בעיר, על המפה.'**
  String get parkingIntro;

  /// No description provided for @parkingLotsHeading.
  ///
  /// In he, this message translates to:
  /// **'חניונים'**
  String get parkingLotsHeading;

  /// No description provided for @reviewBusinessResponse.
  ///
  /// In he, this message translates to:
  /// **'תגובת העסק'**
  String get reviewBusinessResponse;

  /// No description provided for @sitePageAboutTitle.
  ///
  /// In he, this message translates to:
  /// **'אודות'**
  String get sitePageAboutTitle;

  /// No description provided for @sitePageAccessibilityTitle.
  ///
  /// In he, this message translates to:
  /// **'הצהרת נגישות'**
  String get sitePageAccessibilityTitle;

  /// No description provided for @sitePageComingSoon.
  ///
  /// In he, this message translates to:
  /// **'תוכן העמוד יפורסם בקרוב'**
  String get sitePageComingSoon;

  /// No description provided for @sitePageLastUpdated.
  ///
  /// In he, this message translates to:
  /// **'עודכן לאחרונה: {date}'**
  String sitePageLastUpdated(String date);

  /// No description provided for @sitePageBack.
  ///
  /// In he, this message translates to:
  /// **'חזרה'**
  String get sitePageBack;

  /// No description provided for @sitePageLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לטעון את העמוד'**
  String get sitePageLoadError;

  /// No description provided for @filterCuisine.
  ///
  /// In he, this message translates to:
  /// **'סוג מטבח'**
  String get filterCuisine;

  /// No description provided for @allCuisines.
  ///
  /// In he, this message translates to:
  /// **'כל סוגי המטבח'**
  String get allCuisines;

  /// No description provided for @filterKosher.
  ///
  /// In he, this message translates to:
  /// **'כשרות'**
  String get filterKosher;

  /// No description provided for @notKosher.
  ///
  /// In he, this message translates to:
  /// **'לא כשר'**
  String get notKosher;

  /// No description provided for @filterRating.
  ///
  /// In he, this message translates to:
  /// **'דירוג'**
  String get filterRating;

  /// No description provided for @ratingAndUp.
  ///
  /// In he, this message translates to:
  /// **'ומעלה'**
  String get ratingAndUp;

  /// No description provided for @diningOptions.
  ///
  /// In he, this message translates to:
  /// **'אפשרויות הגשה'**
  String get diningOptions;

  /// No description provided for @sortBy.
  ///
  /// In he, this message translates to:
  /// **'מיון'**
  String get sortBy;

  /// No description provided for @sortNewest.
  ///
  /// In he, this message translates to:
  /// **'חדש ביותר'**
  String get sortNewest;

  /// No description provided for @sortRating.
  ///
  /// In he, this message translates to:
  /// **'דירוג'**
  String get sortRating;

  /// No description provided for @sortName.
  ///
  /// In he, this message translates to:
  /// **'שם'**
  String get sortName;

  /// No description provided for @candleLighting.
  ///
  /// In he, this message translates to:
  /// **'כניסת שבת'**
  String get candleLighting;

  /// No description provided for @havdalahLabel.
  ///
  /// In he, this message translates to:
  /// **'צאת שבת'**
  String get havdalahLabel;

  /// No description provided for @shabbatAndHolidaysTitle.
  ///
  /// In he, this message translates to:
  /// **'שבת וחגים'**
  String get shabbatAndHolidaysTitle;

  /// No description provided for @upcomingHolidays.
  ///
  /// In he, this message translates to:
  /// **'חגים ומועדים קרובים'**
  String get upcomingHolidays;

  /// No description provided for @noUpcomingHolidays.
  ///
  /// In he, this message translates to:
  /// **'אין חגים בחודשים הקרובים'**
  String get noUpcomingHolidays;

  /// No description provided for @shabbatTimesCredit.
  ///
  /// In he, this message translates to:
  /// **'הזמנים מ-Hebcal.com, מחושבים למודיעין'**
  String get shabbatTimesCredit;

  /// No description provided for @shabbatLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לטעון את זמני השבת.'**
  String get shabbatLoadError;

  /// No description provided for @nearYou.
  ///
  /// In he, this message translates to:
  /// **'קרוב אליך'**
  String get nearYou;

  /// No description provided for @businessesInModiin.
  ///
  /// In he, this message translates to:
  /// **'עסקים במודיעין'**
  String get businessesInModiin;

  /// No description provided for @showNearMe.
  ///
  /// In he, this message translates to:
  /// **'הצג מה קרוב אליי'**
  String get showNearMe;

  /// No description provided for @restaurantsInModiin.
  ///
  /// In he, this message translates to:
  /// **'מסעדות במודיעין'**
  String get restaurantsInModiin;

  /// No description provided for @allRestaurantsLink.
  ///
  /// In he, this message translates to:
  /// **'לכל המסעדות'**
  String get allRestaurantsLink;

  /// No description provided for @cafesAndBakeries.
  ///
  /// In he, this message translates to:
  /// **'בתי קפה ומאפיות'**
  String get cafesAndBakeries;

  /// No description provided for @allCafesLink.
  ///
  /// In he, this message translates to:
  /// **'לכל בתי הקפה'**
  String get allCafesLink;

  /// No description provided for @mostRecommended.
  ///
  /// In he, this message translates to:
  /// **'המומלצים ביותר'**
  String get mostRecommended;

  /// No description provided for @searchRestaurantsHint.
  ///
  /// In he, this message translates to:
  /// **'חיפוש מסעדה, מטבח או מיקום'**
  String get searchRestaurantsHint;

  /// No description provided for @placesCount.
  ///
  /// In he, this message translates to:
  /// **'{count} מקומות'**
  String placesCount(String count);

  /// No description provided for @allBusinesses.
  ///
  /// In he, this message translates to:
  /// **'כל העסקים'**
  String get allBusinesses;

  /// No description provided for @noBusinessesToShow.
  ///
  /// In he, this message translates to:
  /// **'אין עסקים להצגה'**
  String get noBusinessesToShow;

  /// No description provided for @businessesAppearHere.
  ///
  /// In he, this message translates to:
  /// **'עסקים יופיעו כאן ברגע שיתווספו'**
  String get businessesAppearHere;

  /// No description provided for @searchBusinessesHint.
  ///
  /// In he, this message translates to:
  /// **'חיפוש עסקים במודיעין'**
  String get searchBusinessesHint;

  /// No description provided for @businessesCount.
  ///
  /// In he, this message translates to:
  /// **'{count} עסקים'**
  String businessesCount(String count);

  /// No description provided for @openLabel.
  ///
  /// In he, this message translates to:
  /// **'פתוח'**
  String get openLabel;

  /// No description provided for @verifiedResident.
  ///
  /// In he, this message translates to:
  /// **'תושב מאומת'**
  String get verifiedResident;

  /// No description provided for @ownerReply.
  ///
  /// In he, this message translates to:
  /// **'תגובת בעל העסק'**
  String get ownerReply;

  /// No description provided for @couldNotLoadNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'לא הצלחנו לטעון את השכונה'**
  String get couldNotLoadNeighborhood;

  /// No description provided for @neighborhoodNotFound.
  ///
  /// In he, this message translates to:
  /// **'השכונה לא נמצאה'**
  String get neighborhoodNotFound;

  /// No description provided for @cityFullName.
  ///
  /// In he, this message translates to:
  /// **'מודיעין מכבים רעות'**
  String get cityFullName;

  /// No description provided for @propertiesForSale.
  ///
  /// In he, this message translates to:
  /// **'נכסים למכירה'**
  String get propertiesForSale;

  /// No description provided for @businessesInArea.
  ///
  /// In he, this message translates to:
  /// **'עסקים באזור'**
  String get businessesInArea;

  /// No description provided for @aboutPlace.
  ///
  /// In he, this message translates to:
  /// **'אודות {name}'**
  String aboutPlace(String name);

  /// No description provided for @apartmentsForRentIn.
  ///
  /// In he, this message translates to:
  /// **'דירות להשכרה ב{name}'**
  String apartmentsForRentIn(String name);

  /// No description provided for @apartmentsForSaleIn.
  ///
  /// In he, this message translates to:
  /// **'דירות למכירה ב{name}'**
  String apartmentsForSaleIn(String name);

  /// No description provided for @noRentInNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'אין כרגע דירות להשכרה בשכונה הזו'**
  String get noRentInNeighborhood;

  /// No description provided for @noSaleInNeighborhood.
  ///
  /// In he, this message translates to:
  /// **'אין כרגע דירות למכירה בשכונה הזו'**
  String get noSaleInNeighborhood;

  /// No description provided for @perMonth.
  ///
  /// In he, this message translates to:
  /// **'לחודש'**
  String get perMonth;

  /// No description provided for @noNotifications.
  ///
  /// In he, this message translates to:
  /// **'אין התראות'**
  String get noNotifications;

  /// No description provided for @notificationsAppearHere.
  ///
  /// In he, this message translates to:
  /// **'כשיהיו עדכונים עבורכם, הם יופיעו כאן.'**
  String get notificationsAppearHere;

  /// No description provided for @checkConnection.
  ///
  /// In he, this message translates to:
  /// **'בדקו את החיבור לאינטרנט ונסו שוב'**
  String get checkConnection;

  /// No description provided for @verifyingLink.
  ///
  /// In he, this message translates to:
  /// **'מאמתים את הקישור…'**
  String get verifyingLink;

  /// No description provided for @linkInvalid.
  ///
  /// In he, this message translates to:
  /// **'הקישור אינו בתוקף'**
  String get linkInvalid;

  /// No description provided for @resetLinkUsedOnce.
  ///
  /// In he, this message translates to:
  /// **'כל קישור לאיפוס סיסמה פועל פעם אחת בלבד, ובקשה חדשה מבטלת את הקודמת. בקשו קישור חדש והשתמשו בו מההודעה האחרונה שהגיעה.'**
  String get resetLinkUsedOnce;

  /// No description provided for @linkUsedOrExpired.
  ///
  /// In he, this message translates to:
  /// **'ייתכן שהקישור כבר נוצל או שפג תוקפו. התחברו כדי לבקש קישור חדש.'**
  String get linkUsedOrExpired;

  /// No description provided for @requestNewLink.
  ///
  /// In he, this message translates to:
  /// **'בקשת קישור חדש'**
  String get requestNewLink;

  /// No description provided for @sitePageTermsTitle.
  ///
  /// In he, this message translates to:
  /// **'תקנון תנאי שימוש ומדיניות פרטיות'**
  String get sitePageTermsTitle;

  /// No description provided for @communityTitle.
  ///
  /// In he, this message translates to:
  /// **'קהילה'**
  String get communityTitle;

  /// No description provided for @communityIntro.
  ///
  /// In he, this message translates to:
  /// **'הקהילה של מודיעין במקום אחד: קבוצת הפייסבוק, הסיפורים שלכם וחדשות מהעיר.'**
  String get communityIntro;

  /// No description provided for @joinGroupTitle.
  ///
  /// In he, this message translates to:
  /// **'הצטרפו לקבוצת הפייסבוק שלנו'**
  String get joinGroupTitle;

  /// No description provided for @joinGroupBody.
  ///
  /// In he, this message translates to:
  /// **'שיחות עם תושבי מודיעין: שאלות, המלצות ועדכונים.'**
  String get joinGroupBody;

  /// No description provided for @joinGroupCta.
  ///
  /// In he, this message translates to:
  /// **'הצטרף עכשיו'**
  String get joinGroupCta;

  /// No description provided for @shareWithUsTitle.
  ///
  /// In he, this message translates to:
  /// **'שתפו אותנו'**
  String get shareWithUsTitle;

  /// No description provided for @shareWithUsBody.
  ///
  /// In he, this message translates to:
  /// **'שמעתם על משהו גדול? הייתם עדים לאירוע מסעיר? יש לכם תמונות או מידע שכולם חייבים לדעת? שלחו לנו – אנחנו נחקור, נאמת ונביא את הסיפור שלכם לקדמת הבמה!'**
  String get shareWithUsBody;

  /// No description provided for @shareWithUsCta.
  ///
  /// In he, this message translates to:
  /// **'שליחת סיפור'**
  String get shareWithUsCta;

  /// No description provided for @communityNews.
  ///
  /// In he, this message translates to:
  /// **'חדשות הקהילה'**
  String get communityNews;

  /// No description provided for @parksCount.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{פארק אחד} other{{count} פארקים}}'**
  String parksCount(int count);

  /// No description provided for @replyToReview.
  ///
  /// In he, this message translates to:
  /// **'הגבה'**
  String get replyToReview;

  /// No description provided for @sendReply.
  ///
  /// In he, this message translates to:
  /// **'שליחה'**
  String get sendReply;

  /// No description provided for @replySentForApproval.
  ///
  /// In he, this message translates to:
  /// **'התגובה נשלחה ותופיע לאחר אישור.'**
  String get replySentForApproval;

  /// No description provided for @signInToReply.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי להגיב'**
  String get signInToReply;

  /// No description provided for @couldNotSendReply.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לשלוח את התגובה. נסו שוב.'**
  String get couldNotSendReply;

  /// No description provided for @repliesCount.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תגובה אחת} other{{count} תגובות}}'**
  String repliesCount(int count);

  /// No description provided for @callAction.
  ///
  /// In he, this message translates to:
  /// **'התקשרות'**
  String get callAction;

  /// No description provided for @searchPlacesHint.
  ///
  /// In he, this message translates to:
  /// **'חיפוש לפי שם או כתובת'**
  String get searchPlacesHint;

  /// No description provided for @nothingListedYet.
  ///
  /// In he, this message translates to:
  /// **'עדיין לא נוספו רשומות.'**
  String get nothingListedYet;

  /// No description provided for @couldNotLoadPlaces.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לטעון את הרשימה.'**
  String get couldNotLoadPlaces;

  /// No description provided for @noPlacesMatchSearch.
  ///
  /// In he, this message translates to:
  /// **'אין תוצאות לחיפוש.'**
  String get noPlacesMatchSearch;

  /// No description provided for @mapDataCredit.
  ///
  /// In he, this message translates to:
  /// **'נתוני מפה © תורמי OpenStreetMap'**
  String get mapDataCredit;

  /// No description provided for @noParksYet.
  ///
  /// In he, this message translates to:
  /// **'עדיין לא נוספו פארקים'**
  String get noParksYet;

  /// No description provided for @parksAppearHere.
  ///
  /// In he, this message translates to:
  /// **'פארקים יופיעו כאן ברגע שיתווספו'**
  String get parksAppearHere;

  /// No description provided for @restaurantsNearYou.
  ///
  /// In he, this message translates to:
  /// **'מסעדות קרובות אליך'**
  String get restaurantsNearYou;

  /// No description provided for @sgTabActivity.
  ///
  /// In he, this message translates to:
  /// **'הפעילות שלי'**
  String get sgTabActivity;

  /// No description provided for @sgTabGroups.
  ///
  /// In he, this message translates to:
  /// **'קבוצות'**
  String get sgTabGroups;

  /// No description provided for @sgConnectHealthConnect.
  ///
  /// In he, this message translates to:
  /// **'חיבור ל-Health Connect'**
  String get sgConnectHealthConnect;

  /// No description provided for @sgConnectHealthBody.
  ///
  /// In he, this message translates to:
  /// **'ספירת הצעדים המלאה של היום, החודש האחרון, מרחק וקלוריות — מהטלפון ומכל שעון.'**
  String get sgConnectHealthBody;

  /// No description provided for @sgConnect.
  ///
  /// In he, this message translates to:
  /// **'חיבור'**
  String get sgConnect;

  /// No description provided for @likeAction.
  ///
  /// In he, this message translates to:
  /// **'אהבתי'**
  String get likeAction;

  /// No description provided for @helpfulAction.
  ///
  /// In he, this message translates to:
  /// **'מועיל'**
  String get helpfulAction;

  /// No description provided for @signInToLike.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי לסמן אהבתי'**
  String get signInToLike;

  /// No description provided for @ownerBadge.
  ///
  /// In he, this message translates to:
  /// **'בעל העסק'**
  String get ownerBadge;

  /// No description provided for @teamReply.
  ///
  /// In he, this message translates to:
  /// **'תגובת מודיעין בשבילך'**
  String get teamReply;

  /// No description provided for @replyAsOwner.
  ///
  /// In he, this message translates to:
  /// **'תגובה כבעל העסק'**
  String get replyAsOwner;

  /// No description provided for @editReply.
  ///
  /// In he, this message translates to:
  /// **'עריכת התגובה'**
  String get editReply;

  /// No description provided for @removeReply.
  ///
  /// In he, this message translates to:
  /// **'הסרת התגובה'**
  String get removeReply;

  /// No description provided for @ownerReplyHint.
  ///
  /// In he, this message translates to:
  /// **'כתבו את תגובתכם לביקורת'**
  String get ownerReplyHint;

  /// No description provided for @editReview.
  ///
  /// In he, this message translates to:
  /// **'עריכת הביקורת'**
  String get editReview;

  /// No description provided for @withdrawReview.
  ///
  /// In he, this message translates to:
  /// **'הסרת הביקורת שלי'**
  String get withdrawReview;

  /// No description provided for @withdrawReviewConfirm.
  ///
  /// In he, this message translates to:
  /// **'להסיר את הביקורת? היא לא תוצג יותר, ותוכלו לכתוב ביקורת חדשה.'**
  String get withdrawReviewConfirm;

  /// No description provided for @reviewUpdatedPending.
  ///
  /// In he, this message translates to:
  /// **'הביקורת עודכנה ותוצג שוב לאחר אישור.'**
  String get reviewUpdatedPending;

  /// No description provided for @sortNewestReviews.
  ///
  /// In he, this message translates to:
  /// **'החדשות'**
  String get sortNewestReviews;

  /// No description provided for @sortHighest.
  ///
  /// In he, this message translates to:
  /// **'הדירוג הגבוה'**
  String get sortHighest;

  /// No description provided for @sortMostHelpful.
  ///
  /// In he, this message translates to:
  /// **'המועילות ביותר'**
  String get sortMostHelpful;

  /// No description provided for @showMoreReviews.
  ///
  /// In he, this message translates to:
  /// **'עוד ביקורות'**
  String get showMoreReviews;

  /// No description provided for @sgAllowMotion.
  ///
  /// In he, this message translates to:
  /// **'אישור תנועה וכושר'**
  String get sgAllowMotion;

  /// No description provided for @sgAllowMotionBody.
  ///
  /// In he, this message translates to:
  /// **'ספירת הצעדים ומרחק ההליכה באייפון, גם כשהאפליקציה סגורה.'**
  String get sgAllowMotionBody;

  /// No description provided for @sgMotionOff.
  ///
  /// In he, this message translates to:
  /// **'תנועה וכושר כבוי'**
  String get sgMotionOff;

  /// No description provided for @sgMotionOffBody.
  ///
  /// In he, this message translates to:
  /// **'כדי לספור צעדים, יש להפעיל תנועה וכושר עבור מודיעין בשבילך בהגדרות.'**
  String get sgMotionOffBody;

  /// No description provided for @sgOpenSettings.
  ///
  /// In he, this message translates to:
  /// **'הגדרות'**
  String get sgOpenSettings;

  /// No description provided for @sgSourceMotion.
  ///
  /// In he, this message translates to:
  /// **'נספר באייפון'**
  String get sgSourceMotion;

  /// No description provided for @sgInstallHealthConnect.
  ///
  /// In he, this message translates to:
  /// **'התקנת Health Connect'**
  String get sgInstallHealthConnect;

  /// No description provided for @sgInstallHealthConnectBody.
  ///
  /// In he, this message translates to:
  /// **'Health Connect, אפליקציה חינמית של Google, מאפשרת לאפליקציה לקרוא את היסטוריית הצעדים, המרחק והקלוריות.'**
  String get sgInstallHealthConnectBody;

  /// No description provided for @sgInstall.
  ///
  /// In he, this message translates to:
  /// **'התקנה'**
  String get sgInstall;

  /// No description provided for @sgSourceHealthConnect.
  ///
  /// In he, this message translates to:
  /// **'מתוך Health Connect'**
  String get sgSourceHealthConnect;

  /// No description provided for @sgSourceSensor.
  ///
  /// In he, this message translates to:
  /// **'נספר בטלפון כשהאפליקציה פתוחה'**
  String get sgSourceSensor;

  /// No description provided for @sgDistance.
  ///
  /// In he, this message translates to:
  /// **'מרחק'**
  String get sgDistance;

  /// No description provided for @sgActiveCalories.
  ///
  /// In he, this message translates to:
  /// **'קלוריות פעילות'**
  String get sgActiveCalories;

  /// No description provided for @sgKcal.
  ///
  /// In he, this message translates to:
  /// **'קק״ל'**
  String get sgKcal;

  /// No description provided for @sgHistoryWeek.
  ///
  /// In he, this message translates to:
  /// **'שבוע'**
  String get sgHistoryWeek;

  /// No description provided for @sgHistoryMonth.
  ///
  /// In he, this message translates to:
  /// **'חודש'**
  String get sgHistoryMonth;

  /// No description provided for @sgLast30Days.
  ///
  /// In he, this message translates to:
  /// **'30 הימים האחרונים'**
  String get sgLast30Days;

  /// No description provided for @sgDailyAverage.
  ///
  /// In he, this message translates to:
  /// **'ממוצע יומי {steps}'**
  String sgDailyAverage(String steps);

  /// No description provided for @sgPeriodTotal.
  ///
  /// In he, this message translates to:
  /// **'סה״כ {steps}'**
  String sgPeriodTotal(String steps);

  /// No description provided for @sgSignInPrompt.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי ליצור קבוצה, להזמין חברים וללכת יחד.'**
  String get sgSignInPrompt;

  /// No description provided for @sgEmpty.
  ///
  /// In he, this message translates to:
  /// **'עדיין אין קבוצות. צרו קבוצה והזמינו משפחה, חברים או עמיתים כדי להשוות צעדים.'**
  String get sgEmpty;

  /// No description provided for @sgCreateGroup.
  ///
  /// In he, this message translates to:
  /// **'יצירת קבוצה'**
  String get sgCreateGroup;

  /// No description provided for @sgJoinWithCode.
  ///
  /// In he, this message translates to:
  /// **'הצטרפות עם קוד'**
  String get sgJoinWithCode;

  /// No description provided for @sgGroupName.
  ///
  /// In he, this message translates to:
  /// **'שם הקבוצה'**
  String get sgGroupName;

  /// No description provided for @sgCreate.
  ///
  /// In he, this message translates to:
  /// **'יצירה'**
  String get sgCreate;

  /// No description provided for @sgInviteCode.
  ///
  /// In he, this message translates to:
  /// **'קוד הזמנה'**
  String get sgInviteCode;

  /// No description provided for @sgContinue.
  ///
  /// In he, this message translates to:
  /// **'המשך'**
  String get sgContinue;

  /// No description provided for @sgMembers.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{חבר אחד} other{{count} חברים}}'**
  String sgMembers(int count);

  /// No description provided for @sgStepsToday.
  ///
  /// In he, this message translates to:
  /// **'{steps} צעדים היום'**
  String sgStepsToday(String steps);

  /// No description provided for @sgMyRankToday.
  ///
  /// In he, this message translates to:
  /// **'אתם במקום {rank} היום'**
  String sgMyRankToday(int rank);

  /// No description provided for @sgOwner.
  ///
  /// In he, this message translates to:
  /// **'מנהל/ת'**
  String get sgOwner;

  /// No description provided for @sgInvite.
  ///
  /// In he, this message translates to:
  /// **'הזמנה'**
  String get sgInvite;

  /// No description provided for @sgInviteMessage.
  ///
  /// In he, this message translates to:
  /// **'הצטרפו לקבוצת ההליכה שלי \"{group}\" באפליקציית Modiin4U:\n{link}\n\nאו הזינו את הקוד {code} במונה הצעדים ← קבוצות ← הצטרפות עם קוד.'**
  String sgInviteMessage(String group, String link, String code);

  /// No description provided for @sgToday.
  ///
  /// In he, this message translates to:
  /// **'היום'**
  String get sgToday;

  /// No description provided for @sgThisMonth.
  ///
  /// In he, this message translates to:
  /// **'החודש'**
  String get sgThisMonth;

  /// No description provided for @sgGroupTotal.
  ///
  /// In he, this message translates to:
  /// **'סה״כ הקבוצה'**
  String get sgGroupTotal;

  /// No description provided for @sgAverage.
  ///
  /// In he, this message translates to:
  /// **'ממוצע לחבר'**
  String get sgAverage;

  /// No description provided for @sgTopWalker.
  ///
  /// In he, this message translates to:
  /// **'מוביל/ה'**
  String get sgTopWalker;

  /// No description provided for @sgMembersTitle.
  ///
  /// In he, this message translates to:
  /// **'חברים'**
  String get sgMembersTitle;

  /// No description provided for @sgGroupLast7.
  ///
  /// In he, this message translates to:
  /// **'הקבוצה, 7 הימים האחרונים'**
  String get sgGroupLast7;

  /// No description provided for @sgCompareTitle.
  ///
  /// In he, this message translates to:
  /// **'השוואה'**
  String get sgCompareTitle;

  /// No description provided for @sgColMember.
  ///
  /// In he, this message translates to:
  /// **'חבר/ה'**
  String get sgColMember;

  /// No description provided for @sgRename.
  ///
  /// In he, this message translates to:
  /// **'שינוי שם הקבוצה'**
  String get sgRename;

  /// No description provided for @sgSave.
  ///
  /// In he, this message translates to:
  /// **'שמירה'**
  String get sgSave;

  /// No description provided for @sgNewInvite.
  ///
  /// In he, this message translates to:
  /// **'קישור הזמנה חדש'**
  String get sgNewInvite;

  /// No description provided for @sgNewInviteBody.
  ///
  /// In he, this message translates to:
  /// **'קישורים וקודים שכבר נשלחו יפסיקו לעבוד.'**
  String get sgNewInviteBody;

  /// No description provided for @sgNewInviteDone.
  ///
  /// In he, this message translates to:
  /// **'קוד הזמנה חדש: {code}'**
  String sgNewInviteDone(String code);

  /// No description provided for @sgDeleteGroup.
  ///
  /// In he, this message translates to:
  /// **'מחיקת הקבוצה'**
  String get sgDeleteGroup;

  /// No description provided for @sgDeleteGroupBody.
  ///
  /// In he, this message translates to:
  /// **'הקבוצה תוסר עבור כל החברים. הצעדים של כל אחד נשארים אצלו.'**
  String get sgDeleteGroupBody;

  /// No description provided for @sgLeaveGroup.
  ///
  /// In he, this message translates to:
  /// **'יציאה מהקבוצה'**
  String get sgLeaveGroup;

  /// No description provided for @sgLeaveGroupBody.
  ///
  /// In he, this message translates to:
  /// **'אפשר לחזור עם הזמנה.'**
  String get sgLeaveGroupBody;

  /// No description provided for @sgLeaveGroupOwnerBody.
  ///
  /// In he, this message translates to:
  /// **'החבר/ה הוותיק/ה ביותר בקבוצה יהפוך/תהפוך למנהל/ת. אפשר לחזור עם הזמנה.'**
  String get sgLeaveGroupOwnerBody;

  /// No description provided for @sgLeave.
  ///
  /// In he, this message translates to:
  /// **'יציאה'**
  String get sgLeave;

  /// No description provided for @sgRemove.
  ///
  /// In he, this message translates to:
  /// **'הסרה'**
  String get sgRemove;

  /// No description provided for @sgRemoveMemberConfirm.
  ///
  /// In he, this message translates to:
  /// **'להסיר את {name} מהקבוצה?'**
  String sgRemoveMemberConfirm(String name);

  /// No description provided for @sgGroupGone.
  ///
  /// In he, this message translates to:
  /// **'הקבוצה הזו כבר לא זמינה.'**
  String get sgGroupGone;

  /// No description provided for @sgInvitationTitle.
  ///
  /// In he, this message translates to:
  /// **'הזמנה לקבוצת הליכה'**
  String get sgInvitationTitle;

  /// No description provided for @sgJoinConsent.
  ///
  /// In he, this message translates to:
  /// **'חברי הקבוצה רואים את מספר הצעדים היומי זה של זה. אפשר לצאת בכל עת.'**
  String get sgJoinConsent;

  /// No description provided for @sgJoin.
  ///
  /// In he, this message translates to:
  /// **'הצטרפות לקבוצה'**
  String get sgJoin;

  /// No description provided for @sgNotNow.
  ///
  /// In he, this message translates to:
  /// **'לא עכשיו'**
  String get sgNotNow;

  /// No description provided for @sgSignInToJoin.
  ///
  /// In he, this message translates to:
  /// **'התחברו כדי להצטרף'**
  String get sgSignInToJoin;

  /// No description provided for @sgAlreadyMember.
  ///
  /// In he, this message translates to:
  /// **'אתם כבר בקבוצה הזו.'**
  String get sgAlreadyMember;

  /// No description provided for @sgOpenGroup.
  ///
  /// In he, this message translates to:
  /// **'פתיחת הקבוצה'**
  String get sgOpenGroup;

  /// No description provided for @sgInviteInvalid.
  ///
  /// In he, this message translates to:
  /// **'ההזמנה הזו כבר לא בתוקף. בקשו קישור חדש.'**
  String get sgInviteInvalid;

  /// No description provided for @sgGroupFull.
  ///
  /// In he, this message translates to:
  /// **'הקבוצה מלאה (50 חברים).'**
  String get sgGroupFull;

  /// No description provided for @sgTooManyGroups.
  ///
  /// In he, this message translates to:
  /// **'אפשר לנהל עד 10 קבוצות.'**
  String get sgTooManyGroups;

  /// No description provided for @sgOpenInApp.
  ///
  /// In he, this message translates to:
  /// **'פתיחה באפליקציה'**
  String get sgOpenInApp;

  /// No description provided for @sgWebJoinHint.
  ///
  /// In he, this message translates to:
  /// **'יש לכם את אפליקציית Modiin4U? פתחו בה את ההזמנה, או הזינו את הקוד {code} במונה הצעדים ← קבוצות ← הצטרפות עם קוד.'**
  String sgWebJoinHint(String code);

  /// No description provided for @sgNoStepsShared.
  ///
  /// In he, this message translates to:
  /// **'עדיין לא נרשמו צעדים'**
  String get sgNoStepsShared;

  /// No description provided for @sgRemoveHint.
  ///
  /// In he, this message translates to:
  /// **'להסרת חבר/ה מהקבוצה, לחצו לחיצה ארוכה על השם.'**
  String get sgRemoveHint;

  /// No description provided for @parkingFreeCount.
  ///
  /// In he, this message translates to:
  /// **'{n, plural, =1{אחד מהם בחינם} other{{n} מהם בחינם}}'**
  String parkingFreeCount(int n);

  /// No description provided for @parkingPaid.
  ///
  /// In he, this message translates to:
  /// **'בתשלום'**
  String get parkingPaid;

  /// No description provided for @parkingNavigateWith.
  ///
  /// In he, this message translates to:
  /// **'ניווט עם'**
  String get parkingNavigateWith;

  /// No description provided for @parkingWaze.
  ///
  /// In he, this message translates to:
  /// **'Waze'**
  String get parkingWaze;

  /// No description provided for @parkingGoogleMaps.
  ///
  /// In he, this message translates to:
  /// **'Google Maps'**
  String get parkingGoogleMaps;

  /// No description provided for @parkingPayment.
  ///
  /// In he, this message translates to:
  /// **'תשלום'**
  String get parkingPayment;

  /// No description provided for @parkingPayCards.
  ///
  /// In he, this message translates to:
  /// **'כרטיסי אשראי'**
  String get parkingPayCards;

  /// No description provided for @parkingPayDebit.
  ///
  /// In he, this message translates to:
  /// **'כרטיסי חיוב'**
  String get parkingPayDebit;

  /// No description provided for @parkingPayCash.
  ///
  /// In he, this message translates to:
  /// **'מזומן בלבד'**
  String get parkingPayCash;

  /// No description provided for @parkingPayNfc.
  ///
  /// In he, this message translates to:
  /// **'תשלום ללא מגע'**
  String get parkingPayNfc;

  /// No description provided for @parkingGoogleRating.
  ///
  /// In he, this message translates to:
  /// **'{rating} · {count} דירוגים בגוגל'**
  String parkingGoogleRating(String rating, int count);

  /// No description provided for @parkingFromGoogle.
  ///
  /// In he, this message translates to:
  /// **'מידע מתוך Google Maps'**
  String get parkingFromGoogle;

  /// No description provided for @parkingViewOnGoogle.
  ///
  /// In he, this message translates to:
  /// **'צפייה ב-Google Maps'**
  String get parkingViewOnGoogle;

  /// No description provided for @parkingPhotoBy.
  ///
  /// In he, this message translates to:
  /// **'צילום: {name}'**
  String parkingPhotoBy(String name);

  /// No description provided for @parkingWebsite.
  ///
  /// In he, this message translates to:
  /// **'אתר'**
  String get parkingWebsite;

  /// No description provided for @parkingNotFound.
  ///
  /// In he, this message translates to:
  /// **'החניון לא נמצא'**
  String get parkingNotFound;

  /// No description provided for @whatLocalsSay.
  ///
  /// In he, this message translates to:
  /// **'מה חושבים תושבי העיר?'**
  String get whatLocalsSay;

  /// No description provided for @unofficialTitle.
  ///
  /// In he, this message translates to:
  /// **'אפליקציה פרטית, לא אפליקציה עירונית רשמית'**
  String get unofficialTitle;

  /// No description provided for @unofficialBody.
  ///
  /// In he, this message translates to:
  /// **'מודיעין בשבילך היא אפליקציה פרטית ועצמאית. היא אינה אפליקציה רשמית של עיריית מודיעין-מכבים-רעות ואינה מייצגת אותה או כל גוף ממשלתי. המידע העירוני כאן מבוסס על מקורות ציבוריים – אתר העירייה, OpenStreetMap ו־Hebcal (זמני שבת). למידע רשמי ומחייב יש לפנות לעירייה.'**
  String get unofficialBody;

  /// No description provided for @unofficialLink.
  ///
  /// In he, this message translates to:
  /// **'לאתר הרשמי של העירייה: www.modiin.muni.il'**
  String get unofficialLink;

  /// No description provided for @searchCategories.
  ///
  /// In he, this message translates to:
  /// **'קטגוריות'**
  String get searchCategories;

  /// No description provided for @searchBusinessCount.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{עסק אחד} other{{count} עסקים}}'**
  String searchBusinessCount(int count);

  /// No description provided for @searchAllResults.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{לתוצאה} other{לכל {count} התוצאות}}'**
  String searchAllResults(int count);

  /// No description provided for @askTheAi.
  ///
  /// In he, this message translates to:
  /// **'שאלו את ה-AI'**
  String get askTheAi;

  /// No description provided for @searchNothingFor.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאו תוצאות עבור „{query}”'**
  String searchNothingFor(String query);

  /// No description provided for @searchNothingHint.
  ///
  /// In he, this message translates to:
  /// **'בדקו את האיות, נסו מילה קצרה יותר, או שאלו את ה-AI.'**
  String get searchNothingHint;

  /// No description provided for @searchDidNotFind.
  ///
  /// In he, this message translates to:
  /// **'לא מצאתם את מה שחיפשתם?'**
  String get searchDidNotFind;

  /// No description provided for @searchPartlyFailed.
  ///
  /// In he, this message translates to:
  /// **'חלק מהתוצאות לא נטענו'**
  String get searchPartlyFailed;

  /// No description provided for @searchClear.
  ///
  /// In he, this message translates to:
  /// **'ניקוי'**
  String get searchClear;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'he':
      return LHe();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
