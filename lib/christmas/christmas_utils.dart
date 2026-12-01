/// Utility functions for the Christmas festival storefront.

/// Format price in Indian rupees.
String christmasRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Christmas
enum ChristmasVoiceState { listening, notListening }

// Calendar event types for Christmas
enum ChristmasCalendarEvent { main, decor, gifts, sweets, apparel, tree }