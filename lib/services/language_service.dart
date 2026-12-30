import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

enum AppLanguage {
  english,
  amharic,
}

extension AppLanguageExtension on AppLanguage {
  String get code => this == AppLanguage.english ? 'en' : 'am';
  String get badgeCode => this == AppLanguage.english ? 'EN' : 'AM';
  String get shortLabel => this == AppLanguage.english ? 'EN' : 'አማ';
  String get displayName => this == AppLanguage.english ? 'English' : 'አማርኛ';
}

/// Centralized i18n localization service backed by assets/i18n/*.json.
class LanguageService extends ChangeNotifier {
  static final LanguageService _instance = LanguageService._internal();
  factory LanguageService() => _instance;
  LanguageService._internal();

  AppLanguage _currentLanguage = AppLanguage.english;
  Map<String, String> _enMap = {};
  Map<String, String> _amMap = {};
  bool _loaded = false;

  AppLanguage get currentLanguage => _currentLanguage;
  bool get isAmharic => _currentLanguage == AppLanguage.amharic;
  bool get isLoaded => _loaded;

  /// Load i18n JSON bundles from assets/i18n/en.json and assets/i18n/am.json.
  Future<void> loadI18n() async {
    try {
      final enJson = await rootBundle.loadString('assets/i18n/en.json');
      final amJson = await rootBundle.loadString('assets/i18n/am.json');
      _enMap = Map<String, String>.from(json.decode(enJson) as Map);
      _amMap = Map<String, String>.from(json.decode(amJson) as Map);
      _loaded = true;
      notifyListeners();
    } catch (_) {
      // Fallback to embedded translations if asset bundle is unavailable.
    }
  }

  void setLanguage(AppLanguage language) {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      notifyListeners();
    }
  }

  void toggleLanguage() {
    _currentLanguage = _currentLanguage == AppLanguage.english
        ? AppLanguage.amharic
        : AppLanguage.english;
    notifyListeners();
  }

  /// Translate a key into the currently selected language.
  String t(String key) {
    if (_loaded) {
      final activeMap = isAmharic ? _amMap : _enMap;
      if (activeMap.containsKey(key)) return activeMap[key]!;
      if (_enMap.containsKey(key)) return _enMap[key]!;
    }
    final entry = _translations[key];
    if (entry == null) return key;
    return isAmharic ? (entry['am'] ?? entry['en'] ?? key) : (entry['en'] ?? key);
  }

  static const Map<String, Map<String, String>> _translations = {
    // App & Navigation
    'app_name': {'en': 'PharmaFind', 'am': 'መድኃኒት መፈለጊያ'},
    'select_language': {'en': 'Select language', 'am': 'ቋንቋ ይምረጡ'},
    'choose_preferred_language': {
      'en': 'Choose your preferred language',
      'am': 'የሚመርጡትን ቋንቋ ይምረጡ'
    },
    'app_subtitle': {
      'en': 'Pharmacy & Medicine Discovery',
      'am': 'የፋርማሲ እና የመድኃኒት መፈለጊያ'
    },
    'nav_home': {'en': 'Home', 'am': 'መነሻ'},
    'nav_medicines': {'en': 'Medicines', 'am': 'መድኃኒቶች'},
    'nav_pharmacies': {'en': 'Pharmacies', 'am': 'ፋርማሲዎች'},
    'nav_admin': {'en': 'Admin', 'am': 'አስተዳዳሪ'},
    'nav_my_pharmacy': {'en': 'My Pharmacy', 'am': 'ፋርማሲዬ'},
    'nav_reviews': {'en': 'Reviews', 'am': 'ግምገማዎች'},
    'nav_saved': {'en': 'Saved', 'am': 'የተቀመጡ'},
    'nav_sign_in': {'en': 'Sign In', 'am': 'ይግቡ'},

    // Role Switcher Bar
    'actor_role': {'en': 'Actor Role:', 'am': 'የተጠቃሚ ሚና:'},
    'role_visitor': {'en': 'Visitor / Medicine Seeker', 'am': 'ጎብኚ / መድኃኒት ፈላጊ'},
    'role_customer': {'en': 'Registered Customer', 'am': 'የተመዘገበ ደንበኛ'},
    'role_rep': {'en': 'Pharmacy Representative', 'am': 'የፋርማሲ ተወካይ'},
    'role_admin': {'en': 'System Administrator', 'am': 'የስርዓት አስተዳዳሪ'},
    'role_super_admin': {'en': 'Super Administrator', 'am': 'ዋና የስርዓት አስተዳዳሪ'},
    'role_reviewer': {'en': 'Content Reviewer', 'am': 'የይዘት ገምጋሚ'},

    // Splash & Welcome / About Screen
    'splash_tagline': {
      'en': 'Pharmacy Locator & Medicine Availability',
      'am': 'የፋርማሲ መገኛ እና የመድኃኒት ክምችት'
    },
    'skip': {'en': 'Skip', 'am': 'ዝለል'},
    'welcome_subtitle': {
      'en': 'Pharmacy Marketing, Locator & Medicine Availability',
      'am': 'የፋርማሲ ማስታወቂያ፣ መገኛ እና የመድኃኒት ክምችት መተግበሪያ'
    },
    'about_title': {'en': 'About PharmaFind', 'am': 'ስለ መድኃኒት መፈለጊያ'},
    'about_desc': {
      'en':
          'PharmaFind helps people discover participating pharmacies, search medicine availability in real time, and view directions and contact information before travelling.',
      'am':
          'ይህ መተግበሪያ ሰዎች ተሳታፊ መድኃኒት ቤቶችን እንዲያገኙ፣ የመድኃኒቶችን ክምችት በቀጥታ እንዲፈልጉ፣ እና ከመጓዛቸው በፊት አቅጣጫና የስልክ አድራሻ እንዲመለከቱ ይረዳል።'
    },
    'feat_search_title': {
      'en': 'Medicine Search & Stock Availability',
      'am': 'የመድኃኒት ፍለጋ እና የክምችት ሁኔታ'
    },
    'feat_search_sub': {
      'en': 'Check if medicine is reported Available or Low Stock.',
      'am': 'መድኃኒቱ በክምችት መኖሩን ወይም ማነሱን ይመልከቱ።'
    },
    'feat_fresh_title': {
      'en': 'Freshness Timestamps',
      'am': 'የመረጃ ትኩስነት ሰዓት'
    },
    'feat_fresh_sub': {
      'en': 'See exactly when pharmacy stock was last updated.',
      'am': 'የፋርማሲው ክምችት መቼ እንደተዘመነ በትክክል ይወቁ።'
    },
    'feat_discovery_title': {
      'en': 'Pharmacy Discovery & Directions',
      'am': 'የፋርማሲ መገኛ እና አቅጣጫ'
    },
    'feat_discovery_sub': {
      'en': 'Get opening hours, phone numbers, and location map.',
      'am': 'የመክፈቻ ሰዓት፣ ስልክ ቁጥር እና የአካባቢ አቅጣጫ ያግኙ።'
    },
    'feat_notice_title': {'en': 'Important Notice', 'am': 'ጠቃሚ ማሳሰቢያ'},
    'feat_notice_sub': {
      'en': 'Informational platform only. Does not replace doctors.',
      'am': 'ለመረጃ ብቻ የሚያገለግል ነው፤ የሐኪም ምክርን አይተካም።'
    },
    'get_started': {'en': 'Get Started', 'am': 'ወደ መተግበሪያው ቀጥል'},
    'version_label': {
      'en': 'Version 1.0.0 (Android & Web)',
      'am': 'ስሪት 1.0.0 (አንድሮይድ እና ዌብ)'
    },

    // Home Screen
    'select_area': {'en': 'Select Area', 'am': 'አካባቢ ይምረጡ'},
    'all_areas': {'en': 'All Areas', 'am': 'ሁሉም አካባቢዎች'},
    'area_filtered_to': {
      'en': 'Search Area filtered to:',
      'am': 'የፍለጋ አካባቢ ተቀይሯል ወደ:'
    },
    'saved_tooltip': {
      'en': 'Saved Medicines & Pharmacies',
      'am': 'የተቀመጡ መድኃኒቶች እና ፋርማሲዎች'
    },
    'about_tooltip': {'en': 'About PharmaFind', 'am': 'ስለ መድኃኒት መፈለጊያ'},
    'find_essential_medicines': {
      'en': 'Find Essential Medicines',
      'am': 'አስፈላጊ መድኃኒቶችን ይፈልጉ'
    },
    'search_hero_sub': {
      'en': 'Search generic or brand names to locate participating pharmacies reporting stock.',
      'am': 'ክምችት ያላቸውን ተሳታፊ ፋርማሲዎች ለማግኘት በመድኃኒት ስም ይፈልጉ።'
    },
    'search_hint_short': {
      'en': 'e.g. Amoxicillin, Paracetamol, Ventolin...',
      'am': 'ለምሳሌ Amoxicillin, Paracetamol...'
    },
    'search_btn': {'en': 'SEARCH', 'am': 'ፈልግ'},
    'are_you_owner': {
      'en': 'Are you a Pharmacy Owner?',
      'am': 'የፋርማሲ ባለቤት ነዎት?'
    },
    'promote_pharmacy': {
      'en': 'Promote your pharmacy and list medicine availability.',
      'am': 'ፋርማሲዎን ያስተዋውቁ እና የመድኃኒት ክምችትዎን ያሳውቁ።'
    },
    'register_btn': {'en': 'Register', 'am': 'ይመዝገቡ'},
    'rep_welcome': {
      'en': 'Pharmacy Rep Portal Ready',
      'am': 'የፋርማሲ ተወካይ ፖርታል ዝግጁ ነው'
    },
    'rep_welcome_sub': {
      'en': 'Manage your pharmacy profile and update medicine availability.',
      'am': 'የፋርማሲ መገለጫዎን ያስተዳድሩ እና የመድኃኒት ክምችት ያዘምኑ።'
    },
    'open_dashboard': {'en': 'Open Dashboard', 'am': 'ዳሽቦርድ ክፈት'},
    'admin_portal': {'en': 'Administrator Moderation', 'am': 'የአስተዳዳሪ መቆጣጠሪያ'},
    'admin_portal_sub': {
      'en': 'Review pending pharmacies and customer reports.',
      'am': 'በመጠባበቅ ላይ ያሉ ፋርማሲዎችን እና ሪፖርቶችን ይገምግሙ።'
    },
    'reviewer_portal': {'en': 'Content Reviewer Queue', 'am': 'የይዘት ገምጋሚ ዝርዝር'},
    'reviewer_portal_sub': {
      'en': 'Verify educational medicine descriptions before publication.',
      'am': 'ትምህርታዊ የመድኃኒት ማብራሪያዎችን ከመታተማቸው በፊት ያረጋግጡ።'
    },
    'medicine_categories': {'en': 'Medicine Categories', 'am': 'የመድኃኒት ምድቦች'},
    'view_all': {'en': 'View All', 'am': 'ሁሉንም እይ'},
    'common_medicines': {
      'en': 'Common Essential Medicines',
      'am': 'የተለመዱ አስፈላጊ መድኃኒቶች'
    },
    'browse_full_list': {'en': 'Browse Full List', 'am': 'ሙሉ ዝርዝር እይ'},
    'participating_pharmacies': {
      'en': 'Active Participating Pharmacies',
      'am': 'ንቁ ተሳታፊ ፋርማሲዎች'
    },
    'see_map_list': {'en': 'See All', 'am': 'ሁሉንም እይ'},
    'pharmacies_reporting': {
      'en': 'pharmacies reporting',
      'am': 'ፋርማሲዎች ሪፖርት አድርገዋል'
    },
    'in_stock_at': {'en': 'available at', 'am': 'ይገኛል በ'},

    // Disclaimers, Badges & Freshness
    'notice_title': {
      'en': 'Important Health & Platform Notice',
      'am': 'ጠቃሚ የጤና እና የመተግበሪያ ማሳሰቢያ'
    },
    'notice_body': {
      'en':
          'PharmaFind is a pharmacy locator and availability marketing service. It does not sell medicines, diagnose health conditions, or replace professional consultation. Availability is pharmacy-reported and may change; please call the pharmacy before travelling.',
      'am':
          'መድኃኒት መፈለጊያ የመድኃኒት ቤቶች መገኛ እና የመድኃኒት ክምችት ማሳወቂያ አገልግሎት ነው። መድኃኒት አይሸጥም፣ በሽታ አይመረምርም፣ እንዲሁም የሐኪም ምክርን አይተካም። ክምችቱ በመድኃኒት ቤቶች የሚሞላ ስለሆነ ከመሄድዎ በፊት ይደውሉ።'
    },
    'notice_compact': {
      'en':
          'Informational Only: Call the pharmacy to confirm physical stock before travelling.',
      'am': 'ለመረጃ ብቻ፦ ከመጓዝዎ በፊት ክምችቱን በስልክ ደውለው ያረጋግጡ።'
    },
    'no_match_title': {
      'en': 'No Matching Listing Found on PharmaFind',
      'am': 'በመድኃኒት መፈለጊያው ላይ ተዛማጅ መረጃ አልተገኘም'
    },
    'status_available': {'en': 'Available', 'am': 'ይገኛል'},
    'status_limited': {'en': 'Limited Availability', 'am': 'ውስን ክምችት'},
    'status_unavailable': {'en': 'Unavailable', 'am': 'አይገኝም'},
    'status_unconfirmed': {
      'en': 'Not Recently Confirmed',
      'am': 'በቅርቡ አልተረጋገጠም'
    },
    'sym_available': {'en': '[✓ In Stock]', 'am': '[✓ በክምችት አለ]'},
    'sym_limited': {'en': '[! Low Stock]', 'am': '[! ውስን ክምችት]'},
    'sym_unavailable': {'en': '[✕ Out of Stock]', 'am': '[✕ አልቋል]'},
    'sym_unconfirmed': {'en': '[? Unconfirmed]', 'am': '[? ያልተረጋገጠ]'},
    'freshness_warning': {
      'en': 'May be outdated (>48h). Call pharmacy to confirm.',
      'am': 'መረጃው የቆየ ሊሆን ይችላል (>48 ሰዓት)። ደውለው ያረጋግጡ።'
    },
    'updated_prefix': {'en': 'Updated', 'am': 'የተዘመነው'},

    // Medicine Search & Detail
    'search_medicines': {'en': 'Search Medicines', 'am': 'መድኃኒቶችን ፈልግ'},
    'search_field_hint': {
      'en': 'Search by generic name, brand, or manufacturer...',
      'am': 'በመድኃኒት ስም፣ በብራንድ ወይም በአምራች ይፈልጉ...'
    },
    'all_forms': {'en': 'All Forms', 'am': 'ሁሉም ዓይነቶች'},
    'all_categories': {'en': 'All Categories', 'am': 'ሁሉም ምድቦች'},
    'found': {'en': 'Found', 'am': 'ተገኝቷል'},
    'matching_medicine': {'en': 'matching medicine', 'am': 'ተዛማጅ መድኃኒት'},
    'matching_medicines': {'en': 'matching medicines', 'am': 'ተዛማጅ መድኃኒቶች'},
    'medicine_details': {'en': 'Medicine Details', 'am': 'የመድኃኒት ዝርዝር'},
    'generic_name': {'en': 'Generic Name', 'am': 'ዋና ስም (Generic)'},
    'brand_name': {'en': 'Brand Name', 'am': 'የንግድ ስም (Brand)'},
    'strength': {'en': 'Strength', 'am': 'መጠን (Strength)'},
    'dosage_form': {'en': 'Dosage Form', 'am': 'የአወሳሰድ ቅርጽ'},
    'manufacturer': {'en': 'Manufacturer', 'am': 'አምራች'},
    'manufacturing_country': {'en': 'Manufacturing Country', 'am': 'የተመረተበት ሀገር'},
    'not_confirmed': {'en': 'Not confirmed', 'am': 'ያልተረጋገጠ'},
    'educational_info': {'en': 'Educational Information', 'am': 'ትምህርታዊ መረጃ'},
    'pending_review_notice': {
      'en': 'Educational description is currently pending content review.',
      'am': 'ትምህርታዊ ማብራሪያው በይዘት ገምጋሚ እየታየ ነው።'
    },
    'participating_listings': {
      'en': 'Participating Pharmacy Listings',
      'am': 'የተሳታፊ ፋርማሲዎች ዝርዝር'
    },
    'estimated_price': {'en': 'Estimated Price', 'am': 'ግምታዊ ዋጋ'},
    'call_pharmacy': {'en': 'Call', 'am': 'ደውል'},
    'directions': {'en': 'Directions', 'am': 'አቅጣጫ'},
    'report_inaccuracy': {'en': 'Report Issue', 'am': 'ስህተት ሪፖርት አድርግ'},
    'save_bookmark': {'en': 'Save', 'am': 'አስቀምጥ'},
    'saved_bookmark': {'en': 'Saved', 'am': 'ተቀምጧል'},
    'confirm_before_travel': {
      'en': 'Confirm Before Travelling',
      'am': 'ከመጓዝዎ በፊት ያረጋግጡ'
    },
    'close': {'en': 'Close', 'am': 'ዝጋ'},

    // Pharmacies List & Detail
    'pharmacies_title': {'en': 'Participating Pharmacies', 'am': 'ተሳታፊ ፋርማሲዎች'},
    'search_pharmacies_hint': {
      'en': 'Search pharmacy by name or address...',
      'am': 'ፋርማሲ በስም ወይም በአድራሻ ይፈልጉ...'
    },
    'pharmacy_details': {'en': 'Pharmacy Details', 'am': 'የፋርማሲ ዝርዝር'},
    'opening_hours': {'en': 'Opening Hours', 'am': 'የስራ ሰዓት'},
    'phone_number': {'en': 'Phone Number', 'am': 'ስልክ ቁጥር'},
    'address': {'en': 'Address', 'am': 'አድራሻ'},
    'services_offered': {'en': 'Services Offered', 'am': 'የሚሰጡ አገልግሎቶች'},
    'listed_medicines': {'en': 'Listed Medicines', 'am': 'የተዘረዘሩ መድኃኒቶች'},
    'turn_by_turn': {'en': 'Turn-by-Turn Directions', 'am': 'የአቅጣጫ መመሪያ'},

    // Auth & Customer
    'sign_in_title': {'en': 'Sign In to PharmaFind', 'am': 'ወደ መድኃኒት መፈለጊያ ይግቡ'},
    'create_account': {'en': 'Create Account', 'am': 'መለያ ይፍጠሩ'},
    'email_label': {'en': 'Email Address', 'am': 'ኢሜይል አድራሻ'},
    'password_label': {'en': 'Password', 'am': 'የይለፍ ቃል'},
    'display_name_label': {'en': 'Full Name', 'am': 'ሙሉ ስም'},
    'sign_in_btn': {'en': 'Sign In', 'am': 'ይግቡ'},
    'sign_out_btn': {'en': 'Sign Out', 'am': 'ውጣ'},
    'saved_items_title': {
      'en': 'Saved Items & Bookmarks',
      'am': 'የተቀመጡ መድኃኒቶች እና ፋርማሲዎች'
    },
    'no_saved_items': {'en': 'No Saved Items Yet', 'am': 'እስካሁን የተቀመጠ የለም'},
    'report_title': {
      'en': 'Report Inaccurate Information',
      'am': 'የተሳሳተ መረጃ ሪፖርት ያድርጉ'
    },
    'submit_report': {'en': 'Submit Report', 'am': 'ሪፖርት ላክ'},

    // Rep, Admin & Reviewer
    'rep_dashboard_title': {
      'en': 'Pharmacy Representative Dashboard',
      'am': 'የፋርማሲ ተወካይ ዳሽቦርድ'
    },
    'manage_listings': {
      'en': 'Manage Medicine Listings',
      'am': 'የመድኃኒት ዝርዝሮችን ያስተዳድሩ'
    },
    'register_pharmacy_title': {
      'en': 'Pharmacy Registration',
      'am': 'የፋርማሲ ምዝገባ'
    },
    'admin_dashboard_title': {
      'en': 'System Admin Dashboard',
      'am': 'የስርዓት አስተዳዳሪ ዳሽቦርድ'
    },
    'content_review_title': {
      'en': 'Educational Content Review',
      'am': 'የትምህርታዊ ይዘት ግምገማ'
    },
    'pending_pharmacies': {
      'en': 'Pending Registrations',
      'am': 'በመጠባበቅ ላይ ያሉ ምዝገባዎች'
    },
    'customer_reports': {'en': 'Customer Reports', 'am': 'የደንበኞች ሪፖርቶች'},
    'activity_logs': {'en': 'Activity Logs', 'am': 'የእንቅስቃሴ መዝገብ'},
    'approve': {'en': 'Approve', 'am': 'አጽድቅ'},
    'reject': {'en': 'Reject', 'am': 'ውድቅ አድርግ'},
    'suspend': {'en': 'Suspend', 'am': 'አግድ'},
    'resolve': {'en': 'Resolve', 'am': 'ፍታ'},
    'add_listing': {'en': 'Add Listing', 'am': 'መድኃኒት ጨምር'},
    'update_status': {'en': 'Update Status', 'am': 'ሁኔታውን አዘምን'},
  };
}
