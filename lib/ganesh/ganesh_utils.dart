/// Utility functions for the Ganesh Chaturthi festival storefront.

/// Format price in Indian rupees.
String ganeshRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Ganesh Chaturthi
enum GaneshVoiceState { listening, notListening }

// Calendar event types for Ganesh Chaturthi
enum GaneshCalendarEvent { main, idols, decor, prasad, pujaitems, gifting }