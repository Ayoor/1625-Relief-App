import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

class ReadableDate {
  DateTime dateTime;

  ReadableDate({required this.dateTime});

  get date => _date();
  get dateAndTime => _dateAndTime();
  get time => _time();

  String _date() {
    String formattedDate = "";
    // Define the date format
    formattedDate = DateFormat('dd/MM/yyyy').format(dateTime);
    return formattedDate;
  }

  String _dateAndTime() {
    String formattedDate = "";
    // Define the date format
    formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(dateTime);
    return formattedDate;
  }

  String _time() {
    String formattedDate = "";
    // Define the date format
    formattedDate = DateFormat('hh:mm a').format(dateTime);
    return formattedDate;
  }
}
