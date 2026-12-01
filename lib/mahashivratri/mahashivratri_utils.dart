/// Utility functions for the MahaShivratri festival storefront.

/// Format price in Indian rupees.
String mahashivratriRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for MahaShivratri
enum MahaShivratriVoiceState { listening, notListening }

// Calendar event types for MahaShivratri
enum MahaShivratriCalendarEvent { main, colors, pichkaris, sweets, gifting, music }