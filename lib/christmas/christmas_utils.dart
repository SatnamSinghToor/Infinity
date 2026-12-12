
String christmasRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum ChristmasVoiceState { listening, notListening }

enum ChristmasCalendarEvent { main, decor, gifts, sweets, apparel, tree }