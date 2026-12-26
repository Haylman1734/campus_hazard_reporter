import 'package:flutter/material.dart';
import 'models.dart';

// Main colour used across the whole app
Color mainColor = Colors.deepOrange;

// The user who is logged in right now (null when logged out)
User? currentUser;

// Fixed options for the dropdowns (these are not hazard data)
List<String> severities = ['Low', 'Medium', 'High'];
List<String> statuses = ['Open', 'In Progress', 'Resolved'];

// Returns a colour depending on how serious the hazard is
Color getSeverityColor(String severity) {
  if (severity == 'High') {
    return Colors.red;
  } else if (severity == 'Medium') {
    return Colors.orange;
  } else {
    return Colors.green;
  }
}
