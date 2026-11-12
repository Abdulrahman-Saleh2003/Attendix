import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'super_admin_controller.dart';
import 'super_admin_state.dart';

final superAdminProvider = NotifierProvider<SuperAdminController, SuperAdminState>(
  SuperAdminController.new,
);
