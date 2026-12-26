class RepairReport {
  final String id;
  final String item;
  final String room;
  final String reportedOn; // yyyy-MM-dd
  final String status;     // Open, In progress, Done
  final String contact;    // Optional for common-area reports

  const RepairReport({
    required this.id,
    required this.item,
    required this.room,
    required this.reportedOn,
    required this.status,
    required this.contact,
  });

  static const List<String> statusFlow = ['Open', 'In progress', 'Done'];

  bool get canAdvance {
    final idx = statusFlow.indexOf(status);
    return idx >= 0 && idx < statusFlow.length - 1;
  }

  String get nextStatus {
    final idx = statusFlow.indexOf(status);
    if (idx >= 0 && idx < statusFlow.length - 1) {
      return statusFlow[idx + 1];
    }
    return status;
  }

  RepairReport copyWith({
    String? id,
    String? item,
    String? room,
    String? reportedOn,
    String? status,
    String? contact,
  }) {
    return RepairReport(
      id: id ?? this.id,
      item: item ?? this.item,
      room: room ?? this.room,
      reportedOn: reportedOn ?? this.reportedOn,
      status: status ?? this.status,
      contact: contact ?? this.contact,
    );
  }
}

/// Five Milestone 1 sample items from Topic 19 brief
final List<RepairReport> initialDummyReports = [
  const RepairReport(
    id: '1',
    item: 'Water heater',
    room: 'Mahallah Ali 3-12',
    reportedOn: '2026-12-01',
    status: 'Open',
    contact: '013-4451189',
  ),
  const RepairReport(
    id: '2',
    item: 'Ceiling fan, level 2',
    room: 'Mahallah Ali 3-12',
    reportedOn: '2026-11-28',
    status: 'In progress',
    contact: '013-4451189',
  ),
  const RepairReport(
    id: '3',
    item: 'Study table lamp',
    room: 'Mahallah Umar 1-04',
    reportedOn: '2026-11-20',
    status: 'Done',
    contact: '017-2201993',
  ),
  const RepairReport(
    id: '4',
    item: 'Cupboard door hinge',
    room: 'Mahallah Umar 2-08',
    reportedOn: '2026-12-03',
    status: 'Open',
    contact: '019-3431122',
  ),
  const RepairReport(
    id: '5',
    item: 'Corridor light, block B',
    room: 'Mahallah Ali common',
    reportedOn: '2026-11-25',
    status: 'In progress',
    contact: '',
  ),
];