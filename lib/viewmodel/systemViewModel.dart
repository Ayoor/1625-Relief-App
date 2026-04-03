import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';

class SystemViewModel extends ChangeNotifier {
  void showMessage(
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
      autoCloseDuration: const Duration(seconds: 2),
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
}
