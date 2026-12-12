
String ganeshRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum GaneshVoiceState { listening, notListening }

enum GaneshCalendarEvent { main, idols, decor, prasad, pujaitems, gifting }