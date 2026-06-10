import 'dart:math';
import '../../models/user_profile.dart';

class QuotesService {
  static final QuotesService _instance = QuotesService._internal();
  factory QuotesService() => _instance;
  QuotesService._internal();

  final List<int> _recentNormalIndices = [];
  final List<int> _recentToxicIndices = [];
  final int _maxHistoryLength = 4;

  // --- MOTİVASYON SÖZLERİ SÖZLÜĞÜ (STANDART) ---
  final Map<String, List<String>> _standardQuotes = {
    'tr': [
      "Hadi {name}! {profession} olmak için bugün harika bir fırsat, erteleme!",
      "Yorulabilirsin ama bırakamazsın {name}. Hedefin '{reason}' unutma!",
      "Gelecekteki kendin {name}, bugün döktüğün her damla ter için sana teşekkür edecek.",
      "Küçük adımlar, büyük hedeflere götürür. {profession} unvanı yakındır {name}!",
      "Her pomodoro, '{reason}' hedefine bir adım daha yaklaşmaktır {name}.",
      "Mazeretleri bir kenara bırak {name}. {profession} olmak disiplin gerektirir.",
      "Bugün gösterdiğin çaba {name}, yarınki başarının temel taşıdır."
    ],
    'en': [
      "Come on {name}! Today is a great opportunity to become a {profession}, don't delay!",
      "You can get tired, but you can't quit {name}. Remember your goal: '{reason}'!",
      "Your future self {name} will thank you for every drop of sweat you put in today.",
      "Small steps lead to big goals. The title of {profession} is close {name}!",
      "Each Pomodoro is one step closer to '{reason}' {name}.",
      "Put excuses aside {name}. Becoming a {profession} requires discipline.",
      "The effort you put in today {name} is the cornerstone of tomorrow's success."
    ]
  };

  // --- TOXIC/GERÇEKÇİ MOTİVASYON SÖZLERİ (PREMIUM) ---
  final Map<String, List<String>> _toxicQuotes = {
    'tr': [
      "Rakibin şu an 5. Pomodoro'yu bitiriyor {name}. Sen hala telefona mı bakıyorsun? {profession} olmak bu kadar ucuz değil!",
      "'{reason}' diyerek kendini kandırma {name}. Çalışmazsan o hedef sadece bir rüya olarak kalacak.",
      "Çalışmak zor geldiğinde {name}, hedeflerinden vazgeçtiğini o an hatırla. Seçim senin, ya şimdi çalış ya da hep izle!",
      "Eğer bugün de yatarsan {name}, {profession} olmayı sadece başkalarından dinlersin. Kalk ve başla!",
      "Bugün acı çekmek, yarın pişmanlık çekmekten çok daha iyidir {name}. Sosyal medyayı kapat ve otur!",
      "Hayallerin büyük {name} ama tembelliğin daha büyük. Hangisi kazanacak? {profession} olmak istiyorsan hakkını ver!",
      "Yarın başlarım diyenlerin hepsi bugün pişman {name}. '{reason}' hedefin bu kadar mı değersiz?"
    ],
    'en': [
      "Your rival is finishing their 5th Pomodoro right now {name}. Are you still looking at your phone? Becoming a {profession} isn't that cheap!",
      "Don't trick yourself saying '{reason}' {name}. If you don't work, that goal is just a dream.",
      "When studying feels hard {name}, remember that you are giving up on your goals at that moment. Work now or watch forever!",
      "If you idle today too {name}, you'll only listen to others becoming a {profession}. Get up and start!",
      "Suffering today is much better than suffering regret tomorrow {name}. Close social media and sit down!",
      "Your dreams are big {name} but your laziness is bigger. Which one wins? If you want to be a {profession}, earn it!",
      "Everyone who said 'I will start tomorrow' is full of regret today {name}. Is your goal '{reason}' really that worthless?"
    ]
  };

  String getRandomQuote(UserProfile profile, String languageCode) {
    final bool usePremiumQuotes = profile.isPremium;
    final String lang = _standardQuotes.containsKey(languageCode) ? languageCode : 'tr';
    
    final List<String> availableStandard = _standardQuotes[lang]!;
    final List<String> availableToxic = _toxicQuotes[lang]!;
    
    final Random random = Random();
    String rawQuote = '';
    
    if (usePremiumQuotes && availableToxic.isNotEmpty && random.nextBool()) {
      int index = _getUniqueRandomIndex(availableToxic.length, _recentToxicIndices);
      rawQuote = availableToxic[index];
    } else {
      int index = _getUniqueRandomIndex(availableStandard.length, _recentNormalIndices);
      rawQuote = availableStandard[index];
    }
    
    // İsim formatlaması (İlk harf büyük)
    final String rawName = profile.name.isNotEmpty ? profile.name : (lang == 'tr' ? 'Dostum' : 'Friend');
    final String name = rawName.substring(0, 1).toUpperCase() + rawName.substring(1);

    final String profession = profile.targetProfession.isNotEmpty 
        ? profile.targetProfession 
        : (lang == 'tr' ? 'Hedefine ulaşmak' : 'Success');
        
    final String reason = profile.studyReason.isNotEmpty 
        ? profile.studyReason 
        : (lang == 'tr' ? 'Geleceğini inşa etmek' : 'Build your future');
        
    return rawQuote
        .replaceAll('{name}', name)
        .replaceAll('{profession}', profession)
        .replaceAll('{reason}', reason);
  }

  int _getUniqueRandomIndex(int maxLength, List<int> history) {
    if (maxLength <= 1) return 0;
    
    final Random random = Random();
    int newIndex;
    int attempts = 0;
    
    do {
      newIndex = random.nextInt(maxLength);
      attempts++;
    } while (history.contains(newIndex) && attempts < 10);
    
    history.add(newIndex);
    if (history.length > _maxHistoryLength) {
      history.removeAt(0);
    }
    
    return newIndex;
  }
}
