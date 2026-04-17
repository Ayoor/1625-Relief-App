import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:relief_app/model/userData.dart';
import 'package:relief_app/services/firebase_auth.dart';
import 'package:relief_app/viewmodel/systemViewModel.dart';
import 'package:toastification/toastification.dart';
import 'package:tuple/tuple.dart';

import '../constants/constants.dart';
import '../model/shiftData.dart';
import '../model/shifts.dart';
import '../model/timesheetModel.dart';
import '../utils/dateformat.dart';
import '../utils/location.dart';
import '../view/editAccountDetails.dart';
import 'authentication.dart';

class AppProvider extends ChangeNotifier {
  DateTime _today = DateTime.now();
  Map<String, Shifts> newShift = {};
  List<List<Shifts>> allShifts = [];

  // List<Shifts> _addedShifts = [];
  List<Shifts> shifts = [];

  DateTime get today => _today;
  final List<Shifts> _scheduledShifts = ShiftsData().scheduledShifts;

  final List<Shifts> _cancelledShifts = ShiftsData().cancelledShifts;

  List<Shifts> get cancelledShifts => _cancelledShifts;

  List<Shifts> _completedShifts = ShiftsData().completedShifts;

  List<Shifts> get completedShifts => _completedShifts;

  final String _status = "Scheduled";

  String get status => _status;

  List<Shifts> get scheduledShifts => _scheduledShifts;

  double get SGHShiftHrs => _SGHShiftHrs;

  double get woodleazeShiftHrs => _woodleazeShiftHrs;

  double get SGHShiftIncome => _SGHShiftIncome;

  double get woodleazeShiftIncome => _woodleazeShiftIncome;
  final Authentication auth = Authentication();
  final SystemViewModel systemVM = SystemViewModel();

  void removeShift(int index, BuildContext context) {
    shifts.removeAt(index);
    systemVM.showMessage(
        context: context,
        message: "Shift Removed",
        type: ToastificationType.info,
        icon: Icons.info);
    notifyListeners();
  }

  void get clearSavedShifts => _clearSavedShifts();

  //clear shifts from provider when user logs out to prevent data leak between accounts
  void _clearSavedShifts() {
    completedShifts.clear();
    _scheduledShifts.clear();
    _cancelledShifts.clear();
  }

  // }

  // Future<void> getFCMToken() async {
  //   final email =
  //       await userEmail(); // Assuming you have a method to get the logged-in user's email
  //   FirebaseMessaging messaging = FirebaseMessaging.instance;
  //   String? token = await messaging.getToken(); // Get the FCM token
  //
  //   if (token != null) {
  //     print("FCM Token: $token");
  //
  //     // Reference to the user's FCM tokens in Firebase
  //     final dbRef =
  //         FirebaseDatabase.instance.ref().child("Users/$email/FcmTokens");
  //
  //     // Fetch the existing tokens (if any)
  //     final snapshot = await dbRef.get();
  //
  //     List<String> tokens = [];
  //
  //     if (snapshot.exists) {
  //       // Convert the snapshot value into a List<String>
  //       tokens = List<String>.from(snapshot.value as List);
  //     }
  //
  //     // Add the new token to the list (if it's not already there)
  //     if (!tokens.contains(token)) {
  //       tokens.add(token); // Add the new token to the list
  //     }
  //
  //     // Update the FCM tokens list in the database
  //     await dbRef.set(tokens); // Store the updated list of tokens
  //   }

// function to add new shift

  //calculate shift duration in hours and round to 2 decimal places
  double getDuration(DateTime start, DateTime end) {
    // Calculate the duration in hours by dividing the total minutes by 60
    double duration = end.difference(start).inMinutes / 60.0;
    return double.parse(
        duration.toStringAsFixed(2)); // Round to 2 decimal places
  }

//shifts are being duplicated in the loop
//   Future fetchShifts(BuildContext context) async {
//     _completedShifts.clear();
//     _scheduledShifts.clear();
//     _cancelledShifts.clear();
//     String email = await auth.userEmail;
//     final DatabaseReference dbRef = FirebaseDatabase.instance.ref();
//
//     try {
//       final DataSnapshot snapshot =
//           await dbRef.child('Users/$email/Shifts').get();
//
//       if (snapshot.exists) {
//         // Check if the value is a Map
//         if (snapshot.value is Map<dynamic, dynamic>) {
//           final Map<dynamic, dynamic> dateMap =
//               snapshot.value as Map<dynamic, dynamic>;
//           dateMap.forEach((dateKey, shiftData) {
//             if (shiftData['status'] == 'Scheduled') {
//               try {
//                 Shifts shift = Shifts(
//                   startTime: DateTime.parse(shiftData['startTime']),
//                   endTime: DateTime.parse(shiftData['endTime']),
//                   location: shiftData['location'],
//                   shiftType: shiftData['shiftType'],
//                   rate: shiftData['rate'].toDouble(),
//                   durationText: shiftData['durationText'],
//                   status: shiftData['status'],
//                   dateofAction: shiftData['dateofAction'],
//                   duration: shiftData['duration'].toDouble(),
//                 );
//                 _scheduledShifts.add(shift);
//               } catch (e) {
//                 systemVM.showMessage(
//                     context: context,
//                     message: "Error parsing shift data for date $dateKey",
//                     type: ToastificationType.error,
//                     icon: Icons.cancel);
//               }
//             }
//
//             if (shiftData['status'] == 'Cancelled') {
//               try {
//                 Shifts shift = Shifts(
//                   startTime: DateTime.parse(shiftData['startTime']),
//                   endTime: DateTime.parse(shiftData['endTime']),
//                   location: shiftData['location'],
//                   shiftType: shiftData['shiftType'],
//                   rate: shiftData['rate'].toDouble(),
//                   durationText: shiftData['durationText'],
//                   status: shiftData['status'],
//                   dateofAction: shiftData['dateofAction'],
//                   duration: shiftData['duration'].toDouble(),
//                 );
//                 _cancelledShifts.add(shift);
//               } catch (e) {
//                 systemVM.showMessage(
//                     context: context,
//                     message: "Error parsing shift data for date $dateKey",
//                     type: ToastificationType.error,
//                     icon: Icons.cancel);
//               }
//             }
//
//             if (shiftData['status'] == 'Completed') {
//               try {
//                 Shifts shift = Shifts(
//                   startTime: DateTime.parse(shiftData['startTime']),
//                   endTime: DateTime.parse(shiftData['endTime']),
//                   location: shiftData['location'],
//                   shiftType: shiftData['shiftType'],
//                   rate: shiftData['rate'].toDouble(),
//                   durationText: shiftData['durationText'],
//                   status: shiftData['status'],
//                   dateofAction: shiftData['dateofAction'],
//                   duration: shiftData['duration'].toDouble(),
//                 );
//                 _completedShifts.add(shift);
//               } catch (e) {
//                 systemVM.showMessage(
//                     context: context,
//                     message: "Error parsing shift data for date $dateKey",
//                     type: ToastificationType.error,
//                     icon: Icons.cancel);
//               }
//             }
//           });
//
//           _scheduledShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
//           _cancelledShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
//           _completedShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
//           _completedShifts = _completedShifts.reversed.toList();
//
//           notifyListeners();
//         } else {
//           systemVM.showMessage(
//               context: context,
//               message: "Something failed, please try again later",
//               type: ToastificationType.error,
//               icon: Icons.cancel);
//         }
//
//         notifyListeners();
//       } else {
//         return [];
//       }
//     } catch (e) {
//       if (context.mounted) {
//         systemVM.showMessage(
//           context: context,
//           message: "An error occurred retrieving shifts",
//           type: ToastificationType.error,
//           icon: Icons.clear,
//         );
//       }
//       systemVM.showMessage(
//         context: context,
//         message: "An error occurred retrieving shifts",
//         type: ToastificationType.error,
//         icon: Icons.clear,
//       );
//
//       notifyListeners();
//       return [];
//     }
//   }

  double _CEHShiftHrs = 0;
  double _CEHShiftIncome = 0;

  double get CEHShiftHrs => _CEHShiftHrs;
  double _SGHShiftHrs = 0;
  double _SGHShiftIncome = 0;
  double _woodleazeShiftHrs = 0;
  double _woodleazeShiftIncome = 0;
  double _allocatedIncome = 0;

  double get allocatedIncome => _allocatedIncome;
  String _allocatedIncomeText = "";

  double get CEHShiftIncome => _CEHShiftIncome;

  DateTime convertToDateTime(String date) {
    DateFormat format = DateFormat("dd/MM/yyyy h:mm a");
    return format.parse(date);
  }

  //schedule shift reminder notification

  //monthly timesheet reminder notification

  // void scheduleMonthlyTimeSheetNotification() async {
  //   String timeSheetTemplateID = "aa162c41-24a4-4c56-b79b-c0a21449814f";
  //   String email = await auth.userEmail;
  //   final DatabaseReference dbRef =
  //       FirebaseDatabase.instance.ref("Users/$email/Last Login");
  //   final DateTime now = DateTime.now();
  //   final DateTime? lastLogin = await getLastLogin(dbRef);
  //
  //   // If user has already logged in this month, do nothing
  //   if (lastLogin != null &&
  //       lastLogin.year == now.year &&
  //       lastLogin.month == now.month) {
  //     await updateLastLogin(dbRef, now); // Just update login date
  //     return;
  //   }
  //
  //   // Try to get the external user ID (set during login)
  //   String? userId = await OneSignal.User.getExternalId();
  //
  //   if (userId == null) {
  //     print("Error: No valid OneSignal user ID found.");
  //     return;
  //   }
  //
  //   // Find the correct notification date
  //   DateTime notificationDate =
  //       DateTime(now.year, now.month + 1, 10, 10, 0); // Next 10th at 10 AM
  //   if (notificationDate.weekday == DateTime.saturday) {
  //     notificationDate =
  //         notificationDate.subtract(Duration(days: 1)); // Move to 9th
  //   } else if (notificationDate.weekday == DateTime.sunday) {
  //     notificationDate =
  //         notificationDate.subtract(Duration(days: 2)); // Move to 8th
  //   }
  //
  //   // Schedule notification
  //   await scheduleNotification(
  //       userId: userId,
  //       templateId: timeSheetTemplateID,
  //       scheduledTime: notificationDate);
  //
  //   // Update last login in database
  //   await updateLastLogin(dbRef, now);
  // }

  Future<void> updateLastLogin(
      DatabaseReference dbRef, DateTime loginTime) async {
    await dbRef.set(loginTime.toIso8601String());
  }

// Function to add new shift and save it to Firebase Realtime Database// For date formatting

  late List<bool> _isCheckedList;
  String _notificationID = "";

  String get notificationID => _notificationID;

  String _shiftCompleteNotificationID = "";

  String get shiftCompleteNotificationID => _shiftCompleteNotificationID;

  List<bool> get isCheckedList => _isCheckedList;

  LocationIncomeHistory SGH = LocationIncomeHistory();
  LocationIncomeHistory CEH = LocationIncomeHistory();
  LocationIncomeHistory WL = LocationIncomeHistory();

  void shiftHistory(BuildContext context) {
    final locationMap = {
      "St. George's House": SGH,
      "Charles England House": CEH,
      "Woodleaze": WL,
    };
    if (_completedShifts.isNotEmpty) {
      _completedShifts = _completedShifts.reversed.toList();

      // Only process shifts for the current year
      if (_completedShifts.last.startTime.year == DateTime.now().year) {
        // Map each location to its respective class

        // Reinitialize values to avoid duplication
        for (final location in locationMap.values) {
          location.reInitialiseMonthlyValues();
        }

        // Accumulate monthly values
        for (Shifts cs in _completedShifts.toList()) {
          final monthIndex = cs.startTime.month; // 1 for Jan, 2 for Feb, etc.

          // Update the corresponding month dynamically
          if (locationMap.containsKey(cs.location)) {
            final LocationIncomeHistory locationClass =
                locationMap[cs.location]!;
            locationClass.accumulateMonthlyValue(
                monthIndex, cs.duration * cs.rate);
          }
        }
      } else {
        // Reinitialize values to avoid duplication
        for (final location in locationMap.values) {
          location.reInitialiseMonthlyValues();
        }
      }
    } else {
      // Reinitialize values to avoid duplication
      for (final location in locationMap.values) {
        location.reInitialiseMonthlyValues();
      }
    }

    notifyListeners();
  }

  List<Shifts> _filteredShifts = [];

  List<Shifts> get filteredShifts => _filteredShifts;
  final List<List<dynamic>> _exportData = [];

  List<List<dynamic>> get exportData => _exportData;
  bool _showTable = false;

  bool get showTable => _showTable;
  List<TimeSheetModel> _timeSheetData = [];

  // New Timesheet format in excel
  void generateTimeSheet(
      DateTime start, DateTime end, String name, BuildContext context) {
    int payRate;
    String ShiftRange, project = "", shiftType, shiftStart, shiftEnd;
//check if user has completed shift within specified period
    if (_completedShifts.isNotEmpty) {
      _filteredShifts = _completedShifts
          .where((shift) =>
              shift.startTime.isAfter(start.subtract(Duration(days: 1))) &&
              shift.startTime.isBefore(end.add(Duration(days: 1))) &&
              shift.location == project)
          .toList();
    } else {
      systemVM.showMessage(
          context: context,
          message: "No shifts in timeframe",
          type: ToastificationType.error,
          icon: Icons.cancel_rounded);
      _showTable = false;
      notifyListeners();
      return;
    }
    if (_filteredShifts.isEmpty) {
      systemVM.showMessage(
          context: context,
          message: "No shifts in timeframe",
          type: ToastificationType.error,
          icon: Icons.cancel_rounded);
      _showTable = false;
      notifyListeners();
      return;
    } else {
      for (Shifts completedShift in _filteredShifts) {}
    }
  }
  // void generateTimeSheet(
  //     DateTime start, DateTime end, String location, BuildContext context) {
  //   _filteredShifts.clear();
  //   _exportData.clear();
  //   _totalHours = 0;
  //   if (_completedShifts.isNotEmpty) {
  //     _filteredShifts = _completedShifts
  //         .where((shift) =>
  //             shift.startTime.isAfter(start.subtract(Duration(days: 1))) &&
  //             shift.startTime.isBefore(end.add(Duration(days: 1))) &&
  //             shift.location == location)
  //         .toList();
  //   } else {
  //     systemVM.showMessage(
  //         context: context,
  //         message: "No shifts in timeframe",
  //         type: ToastificationType.error,
  //         icon: Icons.cancel_rounded);
  //     _showTable = false;
  //     notifyListeners();
  //     return;
  //   }
  //   if (_filteredShifts.isEmpty) {
  //     systemVM.showMessage(
  //         context: context,
  //         message: "No shifts in timeframe",
  //         type: ToastificationType.error,
  //         icon: Icons.cancel_rounded);
  //     _showTable = false;
  //     notifyListeners();
  //     return;
  //   } else {
  //
  //     for (Shifts completedShift in _filteredShifts) {
  //       exportData.add([
  //         ReadableDate(dateTime: completedShift.startTime).date(),
  //         ReadableDate(dateTime: completedShift.startTime).time(),
  //         "",
  //         ReadableDate(dateTime: completedShift.endTime).time(),
  //         completedShift.duration,
  //       ]);
  //       _totalHours += completedShift.duration;
  //     }
  //     if (_filteredShifts.length < 15) {
  //       for (int i = 0; i < 15 - _filteredShifts.length; i++) {
  //         exportData.add([
  //           "\n",
  //           "\n",
  //           "\n",
  //           "\n",
  //           "\n",
  //         ]);
  //       }
  //     }
  //   }
  //   _showTable = true;
  //   notifyListeners();
  // }

  int get monthCompletedShifts => _monthCompletedShifts;
  int _monthCompletedShifts = 0;
  int _monthAlocatedShifts = 0;
  int _monthCancelledShifts = 0;
  final int _balanceShifts = 0;
  double _totalIncomeforTheMonth = 0;
  List<Shifts> _monthlycompletedShifts = [];
  List<Shifts> _monthlycancelledShifts = [];

  List<Shifts> get monthlycancelledShifts => _monthlycancelledShifts;
  List<Shifts> _monthlyScheduledShifts = [];

  List<Shifts> get monthlycompletedShifts => _monthlycompletedShifts;
  double _compJan = 0,
      _compFeb = 0,
      _compMar = 0,
      _compMay = 0,
      _compApr = 0,
      _compJun = 0,
      _compJul = 0,
      _compAug = 0,
      _compSep = 0,
      _compOct = 0,
      _compNov = 0,
      _compDec = 0;

  double get compJan => _compJan;

  bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  // }
  double _totalHours = 0;

  double get totalHours => _totalHours;

  int get monthAlocatedShifts => _monthAlocatedShifts;

  int get monthCancelledShifts => _monthCancelledShifts;

  int get balanceShifts => _balanceShifts;

  double get totalIncomeforTheMonth => _totalIncomeforTheMonth;

  List<Shifts> get monthlyScheduledShifts => _monthlyScheduledShifts;

  get compFeb => _compFeb;

  get compMar => _compMar;

  get compMay => _compMay;

  get compApr => _compApr;

  get compJun => _compJun;

  get compJul => _compJul;

  get compAug => _compAug;

  get compSep => _compSep;

  get compOct => _compOct;

  get compNov => _compNov;

  get compDec => _compDec;

  String get allocatedIncomeText => _allocatedIncomeText;
} // end of provider class
