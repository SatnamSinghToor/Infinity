/// Utility functions for the Navratri festival storefront.

/// Format price in Indian rupees.
String navratriRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Navratri
enum NavratriVoiceState { listening, notListening }

// Calendar event types for Navratri
enum NavratriCalendarEvent { main, garba, dandiya, decor, sweets, gifting }