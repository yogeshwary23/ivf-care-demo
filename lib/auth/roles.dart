// IVF CARE (DEMO) – roles, demo accounts and the permission matrix.
//
// DEMONSTRATION-ONLY CREDENTIALS. These accounts exist only in this local demo
// and must never be reused for any real system.

enum Role { admin, doctor, embryologist, andrologist, nurse, receptionist, labTech, accountant, patient }

enum Act { view, create, edit, delete }

extension RoleX on Role {
  String get label => const {
        Role.admin: 'Super Admin',
        Role.doctor: 'IVF Doctor',
        Role.embryologist: 'Embryologist',
        Role.andrologist: 'Andrologist',
        Role.nurse: 'Nurse',
        Role.receptionist: 'Receptionist',
        Role.labTech: 'Lab Technician',
        Role.accountant: 'Accountant',
        Role.patient: 'Patient',
      }[this]!;
}

class DemoAccount {
  final String username;
  final String password;
  final Role role;
  final String displayName;

  /// Patient accounts are bound to one couple record.
  final String? coupleId;
  const DemoAccount(this.username, this.password, this.role, this.displayName, [this.coupleId]);
}

const demoAccounts = <DemoAccount>[
  DemoAccount('admin', 'Admin@123', Role.admin, 'Super Admin (Demo)'),
  DemoAccount('doctor', 'Doctor@123', Role.doctor, 'Dr. Anjali Deshpande (Demo)'),
  DemoAccount('embryo', 'Embryo@123', Role.embryologist, 'Dr. Rohan Kulkarni (Demo)'),
  DemoAccount('andrologist', 'Andro@123', Role.andrologist, 'Dr. Sameer Joshi (Demo)'),
  DemoAccount('nurse', 'Nurse@123', Role.nurse, 'Sr. Kavita Pawar (Demo)'),
  DemoAccount('reception', 'Reception@123', Role.receptionist, 'Neha Shinde (Demo)'),
  DemoAccount('lab', 'Lab@123', Role.labTech, 'Amol Gaikwad (Demo)'),
  DemoAccount('accounts', 'Accounts@123', Role.accountant, 'Prakash Bhosale (Demo)'),
  DemoAccount('patient', 'Patient@123', Role.patient, 'Priya & Rahul Patil (Demo)', 'CPL-0001'),
];

// Permission letters: v=view c=create e=edit d=delete
const _all = 'vced';
const Map<Role, Map<String, String>> _matrix = {
  Role.admin: {}, // handled as full access below
  Role.doctor: {
    'enquiries': 'v', 'couples': 'vce', 'patients': 'v', 'appointments': 'vce',
    'femaleInvestigations': _all, 'maleInvestigations': _all, 'consultations': _all,
    'cycles': _all, 'stimulation': _all, 'opu': _all, 'transfers': _all, 'pregnancy': _all,
    'outcomes': _all, 'consents': 'vce', 'semen': 'v', 'oocytes': 'v', 'fertilization': 'v',
    'icsi': 'v', 'embryos': 'v', 'cryobank': 'v', 'packages': 'v', 'staff': 'v',
  },
  Role.embryologist: {
    'couples': 'v', 'patients': 'v', 'cycles': 'v', 'opu': 've', 'semen': 'v',
    'oocytes': _all, 'fertilization': _all, 'icsi': _all, 'embryos': _all, 'cryobank': _all,
    'transfers': 'v', 'consents': 'v', 'staff': 'v',
  },
  Role.andrologist: {
    'couples': 'v', 'patients': 'v', 'semen': _all, 'maleInvestigations': _all, 'icsi': 'v',
    'cryobank': 'vce', 'staff': 'v',
  },
  Role.nurse: {
    'couples': 'v', 'patients': 'v', 'appointments': 'vce', 'cycles': 'v', 'stimulation': 'vce',
    'opu': 've', 'transfers': 'v', 'pregnancy': 'v', 'consents': 'v', 'staff': 'v',
  },
  Role.receptionist: {
    'enquiries': _all, 'couples': 'vce', 'patients': 'v', 'appointments': _all, 'consents': 'vce',
    'packages': 'v', 'invoices': 'v', 'staff': 'v',
  },
  Role.labTech: {
    'couples': 'v', 'patients': 'v', 'femaleInvestigations': 'vce', 'maleInvestigations': 'vce',
    'semen': 'vce', 'pregnancy': 've', 'cryobank': 'v', 'staff': 'v',
  },
  Role.accountant: {
    'couples': 'v', 'patients': 'v', 'appointments': 'v', 'invoices': _all, 'packages': _all, 'staff': 'v',
  },
  Role.patient: {
    'couples': 'v', 'patients': 'v', 'appointments': 'v', 'femaleInvestigations': 'v',
    'maleInvestigations': 'v', 'cycles': 'v', 'transfers': 'v', 'pregnancy': 'v', 'consents': 'v',
    'invoices': 'v',
  },
};

bool can(Role role, String entityKey, Act act) {
  if (role == Role.admin) return true;
  final p = _matrix[role]?[entityKey];
  if (p == null) return false;
  const letters = {Act.view: 'v', Act.create: 'c', Act.edit: 'e', Act.delete: 'd'};
  return p.contains(letters[act]!);
}

/// Patients may only ever see records belonging to their own couple.
bool isScopedToCouple(Role role) => role == Role.patient;

class PermissionDenied implements Exception {
  final String message;
  PermissionDenied(this.message);
  @override
  String toString() => message;
}
