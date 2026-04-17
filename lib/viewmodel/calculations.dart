import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:relief_app/model/shiftData.dart';
import 'package:relief_app/view/systemData.dart';
import 'package:relief_app/viewmodel/shiftsViewModel.dart';
import 'package:relief_app/viewmodel/systemViewModel.dart';
import 'package:toastification/toastification.dart';
import 'package:tuple/tuple.dart';

import '../model/shifts.dart';

class Calculations extends ChangeNotifier {
  // Variables declarations
  final ShiftViewModel shiftVM = ShiftViewModel();
  DateTime? _monthStart;
  DateTime? _monthEnd;
  double _CEHShiftHrs = 0,
      _CEHShiftIncome = 0,
      _SGHShiftHrs = 0,
      _SGHShiftIncome = 0,
      _woodleazeShiftHrs = 0,
      _woodleazeShiftIncome = 0,
      _allocatedIncome = 0;
  String _allocatedIncomeText = "";
  List<Shifts> _monthlyScheduledShifts = [];
  List<Shifts> _monthlycompletedShifts = [];
  List<Shifts> _monthlycancelledShifts = [];
  ShiftsData shiftsData = ShiftsData();

  List<Shifts> get scheduledShifts => shiftsData.scheduledShifts;
  List<Shifts> get completedShifts => shiftsData.completedShifts;
  List<Shifts> get cancelledShifts => shiftsData.cancelledShifts;

  int _totalMonthCompletedShifts = 0,
      _totalMonthAlocatedShifts = 0,
      _totalMonthCancelledShifts = 0;
  double _totalIncomeforTheMonth = 0;
  final SystemViewModel systemVM = SystemViewModel();
  bool _isLoading = true;
  bool get isLoading => _isLoading;

  dynamic shiftDuration(BuildContext context, DateTime start, DateTime end) {
    Duration duration = end.difference(start);
    if ((duration.inHours > 16)) {
      systemVM.showMessage(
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

  String getDateRange() {
    DateTime now = DateTime.now();

    if (now.day <= 10) {
      // If the date is on or before the 10th of the current month
      _monthStart =
          DateTime(now.year, now.month - 1, 11); // 11th of the previous month
      _monthEnd =
          DateTime(now.year, now.month, 10); // 10th of the current month
    } else {
      // If the date is after the 10th of the current month
      _monthStart =
          DateTime(now.year, now.month, 11); // 11th of the current month
      _monthEnd =
          DateTime(now.year, now.month + 1, 10); // 10th of the next month
    }

    return "${_monthStart!.day}/${_monthStart!.month}/${_monthStart!.year} to ${_monthEnd!.day}/${_monthEnd!.month}/${_monthEnd!.year}";
  }

  void getIncomeSummary(BuildContext context) async {
    _CEHShiftHrs = 0;
    _CEHShiftIncome = 0;
    _SGHShiftHrs = 0;
    _SGHShiftIncome = 0;
    _woodleazeShiftHrs = 0;
    _woodleazeShiftIncome = 0;
    _allocatedIncome = 0;

    getDateRange();
    await overviewData(context, _monthStart!, _monthEnd!);

    for (Shifts shift in _monthlycompletedShifts) {
      if (shift.location == "Charles England House") {
        _CEHShiftIncome += shift.duration.toDouble() * shift.rate;
        _CEHShiftHrs += shift.duration;
      }
      if (shift.location == "St. George's House") {
        _SGHShiftIncome += (shift.duration.toDouble() * shift.rate);
        _SGHShiftHrs += shift.duration;
      }
      if (shift.location == "Woodleaze") {
        _woodleazeShiftIncome += (shift.duration.toDouble() * shift.rate);
        _woodleazeShiftHrs += shift.duration;
      }
    }
    _allocatedIncome =
        _CEHShiftIncome + _SGHShiftIncome + _woodleazeShiftIncome;
    double remainingIncome = 0;

    for (Shifts shift in scheduledShifts) {
      if (!shift.startTime.isBefore(_monthStart!) &&
          !shift.endTime.isAfter(_monthEnd!)) {
        remainingIncome += shift.duration.toDouble() * shift.rate;
      }
    }
    var formatter =
        NumberFormat.currency(locale: "en_UK", decimalDigits: 2, symbol: "£");
    _allocatedIncome += remainingIncome;
    _allocatedIncomeText = formatter.format(_allocatedIncome);
    notifyListeners();
  }

  Future overviewData(
      BuildContext context, DateTime start, DateTime end) async {
    await shiftVM.loadData(context);

    // Filter shifts for the given range
    _monthlycompletedShifts = completedShifts
        .where((shift) =>
            (shift.startTime.isAfter(start) ||
                shift.startTime.isAtSameMomentAs(start)) &&
            (shift.startTime.isBefore(end) ||
                shift.startTime.isAtSameMomentAs(end)))
        .toList();

    _monthlyScheduledShifts = scheduledShifts
        .where((shift) =>
            (shift.startTime.isAfter(start) ||
                shift.startTime.isAtSameMomentAs(start)) &&
            (shift.startTime.isBefore(end) ||
                shift.startTime.isAtSameMomentAs(end)))
        .toList();

    _monthlycancelledShifts = cancelledShifts
        .where((shift) =>
            (shift.startTime.isAfter(start) ||
                shift.startTime.isAtSameMomentAs(start)) &&
            (shift.startTime.isBefore(end) ||
                shift.startTime.isAtSameMomentAs(end)))
        .toList();

    // Calculate shift counts
    _totalMonthCompletedShifts = _monthlycompletedShifts.length;
    _totalMonthAlocatedShifts =
        _monthlycompletedShifts.length + _monthlyScheduledShifts.length;
    _totalMonthCancelledShifts = _monthlycancelledShifts.length;

    _totalIncomeforTheMonth = 0;
    // Calculate total income for completed shifts
    for (Shifts shift in _monthlycompletedShifts) {
      _totalIncomeforTheMonth += shift.rate * shift.duration;
    }

    // Process completed shifts by year and month
    for (int i = 0; i < completedShifts.length; i++) {
      if (completedShifts[i].startTime.year != DateTime.now().year) {
        continue; // Skip shifts not in the current year
      }

      switch (completedShifts[i].startTime.month) {
        case 1:
          shiftsData.compJan++;
          break;
        case 2:
          shiftsData.compFeb++;
          break;
        case 3:
          shiftsData.compMar++;
          break;
        case 4:
          shiftsData.compApr++;
          break;
        case 5:
          shiftsData.compMay++;
          break;
        case 6:
          shiftsData.compJun++;
          break;
        case 7:
          shiftsData.compJul++;
          break;
        case 8:
          shiftsData.compAug++;
          break;
        case 9:
          shiftsData.compSep++;
          break;
        case 10:
          shiftsData.compOct++;
          break;
        case 11:
          shiftsData.compNov++;
          break;
        case 12:
          shiftsData.compDec++;
          break;
      }
    }

    _isLoading = false;

    notifyListeners();
  }
}
