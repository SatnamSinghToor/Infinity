
String navratriRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum NavratriVoiceState { listening, notListening }

enum NavratriCalendarEvent { main, garba, dandiya, decor, sweets, gifting }