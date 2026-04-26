import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:relief_app/viewmodel/systemViewModel.dart';
import 'package:toastification/toastification.dart';

import '../model/userData.dart';
import '../services/firebase_auth.dart';
import 'authentication.dart';

class UserViewModel extends ChangeNotifier {
  final Authentication auth = Authentication();
  final SystemViewModel systemVM = SystemViewModel();

  Future<ReliefUser?> fetchUser(BuildContext context) async {
    String email = await auth.userEmail; // Function to get the user's email
    final DatabaseReference dbRef = FirebaseDatabase.instance.ref();

    try {
      final DataSnapshot snapshot = await dbRef.child('Users/$email').get();

      if (snapshot.exists && snapshot.value is Map<dynamic, dynamic>) {
        final Map<dynamic, dynamic> userData =
            snapshot.value as Map<dynamic, dynamic>;

        // Create a ReliefUser instance from the retrieved data
        return ReliefUser(
          email: userData['Email'] ?? "",
          firstname: userData['First Name'] ?? "",
          lastname: userData['Last Name'] == "N/A" ? "" : userData['Last Name'],
          target: userData['Target'],
        );
      } else {
        // Show an error message if the user doesn't exist
        systemVM.showMessage(
          context: context,
          message: "User not found",
          type: ToastificationType.warning,
          icon: Icons.info,
        );
      }
    } catch (e) {
      // Handle any errors during the fetch process
      systemVM.showMessage(
        context: context,
        message: "Error fetching user",
        type: ToastificationType.error,
        icon: Icons.cancel,
      );
    }

    return null; // Return null if no user is found or an error occurs
  }

  //delete user account and all associated data from firebase
  Future<void> deleteUser(BuildContext context) async {
    String email = await auth.userEmail;
    try {
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users/$email");
      await userRef.remove();
    } catch (e) {
      systemVM.showMessage(
        context: context,
        message: "Unable to delete user",
        type: ToastificationType.error,
        icon: Icons.cancel,
      );
    }
  }
}
