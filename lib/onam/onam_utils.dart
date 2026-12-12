
String onamRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum OnamVoiceState { listening, notListening }

enum OnamCalendarEvent { main, colors, pichkaris, sweets, gifting, music }