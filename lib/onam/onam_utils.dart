/// Utility functions for the Onam festival storefront.

/// Format price in Indian rupees.
String onamRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Onam
enum OnamVoiceState { listening, notListening }

// Calendar event types for Onam
enum OnamCalendarEvent { main, colors, pichkaris, sweets, gifting, music }