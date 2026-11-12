import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_controller.dart';
import 'admin_state.dart';

final adminProvider = NotifierProvider<AdminController, AdminState>(
  AdminController.new,
);
