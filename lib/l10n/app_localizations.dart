import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// The two languages the app ships with.
enum AppLanguage { english, bangla }

/// Lightweight localizations.
///
/// Keys are the English source strings; the map holds their Bangla
/// equivalents. Anything not in the map simply falls back to English, so new
/// UI can be added without breaking either language.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('bn')];

  static const delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// Falls back to English when used in isolated widget tests that don't
  /// install [delegates].
  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      AppLocalizations(const Locale('en'));

  bool get isBangla => locale.languageCode == 'bn';

  String t(String key) => isBangla ? (_bangla[key] ?? key) : key;

  static const Map<String, String> _bangla = {
    // Shell / navigation
    'Home': 'হোম',
    'Transactions': 'লেনদেন',
    'Ledger': 'খাতা',
    'Categories': 'বিভাগ',
    'Insights': 'অন্তর্দৃষ্টি',
    'Profile': 'প্রোফাইল',
    'Add': 'যোগ করুন',
    'Cancel': 'বাতিল',
    'Save': 'সংরক্ষণ',
    'Delete': 'মুছুন',
    'Edit': 'সম্পাদনা',
    'Close': 'বন্ধ',
    'Done': 'সম্পন্ন',
    'Back': 'ফিরে যান',
    'Search': 'খুঁজুন',
    'Filter': 'ফিল্টার',
    'All': 'সব',
    'Today': 'আজ',
    'Yesterday': 'গতকাল',
    'This Month': 'এই মাস',
    'Last Month': 'গত মাস',
    'Total': 'মোট',
    'Amount': 'অর্থমূল্য',
    'Date': 'তারিখ',
    'Note': 'নোট',
    'Type': 'ধরন',
    'Category': 'বিভাগ',
    'Subcategory': 'উপবিভাগ',
    'Optional': 'ঐচ্ছিক',
    'Income': 'আয়',
    'Expense': 'খরচ',
    'Other': 'অন্যান্য',
    'Balance': 'ব্যালেন্স',

    // Home
    'My Money': 'আমার টাকা',
    'MY MONEY': 'আমার টাকা',
    'Personal Finance': 'ব্যক্তিগত অর্থ',
    'Current Balance': 'বর্তমান ব্যালেন্স',
    'Recent Transactions': 'সাম্প্রতিক লেনদেন',
    'View all': 'সব দেখুন',
    'No recent transactions': 'কোনো সাম্প্রতিক লেনদেন নেই',
    'Transactions from today & previous day will appear here':
        'আজকের ও গতকালের লেনদেন এখানে দেখা যাবে',
    'Monthly Budget': 'মাসিক বাজেট',
    'No budget planned yet': 'এখনো কোনো বাজেট পরিকল্পনা নেই',
    'Set category limits and track them here':
        'বিভাগভিত্তিক সীমা নির্ধারণ করে এখানে ট্র্যাক করুন',
    'Plan': 'পরিকল্পনা',
    'Budget': 'বাজেট',

    // Profile & settings
    'Profile & Settings': 'প্রোফাইল ও সেটিংস',
    'Device Sync Active': 'ডিভাইস সিঙ্ক সক্রিয়',
    'ACCOUNTS': 'অ্যাকাউন্ট',
    'CURRENCY': 'মুদ্রা',
    'Active': 'সক্রিয়',
    'FINANCIAL CONFIGURATION': 'আর্থিক কনফিগারেশন',
    'Auto-Saved': 'স্বয়ংক্রিয়ভাবে সংরক্ষিত',
    'Default Currency': 'ডিফল্ট মুদ্রা',
    'Global display across all ledgers': 'সব খাতায় একই মুদ্রা প্রদর্শন',
    'Budget Period Cycle': 'বাজেট সময়চক্র',
    'Recalculates monthly bounds': 'মাসিক সীমা পুনরায় গণনা করে',
    'Number Formatting': 'সংখ্যা বিন্যাস',
    'Preview': 'পূর্বরূপ',
    'SECURITY & DATA': 'নিরাপত্তা ও ডেটা',
    'Local-first encrypted': 'লোকাল-ফার্স্ট এনক্রিপ্টেড',
    'Face ID / Biometrics': 'ফেস আইডি / বায়োমেট্রিক্স',
    'Require unlock on app entry': 'অ্যাপে প্রবেশে আনলক প্রয়োজন',
    'My Money Locked': 'আমার টাকা লক করা',
    'Biometric protection is enabled for your financial privacy':
        'আপনার আর্থিক গোপনীয়তার জন্য বায়োমেট্রিক সুরক্ষা সক্রিয় আছে',
    'Unlock App': 'অ্যাপ আনলক করুন',
    'Use Passcode': 'পাসকোড ব্যবহার করুন',
    'Enter your passcode to unlock My Money':
        'আমার টাকা আনলক করতে পাসকোড দিন',
    'Unlock My Money to access your financial data':
        'আপনার আর্থিক তথ্য দেখতে আমার টাকা আনলক করুন',
    'Export Ledger Data': 'খাতার ডেটা এক্সপোর্ট',
    'Download formatted CSV or Excel file': 'CSV বা Excel ফাইল ডাউনলোড করুন',
    'Backup & Restore': 'ব্যাকআপ ও পুনরুদ্ধার',
    'Last synced': 'সর্বশেষ সিঙ্ক',
    'Sync': 'সিঙ্ক',
    'PREFERENCES': 'পছন্দসমূহ',
    'Appearance': 'চেহারা',
    'mode active': 'মোড সক্রিয়',
    'Light': 'লাইট',
    'Dark': 'ডার্ক',
    'Auto': 'অটো',
    'Language': 'ভাষা',
    'Bangla': 'বাংলা',
    'English': 'ইংরেজি',
    'Daily Entry Reminder': 'দৈনিক এন্ট্রি রিমাইন্ডার',
    'Scheduled ping at': 'নির্ধারিত সময়',
    'Switch Account or Log Out': 'অ্যাকাউন্ট বদলান বা লগ আউট',
    'Encrypted with Secure Enclave · Offline Ready':
        'সিকিউর এনক্লেভ দ্বারা এনক্রিপ্টেড · অফলাইন প্রস্তুত',
    'Edit Profile': 'প্রোফাইল সম্পাদনা',
    'Full name': 'পুরো নাম',
    'Email address': 'ইমেইল ঠিকানা',
    'Profile updated': 'প্রোফাইল হালনাগাদ হয়েছে',
    'Choose photo source': 'ছবির উৎস বেছে নিন',
    'Take a photo': 'ছবি তুলুন',
    'Choose from gallery': 'গ্যালারি থেকে বাছুন',
    'Remove photo': 'ছবি সরান',
    'Profile photo updated': 'প্রোফাইল ছবি হালনাগাদ হয়েছে',
    'Profile photo removed': 'প্রোফাইল ছবি সরানো হয়েছে',
    'Biometric lock enabled': 'বায়োমেট্রিক লক চালু হয়েছে',
    'Biometric lock disabled': 'বায়োমেট্রিক লক বন্ধ হয়েছে',
    'Biometrics not available on this device.': 'এই ডিভাইসে বায়োমেট্রিক পাওয়া যায় না।',
    'Authentication failed.': 'সত্যায়ন ব্যর্থ হয়েছে।',
    'Authenticate to enable biometric lock': 'বায়োমেট্রিক লক চালু করতে সত্যায়ন করুন',
    'Authenticate to disable biometric lock': 'বায়োমেট্রিক লক বন্ধ করতে সত্যায়ন করুন',
    "Couldn't save that setting. Please try again.": 'সেটিংসটি সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।',
    'Daily reminder enabled': 'দৈনিক রিমাইন্ডার চালু',
    'Daily reminder turned off': 'দৈনিক রিমাইন্ডার বন্ধ',
    'Backup synced just now': 'ব্যাকআপ এখনই সিঙ্ক হয়েছে',
    'Got it': 'বুঝেছি',
    'Could not load that photo. Please try again.':
        'ছবিটি লোড করা যায়নি। আবার চেষ্টা করুন।',
    'Your ledger is stored locally and encrypted on this device. Account switching and sign-in will be available when cloud sync is enabled.': 'আপনার খাতা এই ডিভাইসে স্থানীয়ভাবে এনক্রিপ্ট করে সংরক্ষিত। ক্লাউড সিঙ্ক চালু হলে অ্যাকাউন্ট বদলানো ও সাইন-ইন পাওয়া যাবে।',
    'MY MONEY · VERSION 2.4.1 (BUILD 412)':
        'আমার টাকা · সংস্করণ ২.৪.১ (বিল্ড ৪১২)',
    'FREE': 'ফ্রি',
    'Lifetime': 'আজীবন',

    // Transactions & categories
    'Add Transaction': 'লেনদেন যোগ করুন',
    'Transaction added': 'লেনদেন যোগ করা হয়েছে',
    'Transaction updated': 'লেনদেন হালনাগাদ হয়েছে',
    'No transactions found': 'কোনো লেনদেন পাওয়া যায়নি',
    'Export': 'এক্সপোর্ট',
    'Export Data': 'ডেটা এক্সপোর্ট',
    'Date Range': 'তারিখ পরিসর',
    'Start date': 'শুরুর তারিখ',
    'End date': 'শেষ তারিখ',
    'Add Category': 'বিভাগ যোগ করুন',
    'No categories yet': 'এখনো কোনো বিভাগ নেই',
    'Subcategories': 'উপবিভাগ',
    'Add Subcategory': 'উপবিভাগ যোগ করুন',
    'Name': 'নাম',
    'Icon': 'আইকন',
    'Color': 'রঙ',

    // Insights / budgets
    'Analytics': 'বিশ্লেষণ',
    'Others': 'অন্যান্য',
    'Category breakdown': 'বিভাগভিত্তিক বিশ্লেষণ',
    'Daily activity': 'দৈনিক কার্যকলাপ',
    'Cumulative trend': 'সঞ্চিত প্রবণতা',
    'How the total built up over the month': 'মাস জুড়ে মোট কীভাবে বেড়েছে',
    'Running total': 'চলতি মোট',
    '6-month comparison': '৬-মাসের তুলনা',
    'Income vs expense (last 6 months)': 'আয় বনাম খরচ (গত ৬ মাস)',
    'Category ranking': 'বিভাগের ক্রম',
    'Top contributors this month': 'এই মাসের শীর্ষ অবদানকারী',
    'No data for this month': 'এই মাসের কোনো ডেটা নেই',
    'Start': 'শুরু',
    'Daily average': 'দৈনিক গড়',
    'Top category': 'শীর্ষ বিভাগ',
    'Overview': 'সংক্ষিপ্ত বিবরণ',
    'Category-wise': 'বিভাগ অনুযায়ী',
    'Daily': 'দৈনিক',
    'Monthly': 'মাসিক',
    'Cumulative': 'সঞ্চিত',
    'Spent': 'খরচ হয়েছে',
    'Remaining': 'অবশিষ্ট',
    'Over limit': 'সীমা অতিক্রম',
    'Create Budget': 'বাজেট তৈরি করুন',
    'No budgets yet': 'এখনো কোনো বাজেট নেই',
    'Set a limit': 'একটি সীমা নির্ধারণ করুন',
    'Planned': 'পরিকল্পিত',
    'Left': 'বাকি',

    // Reminder sheet
    'Daily Reminder': 'দৈনিক রিমাইন্ডার',
    'Enable Reminder': 'রিমাইন্ডার চালু করুন',
    'Reminder Time': 'রিমাইন্ডার সময়',
    'Tap to change time': 'সময় বদলাতে ট্যাপ করুন',
    'Save Settings': 'সেটিংস সংরক্ষণ',
    'Send Test Notification Now': 'এখনই পরীক্ষামূলক বিজ্ঞপ্তি পাঠান',
    'Test notification sent! Check your notification bar.':
        'পরীক্ষামূলক বিজ্ঞপ্তি পাঠানো হয়েছে! বিজ্ঞপ্তি বার দেখুন।',

    // Months & weekdays
    'January': 'জানুয়ারি',
    'February': 'ফেব্রুয়ারি',
    'March': 'মার্চ',
    'April': 'এপ্রিল',
    'May': 'মে',
    'June': 'জুন',
    'July': 'জুলাই',
    'August': 'আগস্ট',
    'September': 'সেপ্টেম্বর',
    'October': 'অক্টোবর',
    'November': 'নভেম্বর',
    'December': 'ডিসেম্বর',
    'Jan': 'জানু',
    'Feb': 'ফেব',
    'Mar': 'মার',
    'Apr': 'এপ্র',
    'Jun': 'জুন',
    'Jul': 'জুল',
    'Aug': 'আগ',
    'Sep': 'সেপ',
    'Oct': 'অক্ট',
    'Nov': 'নভে',
    'Dec': 'ডিসে',
    'Monday': 'সোমবার',
    'Tuesday': 'মঙ্গলবার',
    'Wednesday': 'বুধবার',
    'Thursday': 'বृহস্পতিবার',
    'Friday': 'শুক্রবার',
    'Saturday': 'শনিবার',
    'Sunday': 'রবিবার',

    // Home / shell / shared widgets
    'Error: ': 'ত্রুটি: ',
    'Month Filter ON': 'মাস ফিল্টার চালু',
    'All Time': 'সম্পূর্ণ সময়',
    'Previous Month': 'গত মাস',
    'Next Month': 'পরের মাস',
    'Delete Transaction': 'লেনদেন মুছুন',
    'Are you sure you want to delete this entry?':
        'এই এন্ট্রিটি মুছে ফেলতে চান কি?',
    'Unknown': 'অজানা',
    'Amount (৳)': 'অর্থমূল্য (৳)',
    'Note (optional)': 'নোট (ঐচ্ছিক)',
    'Enter amount': 'অর্থমূল্য লিখুন',
    'Invalid number': 'অবৈধ সংখ্যা',
    'Must be > 0': 'অবশ্যই ০-এর বেশি',
    'Create New Entry': 'নতুন এন্ট্রি তৈরি করুন',
    'New': 'নতুন',
    'What would you like to record?': 'আপনি কী রেকর্ড করতে চান?',
    'Add Expense': 'খরচ যোগ করুন',
    'Log daily spending & bills': 'দৈনিক খরচ ও বিল রেকর্ড করুন',
    'Add Income': 'আয় যোগ করুন',
    'Record salary, sales, or returns': 'বেতন, বিক্রয় বা রিটার্ন রেকর্ড করুন',
    'Transfer / Other': 'স্থানান্তর / অন্যান্য',
    'Between wallets or bank accounts': 'ওয়ালেট বা ব্যাংক অ্যাকাউন্টের মধ্যে',
    'SMART SHORTCUTS': 'স্মার্ট শর্টকাট',
    'New Category': 'নতুন বিভাগ',
    'Custom tags': 'কাস্টম ট্যাগ',
    'Budget Goal': 'বাজেট লক্ষ্য',
    'Target Nov': 'লক্ষ্য নভেম্বর',
    'Scan Receipt': 'রিসিট স্ক্যান',
    'or bKash SMS': 'অথবা বিকাশ এসএমএস',
    'AI OCR Receipt Scanning coming soon!':
        'এআই ওসিআর রিসিট স্ক্যান শীঘ্রই আসছে!',

    // Budgets
    'Delete Budget': 'বাজেট মুছুন',
    'Remove this category limit from the plan? Your transactions will not be affected.':
        'পরিকল্পনা থেকে এই বিভাগের সীমা সরান? আপনার লেনদেন প্রভাবিত হবে না।',
    'Budget Planner': 'বাজেট পরিকল্পক',
    'Planning for': 'পরিকল্পনা',
    'days': 'দিন',
    'Category Budgets': 'বিভাগভিত্তিক বাজেট',
    'Spending without a budget': 'বাজেট ছাড়াই খরচ',
    'categories': 'বিভাগ',
    'Total Planned': 'মোট পরিকল্পিত',
    'No limits set yet — add categories to start planning':
        'এখনো কোনো সীমা নেই — পরিকল্পনা শুরু করতে বিভাগ যোগ করুন',
    'Over by': 'অতিরিক্ত',
    'days left this month': 'এই মাসে বাকি দিন',
    'safe to spend per day': 'প্রতিদিন খরচযোগ্য',
    'Planning ahead': 'আগেভাগে পরিকল্পনা',
    'days to spend': 'খরচের দিন',
    'Month ended': 'মাস শেষ',
    'over by': 'অতিরিক্ত',
    'unspent': 'অখরচিত',
    'No budgets planned for': 'এর জন্য কোনো বাজেট নেই',
    'Set a limit for each category and this page will track how much is left as the month goes on.': 'প্রতিটি বিভাগের জন্য সীমা নির্ধারণ করুন; মাস জুড়ে কত বাকি আছে এই পাতায় দেখা যাবে।',
    'Add First Budget': 'প্রথম বাজেট যোগ করুন',
    'spent, no limit': 'খরচ হয়েছে, কোনো সীমা নেই',
    'Edit Budget': 'বাজেট সম্পাদনা',
    'PLAN MONTH': 'পরিকল্পনার মাস',
    'CATEGORY': 'বিভাগ',
    'Select a category': 'একটি বিভাগ বাছুন',
    'MONTHLY LIMIT': 'মাসিক সীমা',
    'Auto-calculates from subcategories below, or enter directly':
        'নিচের উপবিভাগ থেকে স্বয়ংক্রিয়ভাবে গণনা হয়, অথবা সরাসরি লিখুন',
    'Enter an amount': 'অর্থমূল্য লিখুন',
    'Must be greater than 0': 'অবশ্যই ০-এর বেশি হতে হবে',
    'Update Budget': 'বাজেট হালনাগাদ',
    'Save Budget': 'বাজেট সংরক্ষণ',
    'Other month': 'অন্য মাস',
    'Create an expense category first': 'প্রথমে একটি খরচের বিভাগ তৈরি করুন',
    'Every category already has a plan for':
        'প্রতিটি বিভাগের জন্য ইতিমধ্যে পরিকল্পনা আছে',
    'Quick fill': 'দ্রুত পূরণ',
    'spent in this category so far': 'এই বিভাগে এখন পর্যন্ত খরচ',
    'Last month you spent': 'গত মাসে আপনি খরচ করেছেন',
    'Your plan is': 'আপনার পরিকল্পনা',
    'higher than last month': 'গত মাসের চেয়ে বেশি',
    'lower than last month': 'গত মাসের চেয়ে কম',
    'SUBCATEGORY LIMITS': 'উপবিভাগের সীমা',
    'subcategories': 'উপবিভাগ',
    'Set limits for each subcategory. The parent total calculates automatically.': 'প্রতিটি উপবিভাগের সীমা নির্ধারণ করুন। মূল মোট স্বয়ংক্রিয়ভাবে গণনা হয়।',
    'Total Parent Budget': 'মোট মূল বাজেট',
    'Combined limit of all subcategories': 'সব উপবিভাগের যৌথ সীমা',
    'spent this month': 'এই মাসে খরচ',
    'last month': 'গত মাস',
    'On track': 'ঠিক পথে',
    'Near limit': 'সীমার কাছে',
    'Over budget': 'বাজেটের বাইরে',
    'used': 'ব্যবহৃত',
    'over plan': 'পরিকল্পনার বাইরে',
    'still safe to spend': 'এখনো নিরাপদে খরচযোগ্য',
    'Unknown category': 'অজানা বিভাগ',
    'over limit': 'সীমার বাইরে',
    'left of': 'এর মধ্যে বাকি',
    'Hide breakdown': 'বিবরণ লুকান',
    'View breakdown': 'বিবরণ দেখুন',
    'over': 'অতিরিক্ত',

    // Transactions / categories / reminder (keys already defined above are omitted)
    'All Transactions': 'সব লেনদেন',
    'Could not open the share sheet.': 'শেয়ার শিট খোলা যায়নি।',
    'Date filter': 'তারিখ ফিল্টার',
    'Week': 'সপ্তাহ',
    'Last 7 days': 'গত ৭ দিন',
    'Month': 'মাস',
    'Last 30 days': 'গত ৩০ দিন',
    'Period': 'সময়কাল',
    'Custom': 'কাস্টম',
    'Search transactions...': 'লেনদেন খুঁজুন...',
    'No transactions in the selected dates': 'নির্বাচিত তারিখে কোনো লেনদেন নেই',
    'Custom Period': 'কাস্টম সময়কাল',
    'Start Date': 'শুরুর তারিখ',
    'End Date': 'শেষ তারিখ',
    'Apply': 'প্রয়োগ',
    'EXPORT RANGE': 'এক্সপোর্ট পরিসর',
    'Export transactions': 'লেনদেন এক্সপোর্ট',
    'Save your data as a file to share':
        'শেয়ারের জন্য আপনার ডেটা ফাইলে সংরক্ষণ করুন',
    'FORMAT': 'বিন্যাস',
    'DATE RANGE': 'তারিখ পরিসর',
    'All time': 'সম্পূর্ণ সময়',
    'Tap to choose dates': 'তারিখ বাছতে ট্যাপ করুন',
    'Tap to change': 'বদলাতে ট্যাপ করুন',
    'Clear dates': 'তারিখ মুছুন',
    'All categories': 'সব বিভাগ',
    'Export JSON': 'JSON এক্সপোর্ট',
    'Export Excel': 'Excel এক্সপোর্ট',
    'Export PDF': 'PDF এক্সপোর্ট',
    'No transactions match the selected filters.':
        'নির্বাচিত ফিল্টারের সাথে কোনো লেনদেন মেলেনি।',
    'Start date must be on or before the end date.':
        'শুরুর তারিখ শেষ তারিখের আগে বা সমান হতে হবে।',
    'Not enough storage space to save the export.':
        'এক্সপোর্ট সংরক্ষণের জন্য পর্যাপ্ত জায়গা নেই।',
    'Could not write the file. Please try again.':
        'ফাইলটি লেখা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।',
    'Could not read your transactions. Please try again.':
        'আপনার লেনদেন পড়া যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।',
    'Export failed. Please try again.':
        'এক্সপোর্ট ব্যর্থ হয়েছে। অনুগ্রহ করে আবার চেষ্টা করুন।',
    'Delete Category': 'বিভাগ মুছুন',
    'This will also delete all sub-categories. Continue?':
        'এতে সব উপবিভাগও মুছে যাবে। চালিয়ে যাবেন?',
    'No sub-categories': 'কোনো উপবিভাগ নেই',
    'Move Category feature coming soon': 'বিভাগ সরানোর সুবিধা শীঘ্রই আসছে',
    'Delete Subcategory': 'উপবিভাগ মুছুন',
    'Edit Subcategory': 'উপবিভাগ সম্পাদনা',
    'Move Category': 'বিভাগ সরান',
    'Add Sub-Category': 'উপবিভাগ যোগ করুন',
    'CATEGORY TYPE': 'বিভাগের ধরন',
    'PARENT CATEGORY (OPTIONAL)': 'মূল বিভাগ (ঐচ্ছিক)',
    'Top-level (no parent)': 'শীর্ষ-স্তর (মূল নেই)',
    'CATEGORY NAME': 'বিভাগের নাম',
    'e.g. Groceries, Utilities, Rent': 'যেমন: কিরানা, ইউটিলিটি, ভাড়া',
    'Save Changes': 'পরিবর্তন সংরক্ষণ',
    'Save Sub-Category': 'উপবিভাগ সংরক্ষণ',
    'Save Category': 'বিভাগ সংরক্ষণ',
    'Get reminded to record your daily spending':
        'দৈনিক খরচ রেকর্ড করতে মনে করিয়ে দিন',
    'Receive a notification once every day': 'প্রতিদিন একবার বিজ্ঞপ্তি পান',
    'NOTIFICATION MESSAGE STYLE': 'বিজ্ঞপ্তি বার্তার শৈলী',
    'PREVIEW IN STATUS BAR': 'স্ট্যাটাস বারে পূর্বরূপ',
    'Daily reminders turned off': 'দৈনিক রিমাইন্ডার বন্ধ',
    'now': 'এখন',
  };
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales
      .map((l) => l.languageCode)
      .contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}

/// `context.l10n.t('Home')` gives the localized string.
extension BuildContextLocalizations on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// `'Home'.tr(context)` gives the localized string.
extension LocalizedString on String {
  String tr(BuildContext context) => AppLocalizations.of(context).t(this);
}
