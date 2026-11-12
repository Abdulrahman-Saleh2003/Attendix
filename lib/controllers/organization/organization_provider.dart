import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'organization_controller.dart';
import 'organization_state.dart';

final organizationProvider = NotifierProvider<OrganizationController, OrganizationState>(
  OrganizationController.new,
);
