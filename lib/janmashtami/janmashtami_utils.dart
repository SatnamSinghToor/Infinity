
String janmashtamiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum JanmashtamiVoiceState { listening, notListening }

enum JanmashtamiCalendarEvent { main, idols, decor, prasad, apparel, dahihandi }