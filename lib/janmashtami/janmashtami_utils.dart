/// Utility functions for the Janmashtami festival storefront.

/// Format price in Indian rupees.
String janmashtamiRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Janmashtami
enum JanmashtamiVoiceState { listening, notListening }

// Calendar event types for Janmashtami
enum JanmashtamiCalendarEvent { main, idols, decor, prasad, apparel, dahihandi }