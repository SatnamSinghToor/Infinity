
String mahashivratriRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum MahaShivratriVoiceState { listening, notListening }

enum MahaShivratriCalendarEvent { main, colors, pichkaris, sweets, gifting, music }