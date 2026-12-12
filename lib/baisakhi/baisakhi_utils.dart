
String baisakhiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum BaisakhiVoiceState { listening, notListening }

enum BaisakhiCalendarEvent { main, colors, pichkaris, sweets, gifting, music }