import 'package:hive/hive.dart';

class ApiConstants {
  // Base URL without the school code part
  static const String _baseBaseUrl =
      "https://paceeducation.com/website/transport/";

  // Method to get the current school code dynamically from Hive
  static Future<String> getSchoolCode() async {
    var box = await Hive.openBox('settingsBox');
    String? schoolCode =
        box.get('schoolCode'); // Retrieve the selected school code
    return schoolCode ??
        'defaultSchool'; // Provide a default school if none selected
  }

  // Base URL with dynamic school code
  static Future<String> getBaseUrl() async {
    String schoolCode = await getSchoolCode();
    return "$_baseBaseUrl$schoolCode/";
  }

  // API Endpoints with dynamic school code
  static Future<String> getBusesUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=tripInit&IMEI=";
  }

  static Future<String> getStudentsUrl(String tripId) async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=getStudents&TRIP_ID=$tripId";
  }

  static Future<String> getLoginUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=login";
  }

  static Future<String> getStudAttUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=studAtt";
  }

  static Future<String> getStartTripUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=startTrip";
  }

  static Future<String> getEndTripUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=endTrip";
  }

  static Future<String> getTripStatusUrl(String tripId) async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=getTripStatus&TRIP_ID=$tripId";
  }

  static Future<String> getBusLocationUrl(String busId) async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=getBusLocation&BUS_ID=$busId";
  }

  static Future<String> getUpdateLocationUrl() async {
    String baseUrl = await getBaseUrl();
    return "${baseUrl}index.php?page=updateLocation";
  }
}
