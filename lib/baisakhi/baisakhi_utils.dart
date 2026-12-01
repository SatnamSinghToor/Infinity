/// Utility functions for the Baisakhi festival storefront.

/// Format price in Indian rupees.
String baisakhiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Baisakhi
enum BaisakhiVoiceState { listening, notListening }

// Calendar event types for Baisakhi
enum BaisakhiCalendarEvent { main, colors, pichkaris, sweets, gifting, music }