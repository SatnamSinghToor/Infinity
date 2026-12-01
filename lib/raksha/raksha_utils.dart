/// Utility functions for the Raksha Bandhan festival storefront.

/// Format price in Indian rupees.
String rakshaRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Raksha Bandhan
enum RakshaVoiceState { listening, notListening }

// Calendar event types for Raksha Bandhan
enum RakshaCalendarEvent { main, rakhis, gifts, sweets, thali, kids }