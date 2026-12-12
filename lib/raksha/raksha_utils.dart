
String rakshaRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

enum RakshaVoiceState { listening, notListening }

enum RakshaCalendarEvent { main, rakhis, gifts, sweets, thali, kids }