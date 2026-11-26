// IVF CARE – deterministic DEMO DATA generator.
// Every name, number and observation below is FICTIONAL. A fixed random seed
// is used so the same data set is produced every time; dates are relative to
// the day the demo database is first initialised and are then persisted.
import 'dart:math';

import 'entities.dart';
import 'schema.dart';

const _femaleNames = [
  'Priya', 'Sneha', 'Pooja', 'Ashwini', 'Madhuri', 'Snehal', 'Rutuja', 'Shweta', 'Komal', 'Pallavi',
  'Manasi', 'Gauri', 'Aarti', 'Vaishali', 'Sayali', 'Prajakta', 'Shraddha', 'Kshitija', 'Mrunal', 'Ankita',
  'Bhagyashree', 'Dipali', 'Rupali', 'Swati', 'Tejaswini', 'Nikita', 'Revati', 'Amruta', 'Yogita', 'Sonali',
];
const _maleNames = [
  'Rahul', 'Amit', 'Sachin', 'Vishal', 'Nilesh', 'Sagar', 'Akshay', 'Prasad', 'Ganesh', 'Mahesh',
  'Omkar', 'Tushar', 'Swapnil', 'Ajinkya', 'Rohit', 'Suraj', 'Vikram', 'Aniket', 'Shantanu', 'Kedar',
  'Mayur', 'Pankaj', 'Rajesh', 'Sandeep', 'Yogesh', 'Hemant', 'Abhijit', 'Nitin', 'Sushant', 'Chetan',
];
const _surnames = [
  'Patil', 'Deshmukh', 'Kulkarni', 'Jadhav', 'Pawar', 'Shinde', 'Chavan', 'Joshi', 'More', 'Gaikwad',
  'Bhosale', 'Kale', 'Salunkhe', 'Thakur', 'Wagh', 'Mane', 'Sawant', 'Deshpande', 'Gokhale', 'Apte',
  'Nikam', 'Kadam', 'Phadke', 'Ranade', 'Sathe', 'Lokhande', 'Shirke', 'Mhatre', 'Kamble', 'Dhole',
];

class SeedData {
  final Map<String, List<Rec>> tables;
  final List<Rec> activity;
  SeedData(this.tables, this.activity);
}

SeedData buildSeed(DateTime today) {
  final r = Random(20261126);
  final t = DateTime(today.year, today.month, today.day);
  String d(int offset) => isoDate(t.add(Duration(days: offset)));
  T pick<T>(List<T> l) => l[r.nextInt(l.length)];
  int rnd(int a, int b) => a + r.nextInt(b - a + 1);
  double rd(double a, double b, [int dp = 1]) =>
      double.parse((a + r.nextDouble() * (b - a)).toStringAsFixed(dp));
  String id(String p, int i) => '$p-${(i + 1).toString().padLeft(4, '0')}';
  String hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  const demo = '[DEMO DATA]';

  final tables = <String, List<Rec>>{for (final e in allEntities) e.key: <Rec>[]};
  tables.remove('patients'); // derived

  // ── Staff: 8 doctors + 6 embryology/lab staff + support ──
  const doctors = [
    'Dr. Anjali Deshpande', 'Dr. Milind Gokhale', 'Dr. Sunita Ranade', 'Dr. Vivek Apte',
    'Dr. Meera Phadke', 'Dr. Ashok Lokhande', 'Dr. Smita Kale', 'Dr. Nikhil Sathe',
  ];
  const quals = ['MD, DNB (OBGY), FRM', 'MS (OBGY), Fellowship ART', 'DGO, Dip. Reproductive Medicine'];
  for (var i = 0; i < doctors.length; i++) {
    tables['staff']!.add({'name': doctors[i], 'role': 'IVF Consultant', 'qualification': quals[i % 3],
      'phone': '98${(22000000 + i * 1371).toString()}', 'status': i == 6 ? 'On Leave' : 'Active'});
  }
  const lab = [
    ['Dr. Rohan Kulkarni', 'Embryologist', 'M.Sc. Clinical Embryology'],
    ['Dr. Shruti Mane', 'Embryologist', 'Ph.D. Reproductive Biology'],
    ['Ketan Sawant', 'Embryologist', 'M.Sc. Clinical Embryology'],
    ['Dr. Sameer Joshi', 'Andrologist', 'M.Sc. Andrology'],
    ['Amol Gaikwad', 'Lab Technician', 'DMLT'],
    ['Reshma Kamble', 'Lab Technician', 'B.Sc. MLT'],
    ['Sr. Kavita Pawar', 'Nurse', 'B.Sc. Nursing'],
    ['Neha Shinde', 'Front Office', 'B.Com'],
  ];
  for (var i = 0; i < lab.length; i++) {
    tables['staff']!.add({'name': lab[i][0], 'role': lab[i][1], 'qualification': lab[i][2],
      'phone': '97${(31000000 + i * 2113).toString()}', 'status': 'Active'});
  }
  String doc(int i) => id('STF', i % 8);
  String embryologist(int i) => id('STF', 8 + (i % 3));
  const andrologist = 'STF-0012';

  // ── Couples (30) ──
  const treatment = ['In Treatment', 'Under Evaluation', 'Registered', 'Pregnant', 'On Hold', 'Completed'];
  for (var i = 0; i < 30; i++) {
    final surname = _surnames[i];
    final fAge = rnd(26, 41), mAge = fAge + rnd(1, 6);
    final inTx = i < 20;
    tables['couples']!.add({
      'femalePatientId': 'PF-${(1001 + i)}',
      'femaleName': '${_femaleNames[i]} $surname',
      'femaleDob': isoDate(DateTime(t.year - fAge, rnd(1, 12), rnd(1, 28))),
      'femalePhone': '9${rnd(100000000, 899999999) + 100000000}'.substring(0, 10),
      'femaleBlood': pick(bloodGroups),
      'femaleMedical': pick(['No significant illness', 'PCOS on lifestyle management', 'Hypothyroid – on treatment',
        'Endometriosis (Stage II) – laparoscopy 2023', 'No known allergies']),
      'femaleMenstrual': pick(['Regular, 28–30 day cycles', 'Irregular, 35–45 day cycles', 'Regular, 26 day cycles']),
      'femalePregnancy': pick(['G0 P0', 'G1 P0 A1 (early loss 2022)', 'G0 P0', 'G1 P0 (ectopic 2021)']),
      'femaleIvf': i % 4 == 0 ? '1 previous IVF cycle elsewhere (2024) – no pregnancy' : 'None',
      'malePatientId': 'PM-${(1001 + i)}',
      'maleName': '${_maleNames[i]} $surname',
      'maleDob': isoDate(DateTime(t.year - mAge, rnd(1, 12), rnd(1, 28))),
      'malePhone': '8${rnd(100000000, 899999999) + 100000000}'.substring(0, 10),
      'maleBlood': pick(bloodGroups),
      'maleMedical': pick(['No significant illness', 'Hypertension – controlled', 'Smoker (counselled)', 'Varicocele repair 2020']),
      'maleSemen': pick(['Normozoospermia (2025)', 'Oligozoospermia (2025)', 'Asthenozoospermia (2024)', 'Not done previously']),
      'regDate': d(-rnd(5, 175)),
      'city': maharashtraCities[i % maharashtraCities.length],
      'doctorId': doc(i),
      'treatmentStatus': inTx ? (i < 6 ? 'Pregnant' : 'In Treatment') : treatment[1 + i % 5],
      'previousTreatment': i % 3 == 0 ? '3 cycles of ovulation induction + IUI' : 'None',
      'reports': 'Baseline_USG_$i.pdf (simulated), Hormone_Panel_$i.pdf (simulated)',
      'consentStatus': i % 7 == 3 ? 'Pending' : 'Signed',
    });
  }
  String cpl(int i) => id('CPL', i);

  // ── Enquiries (24) ──
  for (var i = 0; i < 24; i++) {
    tables['enquiries']!.add({
      'wifeName': '${pick(_femaleNames)} ${pick(_surnames)}',
      'husbandName': '${pick(_maleNames)} ${pick(_surnames)}',
      'phone': '9${(812300000 + i * 7919)}',
      'date': d(-rnd(0, 20)),
      'city': pick(maharashtraCities),
      'source': pick(['Walk-in', 'Website', 'Referral', 'Helpline', 'Social Media']),
      'infertilityYears': rnd(1, 9),
      'status': pick(['New', 'New', 'Contacted', 'Consult Scheduled', 'Converted', 'Dropped']),
      'notes': '$demo Enquiry about IVF evaluation.',
    });
  }

  // ── Investigations & consultations (30 each) ──
  for (var i = 0; i < 30; i++) {
    tables['femaleInvestigations']!.add({
      'coupleId': cpl(i), 'date': d(-rnd(20, 120)), 'amh': rd(0.4, 6.5), 'fsh': rd(3.5, 12),
      'lh': rd(2, 11), 'tsh': rd(0.8, 4.5, 2), 'prolactin': rd(6, 28), 'estradiol': rd(25, 70),
      'afc': rnd(4, 24), 'ultrasound': '$demo Baseline TVS – uterus normal size, endometrium thin.',
      'hsg': pick(['$demo HSG – bilateral spill seen', '$demo SIS – cavity normal', 'Not performed']),
      'status': pick(['Reported', 'Reviewed', 'Reviewed']),
    });
    tables['maleInvestigations']!.add({
      'coupleId': cpl(i), 'date': d(-rnd(20, 120)), 'volume': rd(1.5, 4.5), 'count': rd(8, 90),
      'motility': rnd(25, 65), 'morphology': rnd(2, 9), 'dfi': rnd(10, 35),
      'notes': '$demo Sample analysed as per lab SOP.', 'status': pick(['Reported', 'Reviewed']),
    });
    tables['consultations']!.add({
      'coupleId': cpl(i), 'doctorId': doc(i), 'date': d(-rnd(10, 150)),
      'chiefComplaints': pick(['Unable to conceive for 3 years', 'Primary infertility – 5 years',
        'Secondary infertility after early pregnancy loss', 'Irregular cycles, trying for 2 years']),
      'history': '$demo History recorded at first visit.',
      'investigations': '$demo See investigation records.',
      'doctorNotes': '$demo Counselled couple regarding options. Notes entered by doctor.',
      'treatmentPlan': '$demo Plan documented by treating doctor.',
      'followUpDate': d(rnd(-5, 25)),
      'status': pick(['Open', 'Follow-up Due', 'Closed']),
    });
  }

  // ── IVF cycles (20) ──
  const stageIdx = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 7, 7, 5, 4, 4, 3, 2, 1, 0, 0];
  const cTypes = ['ICSI', 'IVF', 'ICSI', 'ICSI', 'IVF', 'ICSI', 'IVF', 'ICSI', 'ICSI', 'IVF',
    'ICSI', 'IVF', 'ICSI', 'ICSI', 'IVF', 'ICSI', 'IVF', 'ICSI', 'FET', 'Frozen Embryo Cycle'];
  final cycleStart = <int>[];
  for (var i = 0; i < 20; i++) {
    final s = stageIdx[i];
    final start = -(s * 4 + 6 + (s == 8 ? rnd(10, 30) : rnd(0, 3)));
    cycleStart.add(start);
    tables['cycles']!.add({
      'coupleId': cpl(i), 'doctorId': doc(i), 'startDate': d(start), 'cycleType': cTypes[i],
      'protocol': cTypes[i].contains('F') ? 'HRT (Programmed FET)' : pick(protocols.sublist(0, 4)),
      'cycleNumber': i % 4 == 0 ? 2 : 1, 'stage': cycleStages[s],
      'status': s == 8 && i % 3 == 0 ? 'Completed' : 'Active',
      'notes': '$demo Cycle created for demonstration.',
    });
  }
  String cyc(int i) => id('CYC', i);

  // ── Stimulation monitoring (cycles past initial assessment, non-FET) ──
  for (var i = 0; i < 18; i++) {
    if (stageIdx[i] < 1) continue;
    final visits = stageIdx[i] >= 3 ? 5 : stageIdx[i] + 1;
    var lead = rd(9, 11);
    var endo = rd(5.5, 6.5);
    for (var v = 0; v < visits; v++) {
      final day = 2 + v * 2;
      lead = double.parse((lead + rd(2.0, 3.2)).toStringAsFixed(1));
      endo = double.parse((endo + rd(0.6, 1.4)).toStringAsFixed(1));
      final sizes = List.generate(4, (k) => (lead - k * rd(1, 2.5)).toStringAsFixed(0)).join(', ');
      tables['stimulation']!.add({
        'cycleId': cyc(i), 'coupleId': cpl(i), 'stimDay': day, 'date': d(cycleStart[i] + day),
        'medication': '$demo As per prescription chart', 'dose': '$demo Recorded by nurse',
        'adminDate': d(cycleStart[i] + day), 'rightCount': rnd(3, 9) + v, 'leftCount': rnd(2, 8) + v,
        'follicleSizes': sizes, 'leadFollicle': lead, 'endometrium': endo,
        'findings': '$demo Multiple follicles developing bilaterally.',
        'estradiol': (180 + v * rnd(250, 420)).toDouble(),
        'triggerSchedule': v == visits - 1 && stageIdx[i] >= 3 ? '$demo Trigger time recorded by doctor' : '',
        'status': v == visits - 1 ? 'Recorded' : 'Reviewed',
      });
    }
  }

  // ── OPU (15) ──
  final opuRetrieved = <int>[];
  for (var i = 0; i < 15; i++) {
    final s = stageIdx[i];
    final retrieved = rnd(6, 16);
    final mature = (retrieved * rd(0.65, 0.9, 2)).round();
    opuRetrieved.add(retrieved);
    final done = s > 4;
    tables['opu']!.add({
      'coupleId': cpl(i), 'cycleId': cyc(i), 'doctorId': doc(i),
      'date': done ? d(cycleStart[i] + 13) : d(i - 11), 'time': hhmm(8 + i % 3, 30),
      'retrieved': done ? retrieved : null, 'mature': done ? mature : null,
      'immature': done ? retrieved - mature : null,
      'notes': done ? '$demo Uneventful procedure under sedation.' : '',
      'handoverTo': done ? embryologist(i) : null, 'handoverTime': done ? hhmm(9 + i % 3, 15) : null,
      'status': done ? (i % 2 == 0 ? 'Handed to Lab' : 'Completed') : 'Scheduled',
    });
  }

  // ── Andrology samples (25) ──
  for (var i = 0; i < 25; i++) {
    final c = i < 20 ? i : i - 20;
    tables['semen']!.add({
      'coupleId': cpl(c), 'date': d(i < 15 ? cycleStart[c] + 13 : -rnd(1, 40)),
      'purpose': i < 15 ? 'IVF / ICSI Use' : pick(['Diagnostic Analysis', 'Cryopreservation']),
      'volume': rd(1.5, 4.2), 'count': rd(10, 85), 'motility': rnd(28, 66), 'morphology': rnd(2, 8),
      'method': i < 15 ? pick(['Density Gradient', 'Swim-up']) : 'Not processed',
      'technicianId': i.isEven ? andrologist : 'STF-0013',
      'notes': '$demo Processed per andrology SOP.',
      'status': i < 12 ? 'Used' : (i < 15 ? 'Prepared' : (i < 19 ? 'Cryopreserved' : 'Received')),
    });
  }

  // ── Oocytes (30) – cycles 0..5, 5 each ──
  for (var i = 0; i < 30; i++) {
    final c = i ~/ 5;
    final mat = i % 10 == 4 ? pick(['MI', 'GV']) : 'MII'; // 27 MII, 3 immature
    tables['oocytes']!.add({
      'coupleId': cpl(c), 'cycleId': cyc(c), 'opuId': id('OPU', c), 'date': d(cycleStart[c] + 13),
      'maturity': mat,
      'status': mat == 'MII' ? (cTypes[c] == 'IVF' ? 'Inseminated (IVF)' : 'Injected (ICSI)') : 'Discarded',
      'notes': '$demo',
    });
  }

  // ── Fertilization (25) – the MII oocytes ──
  var f = 0;
  final ferOocyte = <int>[];
  for (var i = 0; i < 30 && f < 25; i++) {
    if (tables['oocytes']![i]['maturity'] != 'MII') continue;
    final c = i ~/ 5;
    final res = f % 6 == 5 ? pick(['1PN', '0PN', '3PN']) : '2PN';
    tables['fertilization']!.add({
      'coupleId': cpl(c), 'cycleId': cyc(c), 'oocyteId': id('OOC', i),
      'method': cTypes[c] == 'IVF' ? 'Conventional IVF' : 'ICSI', 'date': d(cycleStart[c] + 13),
      'result': res,
      'status': res == '2PN' ? 'Fertilized' : (res == '0PN' ? 'Not Fertilized' : 'Abnormal'),
      'notes': '$demo Checked 16–18 h post insemination.',
    });
    ferOocyte.add(i);
    f++;
  }

  // ── Embryos (40) – cycles 0..11 ──
  const grades = ['4AA', '4AB', '3BB', '4BB', '3AB', '5AA', '4BA', '3BC', '2BB', 'Cleavage – Grade 1', 'Arrested'];
  for (var i = 0; i < 40; i++) {
    final c = i < 25 ? (ferOocyte[i] ~/ 5) : 6 + (i - 25) % 6;
    final g = grades[(i * 7) % grades.length];
    final arrested = g == 'Arrested';
    final cleavage = g.startsWith('Cleavage');
    final recentCycle = stageIdx[c] < 8;
    final exp = g.length == 3 ? g[0] : null;
    tables['embryos']!.add({
      'coupleId': cpl(c), 'cycleId': cyc(c),
      'fertilizationId': i < 25 ? id('FER', i) : null,
      'date': d(cycleStart[c] + 13), 'currentDay': arrested ? 3 : (cleavage ? 3 : (i % 4 == 0 ? 6 : 5)),
      'day1': '$demo 2PN, 2 polar bodies observed',
      'day2': '$demo ${pick([2, 4, 4])}-cell, even blastomeres',
      'day3Cells': arrested ? rnd(2, 4) : rnd(6, 9), 'day3Frag': pick(['<10%', '<10%', '10–25%']),
      'day3Notes': '$demo Sample observation entered by embryologist',
      'day5Expansion': exp, 'day5Icm': exp != null ? g[1] : null, 'day5Te': exp != null ? g[2] : null,
      'day6Notes': i % 4 == 0 ? '$demo Day 6 re-assessment recorded' : '',
      'grade': g,
      'status': arrested
          ? 'Arrested'
          : (i % 3 == 0 ? 'Transferred' : (recentCycle && i % 5 == 1 ? 'In Culture' : 'Vitrified')),
    });
  }

  // ── ICSI cases (10) ──
  var ic = 0;
  for (var c = 0; c < 15 && ic < 10; c++) {
    if (cTypes[c] != 'ICSI') continue;
    final inj = (opuRetrieved[c] * 0.75).round();
    tables['icsi']!.add({
      'coupleId': cpl(c), 'cycleId': cyc(c), 'semenId': id('SMP', c),
      'date': stageIdx[c] > 4 ? d(cycleStart[c] + 13) : d(c - 10), 'embryologistId': embryologist(c),
      'selection': '$demo MII oocytes selected after denudation',
      'injected': stageIdx[c] > 4 ? inj : null, 'fertilized': stageIdx[c] > 5 ? (inj * 0.7).round() : null,
      'documentation': '$demo Procedure documented in lab worksheet',
      'development': stageIdx[c] > 5 ? '$demo See embryo records' : '',
      'status': stageIdx[c] > 6 ? 'Completed' : (stageIdx[c] > 4 ? 'Fertilization Checked' : 'Registered'),
    });
    ic++;
  }

  // ── Transfers (12) – cycles 0..11 ──
  for (var i = 0; i < 12; i++) {
    final fresh = i % 3 != 2;
    tables['transfers']!.add({
      'coupleId': cpl(i), 'cycleId': cyc(i),
      'type': fresh ? 'Fresh Embryo Transfer' : 'Frozen Embryo Transfer',
      'embryoIds': id('EMB', i * 3 < 40 ? i * 3 : i), 'embryoGrade': pick(['4AA', '4AB', '3BB', '5AA']),
      'count': i % 4 == 0 ? 2 : 1, 'date': d(cycleStart[i] + (stageIdx[i] == 8 ? 18 : 30)),
      'doctorId': doc(i), 'notes': '$demo Ultrasound-guided transfer, recorded by doctor.',
      'followUpDate': d(cycleStart[i] + (stageIdx[i] == 8 ? 32 : 44)), 'status': 'Completed',
    });
  }

  // ── Pregnancy follow-up (15) ──
  const betaStatus = ['Positive', 'Positive', 'Negative', 'Positive', 'Follow-up Required', 'Positive',
    'Negative', 'Positive', 'Negative', 'Positive', 'Awaiting Test', 'Awaiting Test'];
  for (var i = 0; i < 12; i++) {
    final st = betaStatus[i];
    final pos = st == 'Positive';
    final betaDate = d(cycleStart[i] + (stageIdx[i] == 8 ? 32 : 44));
    tables['pregnancy']!.add({
      'coupleId': cpl(i), 'transferId': id('ETR', i), 'betaDate': betaDate,
      'betaValue': st == 'Awaiting Test' ? null : (pos ? rd(180, 900, 0) : (st == 'Negative' ? rd(0.5, 4, 1) : rd(20, 60, 0))),
      'repeatBeta': null, 'betaStatus': st,
      'gestSac': 'Not yet assessed', 'fetalHeart': 'Not yet assessed',
      'pregnancyStatus': pos ? 'Biochemical' : 'Not applicable',
      'outcome': '$demo Result entered by lab; reviewed by doctor.',
    });
  }
  for (final i in [0, 1, 3]) {
    tables['pregnancy']!.add({
      'coupleId': cpl(i), 'transferId': id('ETR', i), 'betaDate': d(cycleStart[i] + 34),
      'betaValue': rd(400, 1500, 0), 'repeatBeta': rd(1600, 4000, 0), 'betaStatus': 'Positive',
      'usgDate': d(cycleStart[i] + 50), 'gestSac': 'Seen', 'fetalHeart': i == 3 ? 'Not yet assessed' : 'Present',
      'pregnancyStatus': i == 3 ? 'Ongoing' : 'Clinical Pregnancy',
      'outcome': '$demo Follow-up scan recorded by doctor.',
    });
  }

  // ── Cycle outcomes (10) ──
  const outc = ['Clinical Pregnancy', 'Clinical Pregnancy', 'Negative Pregnancy Test', 'Positive Pregnancy Test',
    'Cycle Completed', 'Positive Pregnancy Test', 'Negative Pregnancy Test', 'Positive Pregnancy Test',
    'Negative Pregnancy Test', 'Positive Pregnancy Test'];
  for (var i = 0; i < 10; i++) {
    final neg = outc[i].startsWith('Negative');
    tables['outcomes']!.add({
      'coupleId': cpl(i), 'cycleId': cyc(i), 'date': d(cycleStart[i] + 34), 'outcome': outc[i],
      'doctorNotes': '$demo Outcome documented by treating doctor.',
      'reattempt': neg ? 'Yes' : 'No',
      'reattemptNotes': neg ? '$demo FET with vitrified embryo discussed – decision by doctor & couple.' : '',
      'plannedDate': neg ? d(rnd(20, 50)) : null,
    });
  }

  // ── Cryobank (20) ──
  for (var i = 0; i < 20; i++) {
    final type = i < 12 ? 'Embryo' : (i < 16 ? 'Oocyte' : 'Semen');
    final c = i < 12 ? i % 10 : (i < 16 ? 20 + i - 12 : 15 + i - 16);
    final renewal = i % 6 == 0 ? rnd(-10, 25) : rnd(40, 330);
    tables['cryobank']!.add({
      'coupleId': cpl(c),
      'sampleRef': type == 'Embryo' ? id('EMB', i * 3 + 1) : (type == 'Oocyte' ? 'OOC-V${100 + i}' : id('SMP', 15 + i - 16)),
      'sampleType': type, 'freezeDate': d(-rnd(30, 400)),
      'tank': 'T${1 + i % 4}', 'canister': 'C${1 + (i * 5) % 6}', 'goblet': 'G${1 + i % 3}',
      'cane': 'Cane ${1 + i % 4}', 'straw': 'S${1 + i % 5} (${pick(['blue', 'green', 'yellow', 'white'])})',
      'status': i == 7 ? 'Thawed' : 'Stored', 'renewalDate': d(renewal),
      'consentStatus': renewal < 0 ? 'Expired' : (renewal < 30 ? 'Renewal Due' : 'Valid'),
      'notes': '$demo Vitrified using closed carrier system.',
    });
  }

  // ── Consents ──
  const cTypesConsent = ['General Treatment Consent', 'IVF / ICSI Consent', 'Embryo Freezing Consent',
    'Storage Renewal Consent'];
  for (var i = 0; i < 30; i++) {
    for (var k = 0; k < (i < 12 ? 3 : 1); k++) {
      final st = (i + k) % 9 == 4 ? 'Pending' : ((i + k) % 11 == 7 ? 'Expired' : 'Signed');
      tables['consents']!.add({
        'coupleId': cpl(i), 'type': cTypesConsent[k + (i % 2 == 1 && k == 2 ? 1 : 0)], 'status': st,
        'signedDate': st == 'Pending' ? null : d(-rnd(10, 200)),
        'expiryDate': st == 'Expired' ? d(-rnd(1, 30)) : d(rnd(60, 365)),
        'document': st == 'Pending' ? '' : 'DEMO_Consent_${cpl(i)}_$k.pdf (simulated)',
        'witness': 'Neha Shinde (Counsellor – demo)',
        'history': '$demo Created ${st == 'Pending' ? '– awaiting signature' : '– signed copy on file'}',
      });
    }
  }

  // ── Appointments (40): 16 today ──
  const aTypes = ['IVF Consultation', 'Follow-up', 'Ultrasound', 'OPU', 'Embryo Transfer', 'Beta hCG Test', 'Counselling'];
  for (var i = 0; i < 40; i++) {
    final off = i < 16 ? 0 : (i < 30 ? rnd(1, 21) : -rnd(1, 20));
    final status = off < 0 ? pick(['Completed', 'Completed', 'No Show', 'Cancelled'])
        : (off == 0 && i < 5 ? pick(['Checked In', 'Completed']) : 'Scheduled');
    tables['appointments']!.add({
      'coupleId': cpl((i * 7) % 30), 'doctorId': doc(i), 'date': d(off),
      'time': hhmm(9 + (i % 8), (i % 2) * 30), 'type': aTypes[i % aTypes.length], 'status': status,
      'notes': '$demo',
    });
  }

  // ── Packages ──
  const pk = [
    ['IVF Standard Package', 165000, 'Consultations, stimulation monitoring, OPU, conventional IVF, embryo culture to Day 5, one fresh transfer'],
    ['ICSI Premium Package', 215000, 'Everything in IVF Standard + ICSI, extended culture, first year cryostorage'],
    ['FET Cycle Package', 65000, 'Endometrial preparation monitoring, thawing, embryo transfer'],
    ['Fertility Assessment Package', 12500, 'Couple consultation, hormone panel, semen analysis, baseline ultrasound'],
    ['Embryo Freezing Package', 35000, 'Vitrification of embryos + 1 year storage'],
    ['Annual Cryostorage Renewal', 18000, 'Storage renewal for 12 months'],
  ];
  for (final p in pk) {
    tables['packages']!.add({'name': '${p[0]}', 'price': p[1], 'inclusions': '$demo ${p[2]}', 'status': 'Active'});
  }

  // ── Invoices (30) ──
  for (var i = 0; i < 30; i++) {
    final pIdx = i < 20 ? (cTypes[i] == 'IVF' ? 0 : (cTypes[i] == 'ICSI' ? 1 : 2)) : 3;
    final base = pk[pIdx][1] as int;
    final inv = <String, dynamic>{
      'coupleId': cpl(i), 'date': d(-rnd(0, 170)), 'packageId': id('PKG', pIdx), 'packageAmt': base,
      'icsiAmt': pIdx == 1 ? 0 : (i % 5 == 0 ? 25000 : 0), 'opuAmt': 0,
      'embryologyAmt': pIdx < 2 ? 15000 : 0, 'freezingAmt': i % 3 == 0 ? 35000 : 0,
      'storageAmt': i % 4 == 0 ? 18000 : 0, 'consultAmt': 1500, 'medicationAmt': pIdx < 2 ? rnd(30, 80) * 1000 : 0,
      'discount': i % 6 == 0 ? 10000 : 0, 'paymentMode': pick(['Cash', 'UPI (simulated)', 'Card (simulated)']),
    };
    final total = computeInvoiceTotal(inv);
    inv['total'] = total;
    inv['paid'] = i % 5 == 1 ? 0 : (i % 3 == 2 ? (total * 0.5).round() : total);
    inv['status'] = invoiceStatus(inv);
    tables['invoices']!.add(inv);
  }

  // Assign IDs + DEMO marker.
  tables.forEach((k, list) {
    final def = entityByKey[k]!;
    for (var i = 0; i < list.length; i++) {
      list[i] = {'id': id(def.idPrefix, i), ...list[i], '_demo': true};
    }
  });

  final activity = <Rec>[
    {'at': '${d(0)}T09:12', 'text': 'Embryo EMB-0013 graded 4AB (sample record)', 'icon': 'embryo'},
    {'at': '${d(0)}T08:55', 'text': 'OPU-0014 scheduled for CPL-0014', 'icon': 'opu'},
    {'at': '${d(0)}T08:30', 'text': 'Beta hCG result recorded for PRG-0004', 'icon': 'pregnancy'},
    {'at': '${d(-1)}T17:40', 'text': 'Invoice INV-0012 – partial payment recorded', 'icon': 'billing'},
    {'at': '${d(-1)}T15:05', 'text': 'Cryobank renewal reminder raised for CRY-0001', 'icon': 'cryo'},
    {'at': '${d(-1)}T11:20', 'text': 'New couple registered – CPL-0030', 'icon': 'people'},
  ];
  return SeedData(tables, activity);
}

const invoiceChargeKeys = [
  'packageAmt', 'icsiAmt', 'opuAmt', 'embryologyAmt', 'freezingAmt', 'storageAmt', 'consultAmt', 'medicationAmt',
];

int _n(dynamic v) => v is num ? v.round() : (int.tryParse('${v ?? ''}') ?? 0);

int computeInvoiceTotal(Map<String, dynamic> inv) {
  var sum = 0;
  for (final k in invoiceChargeKeys) {
    sum += _n(inv[k]);
  }
  final total = sum - _n(inv['discount']);
  return total < 0 ? 0 : total;
}

String invoiceStatus(Map<String, dynamic> inv) {
  final total = _n(inv['total']);
  final paid = _n(inv['paid']);
  if (paid <= 0 && total > 0) return 'Pending';
  if (paid >= total) return 'Paid';
  return 'Partially Paid';
}
