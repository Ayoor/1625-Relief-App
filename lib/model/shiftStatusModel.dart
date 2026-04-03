import 'package:relief_app/model/shifts.dart';

class ShiftStatusModel {
  List<Shifts> shifts;
  List<Shifts> completedShifts;
  List<Shifts> scheduledShifts;
  List<Shifts> cancelledShifts;
  ShiftStatusModel(this.shifts, this.completedShifts, this.cancelledShifts,
      this.scheduledShifts);
}
