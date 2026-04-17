import 'package:intl/intl.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:relief_app/model/shifts.dart';
import 'package:relief_app/view/systemData.dart';
import 'package:relief_app/viewmodel/authentication.dart';
import 'package:relief_app/viewmodel/systemViewModel.dart';
import 'package:relief_app/viewmodel/userViewModel.dart';
import 'package:toastification/toastification.dart';
import 'package:tuple/tuple.dart';

import '../constants/constants.dart';
import '../model/shiftStatusModel.dart';

class ShiftViewModel extends ChangeNotifier {
  final SystemViewModel systemViewModel = SystemViewModel();

  final UserViewModel userViewModel = UserViewModel();
  final Authentication auth = Authentication();
  ShiftStatusModel shiftStatusModel = ShiftStatusModel(
    [],
    [],
    [],
    [],
  );
  // Getters to access model data from the UI
  List<Shifts> get _shifts => shiftStatusModel.shifts;
  List<Shifts> get _completedShifts => shiftStatusModel.completedShifts;
  List<Shifts> get _scheduledShifts => shiftStatusModel.scheduledShifts;
  List<Shifts> get _cancelledShifts => shiftStatusModel.cancelledShifts;
  String _notificationID = "";
  String _shiftCompleteNotificationID = "";
  SystemData systemData = SystemData();
  bool get isLoading => systemData.isLoading;
  List<bool> _isCheckedList = [];

//  ********* remove shift *********

  void removeShift(int index, BuildContext context) {
    _shifts.removeAt(index);
    systemViewModel.showMessage(
      context: context,
      message: "Shift Removed",
      type: ToastificationType.info,
      icon: Icons.info,
    );
    notifyListeners();
  }

//***************************
//  ********* add new shift ******
// ***************************
  void addShift(
      DateTime start, DateTime end, String location, BuildContext context) {
    fetchShifts(context);

    // Check if there's already a shift with the same start time
    bool isDuplicate = false;

    if (_shifts.any((shift) =>
        (start.isBefore(shift.endTime) && end.isAfter(shift.startTime)))) {
      isDuplicate = true;
    }

    if (isDuplicate) {
      // If duplicate, show a toast notification
      systemViewModel.showMessage(
          context: context,
          message: "A shift already exists in timeframe",
          type: ToastificationType.warning,
          icon: Icons.warning);
    } else {
      // If not a duplicate, add the shift
      _shifts.add(Shifts(
        startTime: start,
        endTime: end,
        location: location,
        shiftType: getShiftTypeAndRate(start, location).item1,
        rate: getShiftTypeAndRate(start, location).item2,
        durationText: shiftDurationText(context, start, end),
        duration: getDuration(start, end),
        // status: status,
        dateofAction: systemViewModel.dateFormater(DateTime.now()),
      ));
      notifyListeners();

      systemViewModel.showMessage(
          context: context,
          message: "New shift added",
          type: ToastificationType.info,
          icon: Icons.info_outline);
    }
  }

  //get time duration of shift from start to end of the shift
  double getDuration(DateTime start, DateTime end) {
    // Calculate the duration in hours by dividing the total minutes by 60
    double duration = end.difference(start).inMinutes / 60.0;
    return double.parse(
        duration.toStringAsFixed(2)); // Round to 2 decimal places
  }

  // retrieve shifts from database
  Future fetchShifts(BuildContext context) async {
    _completedShifts.clear();
    _scheduledShifts.clear();
    _cancelledShifts.clear();
    String email = await auth.userEmail;
    final DatabaseReference dbRef = FirebaseDatabase.instance.ref();

    try {
      final DataSnapshot snapshot =
          await dbRef.child('Users/$email/Shifts').get();

      if (snapshot.exists) {
        // Check if the value is a Map
        if (snapshot.value is Map<dynamic, dynamic>) {
          final Map<dynamic, dynamic> dateMap =
              snapshot.value as Map<dynamic, dynamic>;
          dateMap.forEach((dateKey, shiftData) {
            if (shiftData['status'] == 'Scheduled') {
              try {
                Shifts shift = Shifts(
                  startTime: DateTime.parse(shiftData['startTime']),
                  endTime: DateTime.parse(shiftData['endTime']),
                  location: shiftData['location'],
                  shiftType: shiftData['shiftType'],
                  rate: shiftData['rate'].toDouble(),
                  durationText: shiftData['durationText'],
                  status: shiftData['status'],
                  dateofAction: shiftData['dateofAction'],
                  duration: shiftData['duration'].toDouble(),
                );
                _scheduledShifts.add(shift);
              } catch (e) {
                systemViewModel.showMessage(
                    context: context,
                    message: "Error parsing shift data for date $dateKey",
                    type: ToastificationType.error,
                    icon: Icons.cancel);
              }
            }

            if (shiftData['status'] == 'Cancelled') {
              try {
                Shifts shift = Shifts(
                  startTime: DateTime.parse(shiftData['startTime']),
                  endTime: DateTime.parse(shiftData['endTime']),
                  location: shiftData['location'],
                  shiftType: shiftData['shiftType'],
                  rate: shiftData['rate'].toDouble(),
                  durationText: shiftData['durationText'],
                  status: shiftData['status'],
                  dateofAction: shiftData['dateofAction'],
                  duration: shiftData['duration'].toDouble(),
                );
                _cancelledShifts.add(shift);
              } catch (e) {
                systemViewModel.showMessage(
                    context: context,
                    message: "Error parsing shift data for date $dateKey",
                    type: ToastificationType.error,
                    icon: Icons.cancel);
              }
            }

            if (shiftData['status'] == 'Completed') {
              try {
                Shifts shift = Shifts(
                  startTime: DateTime.parse(shiftData['startTime']),
                  endTime: DateTime.parse(shiftData['endTime']),
                  location: shiftData['location'],
                  shiftType: shiftData['shiftType'],
                  rate: shiftData['rate'].toDouble(),
                  durationText: shiftData['durationText'],
                  status: shiftData['status'],
                  dateofAction: shiftData['dateofAction'],
                  duration: shiftData['duration'].toDouble(),
                );
                _completedShifts.add(shift);
              } catch (e) {
                systemViewModel.showMessage(
                    context: context,
                    message: "Error parsing shift data for date $dateKey",
                    type: ToastificationType.error,
                    icon: Icons.cancel);
              }
            }
          });

          _scheduledShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
          _cancelledShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
          _completedShifts.sort((a, b) => a.startTime.compareTo(b.startTime));
          shiftStatusModel.completedShifts =
              shiftStatusModel.completedShifts.reversed.toList();

          notifyListeners();
        } else {
          systemViewModel.showMessage(
              context: context,
              message: "Something failed, please try again later",
              type: ToastificationType.error,
              icon: Icons.cancel);
        }

        notifyListeners();
      } else {
        return [];
      }
    } catch (e) {
      if (context.mounted) {
        systemViewModel.showMessage(
          context: context,
          message: "An error occurred retrieving shifts",
          type: ToastificationType.error,
          icon: Icons.clear,
        );
      }
      systemViewModel.showMessage(
        context: context,
        message: "An error occurred retrieving shifts",
        type: ToastificationType.error,
        icon: Icons.clear,
      );

      notifyListeners();
      return [];
    }
  }

//get shift type and the rate of that shift type
  Tuple2<String, double> getShiftTypeAndRate(
      DateTime startTime, String location) {
    // DateTime startTime = DateTime.parse(start);
    if (startTime.hour < 12) {
      return Tuple2("Early Shift", 12.60);
    } else if (startTime.hour < 21) {
      return Tuple2("Late Shift", 12.60);
    } else {
      if (location == "Charles England House") {
        return Tuple2("Sleep in Shift", 12.60);
      }
      return Tuple2("Wake in Shift", 12.90);
    }
  }

  // shift duration in text
  dynamic shiftDurationText(
      BuildContext context, DateTime start, DateTime end) {
    Duration duration = end.difference(start);
    if ((duration.inHours > 16)) {
      systemViewModel.showMessage(
          context: context,
          message: "Shift cannot be more than 16 hrs in a day",
          type: ToastificationType.warning,
          icon: Icons.cancel);
      return;
    }
    if (duration.inMinutes.remainder(60) == 0) {
      return "${duration.inHours} hours";
    }
    if (duration.inMinutes.remainder(60) == 1) {
      return "${duration.inHours} hours, ${duration.inMinutes.remainder(60)} minute";
    }
    return "${duration.inHours} hours, ${duration.inMinutes.remainder(60)} minutes";
  }

// function to update shift status to cancelled, completed, deleted or revert cancellation
  Future<void> updateShiftStatus(int index, String key, BuildContext context,
      {String startDate = "",
      String updateShiftTo = "",
      String endTime = ""}) async {
    String email = await auth.userEmail;
    if (email.isEmpty) {
      print("Error: No valid email found.");
      return;
    }

    String? userId = await OneSignal.User.getExternalId();
    if (userId == null) {
      print("Error: No valid OneSignal user ID found.");
      return;
    }

    try {
      final DatabaseReference dbRef =
          FirebaseDatabase.instance.ref().child("Users/$email/Shifts/$key");

      // Retrieve notification IDs
      final snapshot = await dbRef.child("NotificationIdPre").get();
      String? notificationIdPre = snapshot.value?.toString();

      final snapshot2 = await dbRef.child("NotificationIdPost").get();
      String? notificationIdPost = snapshot2.value?.toString();
      print("Notification IDs: $notificationIdPre, $notificationIdPost");

      switch (updateShiftTo) {
        case "Cancelled":
          await dbRef.update({"status": "Cancelled"});
          if (notificationIdPre != null)
            systemViewModel.cancelNotification(notificationIdPre);
          if (notificationIdPost != null)
            systemViewModel.cancelNotification(notificationIdPost);
          if (context.mounted) {
            systemViewModel.showMessage(
              context: context,
              message: "Shift Cancelled.",
              type: ToastificationType.success,
              icon: Icons.check,
            );
            fetchShifts(context);
            notifyListeners();
          }

          break;

        case "Completed":
          DateTime shiftStart = DateTime.parse(startDate);
          DateTime now = DateTime.now();
          DateTime today = DateTime(now.year, now.month, now.day);
          DateTime shiftDate =
              DateTime(shiftStart.year, shiftStart.month, shiftStart.day);

          if (shiftDate.isAfter(today)) {
            systemViewModel.showMessage(
              context: context,
              message: "Oops! Too early to complete shift",
              type: ToastificationType.error,
              icon: Icons.error,
            );
            return;
          }
          await dbRef.update({"status": "Completed"});
          if (notificationIdPost != null)
            systemViewModel.cancelNotification(notificationIdPost);
          if (context.mounted) {
            systemViewModel.showMessage(
              context: context,
              message: "Shift status updated successfully.",
              type: ToastificationType.success,
              icon: Icons.check,
            );
            fetchShifts(context);
          }

          break;

        case "Deleted":
          await dbRef.update({"status": "Deleted"});
          if (notificationIdPre != null)
            systemViewModel.cancelNotification(notificationIdPre);
          if (notificationIdPost != null)
            systemViewModel.cancelNotification(notificationIdPost);
          if (context.mounted) {
            systemViewModel.showMessage(
              context: context,
              message: "Shift Deleted.",
              type: ToastificationType.success,
              icon: Icons.check,
            );
            fetchShifts(context);
          }

          break;

        case "Revert":
          await dbRef.update({"status": "Scheduled"});
          DateTime scheduledTimePre =
              DateTime.parse(startDate).subtract(Duration(hours: 3));
          DateTime scheduledTimePost =
              DateTime.parse(endTime).add(Duration(minutes: 30));
          systemViewModel.scheduleNotification(
              userId: userId,
              templateId: Constants.templateId,
              scheduledTime: scheduledTimePre);
          systemViewModel.scheduleNotification(
              userId: userId,
              templateId: Constants.completedShiftsTemplateId,
              scheduledTime: scheduledTimePost);
          if (context.mounted) {
            systemViewModel.showMessage(
              context: context,
              message: "Shift Cancellation Reverted.",
              type: ToastificationType.success,
              icon: Icons.check,
            );
            fetchShifts(context);
          }

          break;
      }

      notifyListeners();
    } catch (e) {
      if (context.mounted) {
        systemViewModel.showMessage(
          context: context,
          message: "Action failed. Check internet or retry later.",
          type: ToastificationType.error,
          icon: Icons.clear,
        );
      }
    }
  }

  Future<void> saveNewShifts(
    BuildContext context,
    List<Shifts> shifts,
    DateTime start,
    DateTime end,
  ) async {
    if (shifts.isEmpty) {
      systemViewModel.showMessage(
        context: context,
        message: "You need to add new shifts first",
        type: ToastificationType.warning,
        icon: Icons.cancel,
      );
      return;
    }
    await fetchShifts(context);

    if (_scheduledShifts.any((shift) =>
        (start.isBefore(shift.endTime) && end.isAfter(shift.startTime)))) {
      systemViewModel.showMessage(
        context: context,
        message: "Shift clash detected, unable to save new shifts",
        type: ToastificationType.warning,
        icon: Icons.cancel,
      );
      return;
    }
// Try to get the external user ID (set during login)
    String? userId = await OneSignal.User.getExternalId();

    if (userId == null) {
      print("Error: No valid OneSignal user ID found.");
      return;
    }

    try {
      String email = await auth.userEmail;
      for (var shift in shifts) {
        //get shift start notification duration
        int preShiftNotificationDuration = 3;
        if (shift.shiftType == "Early Shift") {
          preShiftNotificationDuration = 10;
        }

        // Format the startTime to a date string (e.g., "dd-MM-yyyy")
        final String dateKey = DateFormat('dd-MM-yyyy').format(shift.startTime);
        final DatabaseReference dbRef = FirebaseDatabase.instance
            .ref()
            .child("Users/$email/Shifts/$dateKey: ${shift.shiftType}");

        // Save each shift under the date key in "Shifts"
        await dbRef.set(shift.toJson());
        await systemViewModel.scheduleNotification(
            userId: userId,
            templateId: Constants.templateId,
            scheduledTime: shift.startTime
                .subtract(Duration(hours: preShiftNotificationDuration)),
            notificationType: "Pre");

        await systemViewModel.scheduleNotification(
            userId: userId,
            templateId: Constants.completedShiftsTemplateId,
            scheduledTime: shift.endTime.add(Duration(minutes: 30)),
            notificationType: "Post");

        dbRef.child("NotificationIdPre").set(_notificationID);
        dbRef.child("NotificationIdPost").set(_shiftCompleteNotificationID);
      }

      shifts.clear();
      notifyListeners();

      if (context.mounted) {
        systemViewModel.showMessage(
          context: context,
          message: "Your shifts have been successfully saved.",
          type: ToastificationType.success,
          icon: Icons.check,
        );
      }
      checkboxes();
      fetchShifts(context);
    } catch (e) {
      // Show error notification if saving shifts fails
      if (context.mounted) {
        systemViewModel.showMessage(
          context: context,
          message: "Action failed. Check internet or retry later",
          type: ToastificationType.error,
          icon: Icons.clear,
        );
      }
    }
  }

  Future<void> loadData(BuildContext context) async {
    try {
      await fetchShifts(context);
    } catch (e) {
      // Handle error if needed
    } finally {
      systemData.isLoading = false;
      notifyListeners();
    }
  }

  List<bool> checkboxes() {
    _isCheckedList = List<bool>.filled(_scheduledShifts.length, false);
    return _isCheckedList;
  }
}
