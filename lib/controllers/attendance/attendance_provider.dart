import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'attendance_controller.dart';
import 'attendance_state.dart';

final attendanceProvider = NotifierProvider<AttendanceController, AttendanceState>(
  AttendanceController.new,
);
