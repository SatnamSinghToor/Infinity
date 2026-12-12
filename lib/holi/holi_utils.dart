
String holiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum HoliVoiceState { listening, notListening }

enum HoliCalendarEvent { main, colors, pichkaris, sweets, gifting, music }