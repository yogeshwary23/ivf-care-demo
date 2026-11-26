import 'package:flutter/material.dart';

import '../auth/roles.dart';
import '../data/repository.dart';
import 'dashboards.dart';
import 'entity_list.dart';
import 'modules.dart';

class ModuleDef {
  final String key;
  final String label;
  final String icon;
  final String group;

  /// Entity whose VIEW permission controls visibility (null = always visible).
  final String? entity;
  final Widget Function() builder;
  const ModuleDef(this.key, this.label, this.icon, this.group, this.entity, this.builder);
}

Widget _list(String k) => EntityListScreen(key: ValueKey('list-$k'), entityKey: k);

final List<ModuleDef> modules = [
  ModuleDef('dashboard', 'Dashboard', 'dashboard', 'Overview', null, () => const DashboardScreen()),
  ModuleDef('enquiries', 'Enquiries', 'contact_phone', 'Front Office', 'enquiries', () => _list('enquiries')),
  ModuleDef('couples', 'Couples', 'people', 'Front Office', 'couples', () => _list('couples')),
  ModuleDef('patients', 'Patient Profiles', 'person', 'Front Office', 'patients', () => _list('patients')),
  ModuleDef('appointments', 'Appointments', 'calendar', 'Front Office', 'appointments', () => const AppointmentsScreen()),
  ModuleDef('consultations', 'Consultations', 'medical', 'Clinical', 'consultations', () => _list('consultations')),
  ModuleDef('femaleInvestigations', 'Female Investigations', 'female', 'Clinical', 'femaleInvestigations',
      () => _list('femaleInvestigations')),
  ModuleDef('maleInvestigations', 'Male Investigations', 'male', 'Clinical', 'maleInvestigations',
      () => _list('maleInvestigations')),
  ModuleDef('cycles', 'IVF Cycles', 'cycle', 'Treatment', 'cycles', () => _list('cycles')),
  ModuleDef('stimulation', 'Stimulation Monitoring', 'monitor', 'Treatment', 'stimulation', () => const StimulationScreen()),
  ModuleDef('opu', 'OPU – Oocyte Pickup', 'opu', 'Treatment', 'opu', () => _list('opu')),
  ModuleDef('transfers', 'Embryo Transfers', 'transfer', 'Treatment', 'transfers', () => _list('transfers')),
  ModuleDef('pregnancy', 'Beta hCG & Pregnancy', 'pregnancy', 'Treatment', 'pregnancy', () => _list('pregnancy')),
  ModuleDef('outcomes', 'Cycle Outcomes', 'outcome', 'Treatment', 'outcomes', () => _list('outcomes')),
  ModuleDef('embryology', 'Embryology Lab', 'lab', 'Laboratory', 'embryos', () => const EmbryologyLabScreen()),
  ModuleDef('semen', 'Andrology', 'andrology', 'Laboratory', 'semen', () => _list('semen')),
  ModuleDef('oocytes', 'Oocytes', 'oocyte', 'Laboratory', 'oocytes', () => _list('oocytes')),
  ModuleDef('fertilization', 'Fertilization', 'fertilization', 'Laboratory', 'fertilization', () => _list('fertilization')),
  ModuleDef('icsi', 'ICSI', 'icsi', 'Laboratory', 'icsi', () => _list('icsi')),
  ModuleDef('embryos', 'Embryos & Grading', 'embryo', 'Laboratory', 'embryos', () => _list('embryos')),
  ModuleDef('cryobank', 'Cryobank', 'cryo', 'Laboratory', 'cryobank', () => const CryobankScreen()),
  ModuleDef('consents', 'Consents & Documents', 'consent', 'Administration', 'consents', () => _list('consents')),
  ModuleDef('invoices', 'Billing', 'billing', 'Administration', 'invoices', () => const BillingScreen()),
  ModuleDef('packages', 'IVF Packages', 'package', 'Administration', 'packages', () => _list('packages')),
  ModuleDef('staff', 'Doctors & Staff', 'staff', 'Administration', 'staff', () => _list('staff')),
];

List<ModuleDef> visibleModules(Repository repo) =>
    modules.where((m) => m.entity == null || repo.can(m.entity!, Act.view)).toList();

/// Global in-app navigation between shell modules.
class Nav {
  static final current = ValueNotifier<String>('dashboard');
  static void go(String key) => current.value = key;
}
