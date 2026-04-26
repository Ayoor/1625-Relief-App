import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';

import '../constants/constants.dart';

class SystemViewModel extends ChangeNotifier {
  void _showMessage(
      {required BuildContext context,
      required String message,
      required ToastificationType type,
      required IconData icon}) {
    toastification.show(
      context: context,
      description: Text(
        message,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      alignment: Alignment.topCenter,
      type: type,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      icon: Icon(
        icon,
        color: Colors.white,
      ),
      style: ToastificationStyle.fillColored,
      autoCloseDuration: const Duration(seconds: 20),
      showProgressBar: false,
      dragToClose: true,
    );
  }

//format Date into Preferred format
  String dateFormater(DateTime? datetime) {
    if (datetime != null) {
      // Define the date format
      String formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(datetime);
      return formattedDate;
    } else {
      return "Choose";
    }
  }

  get cancelNotification => cancelNotification;
  String _notificationID = "";
  String _shiftCompleteNotificationID = "";

  //cancel shift notification
  Future<void> _cancelNotification(String notificationId) async {
    final Uri url = Uri.parse(
        "https://onesignal.com/api/v1/notifications/$notificationId?app_id=${Constants.oneSignalAppId}");

    final Map<String, String> headers = {
      "Content-Type": "application/json",
      "Authorization": "Basic ${Constants.oneSignalRestApiKey}",
    };

    try {
      final response = await http.delete(url, headers: headers);

      if (response.statusCode == 200) {
        print("✅ Notification canceled successfully");
      } else {
        print("❌ Failed to cancel notification: ${response.body}");
      }
    } catch (e) {
      print("❌ Error canceling notification: $e");
    }
  }

  Future<void> scheduleNotification({
    required String userId,
    required String templateId, // Add the template ID here
    required DateTime scheduledTime,
    String? notificationType,
  }) async {
    // change to actual time

    // Convert time to UTC format required by OneSignal
    String scheduledTimeUtc = scheduledTime.toUtc().toIso8601String();

    // Headers
    Map<String, String> headers = {
      "Content-Type": "application/json; charset=UTF-8",
      "Authorization": "Basic ${Constants.oneSignalRestApiKey}",
    };

    // Request Body
    Map<String, dynamic> body = {
      "app_id": Constants.oneSignalAppId,
      "include_external_user_ids": [userId],
      "template_id": templateId,
      "send_after": scheduledTimeUtc,
    };

    try {
      // Send the request
      final response = await http.post(
        Uri.parse(Constants.oneSignalUrl),
        headers: headers,
        body: jsonEncode(body),
      );

      // Check response
      if (response.statusCode == 200) {
        print("✅ Notification scheduled successfully: ${response.body}");
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        String notificationId = responseData['id']; // Extract notification ID
        if (notificationType == "Pre") {
          _notificationID = notificationId;
        }
        if (notificationType == "Post") {
          _shiftCompleteNotificationID = notificationId;
        }
      } else {
        print("❌ Failed to schedule notification: ${response.body}");
      }
    } catch (e) {
      print("❌ Error scheduling notification: $e");
    }
  }

//check if dark mode is enabled
  bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  Future<DateTime?> getLastLogin(DatabaseReference dbRef) async {
    final snapshot = await dbRef.get();
    if (snapshot.exists) {
      return DateTime.parse(snapshot.value.toString());
    }
    return null;
  }

  get showMessage => _showMessage;
}
