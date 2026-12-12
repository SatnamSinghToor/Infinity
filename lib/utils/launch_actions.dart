import 'package:url_launcher/url_launcher.dart';

class LaunchActions {
  const LaunchActions._();

  static Future<bool> call(String phone) async {
    final digits = phone.trim();
    if (digits.isEmpty) return false;
    return launchUrl(Uri(scheme: 'tel', path: digits));
  }

  static Future<bool> directions(double lat, double lng) {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$lat,$lng',
      'travelmode': 'driving',
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
