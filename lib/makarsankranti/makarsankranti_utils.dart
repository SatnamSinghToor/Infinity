/// Utility functions for the MakarSankranti festival storefront.

/// Format price in Indian rupees.
String makarsankrantiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for MakarSankranti
enum MakarSankrantiVoiceState { listening, notListening }

// Calendar event types for MakarSankranti
enum MakarSankrantiCalendarEvent { main, colors, pichkaris, sweets, gifting, music }