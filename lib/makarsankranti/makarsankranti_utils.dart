
String makarsankrantiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum MakarSankrantiVoiceState { listening, notListening }

enum MakarSankrantiCalendarEvent { main, colors, pichkaris, sweets, gifting, music }