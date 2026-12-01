/// Utility functions for the Holi festival storefront.

/// Format price in Indian rupees.
String holiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Holi
enum HoliVoiceState { listening, notListening }

// Calendar event types for Holi
enum HoliCalendarEvent { main, colors, pichkaris, sweets, gifting, music }