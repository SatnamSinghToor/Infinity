
String eidRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum EidVoiceState { listening, notListening }

enum EidCalendarEvent { main, apparel, sweets, gifting, decor, prayer }