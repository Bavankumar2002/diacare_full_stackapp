class PatientRequestItem {
  final String id;
  final String patientName;
  final String patientPhone;
  final int age;
  final String gender;
  final String symptoms;
  final String requestedSlot;
  final String urgency;
  final String createdAt;
  final String scheduledDate;
  final String scheduledStartTime;
  final String scheduledEndTime;
  final String scheduledLabel;
  String status; // Pending, Accepted, Declined

  PatientRequestItem({
    required this.id,
    required this.patientName,
    this.patientPhone = '',
    required this.age,
    required this.gender,
    required this.symptoms,
    required this.requestedSlot,
    required this.urgency,
    this.createdAt = '',
    this.scheduledDate = '',
    this.scheduledStartTime = '',
    this.scheduledEndTime = '',
    this.scheduledLabel = '',
    this.status = 'Pending',
  });

  factory PatientRequestItem.fromJson(Map<String, dynamic> json) {
    return PatientRequestItem(
      id: json['id']?.toString() ?? '',
      patientName: (json['patient_name']?.toString().trim().isNotEmpty ?? false)
          ? json['patient_name'].toString().trim()
          : 'Patient',
      patientPhone: json['patient_phone']?.toString() ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: (json['gender']?.toString().trim().isNotEmpty ?? false)
          ? json['gender'].toString().trim()
          : 'Not specified',
      symptoms: json['symptoms']?.toString() ?? '',
      requestedSlot: json['requested_slot']?.toString() ?? '',
      urgency: json['urgency']?.toString() ?? 'Normal',
      createdAt: json['created_at']?.toString() ?? '',
      scheduledDate: json['scheduled_date']?.toString() ?? '',
      scheduledStartTime: json['scheduled_start_time']?.toString() ?? '',
      scheduledEndTime: json['scheduled_end_time']?.toString() ?? '',
      scheduledLabel: json['scheduled_label']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
    );
  }
}

class AppointmentItem {
  final String id;
  final String patientName;
  final String patientPhone;
  final int age;
  final String timeSlot;
  final String dateLabel;
  final String visitType; // In-Person, Video
  final String chiefComplaint;
  final String scheduledLabel;
  String status; // Scheduled, Completed, Cancelled

  AppointmentItem({
    required this.id,
    required this.patientName,
    this.patientPhone = '',
    required this.age,
    required this.timeSlot,
    required this.dateLabel,
    required this.visitType,
    required this.chiefComplaint,
    this.scheduledLabel = '',
    this.status = 'Scheduled',
  });

  factory AppointmentItem.fromJson(Map<String, dynamic> json) {
    return AppointmentItem(
      id: json['id']?.toString() ?? '',
      patientName: (json['patient_name']?.toString().trim().isNotEmpty ?? false)
          ? json['patient_name'].toString().trim()
          : 'Patient',
      patientPhone: json['patient_phone']?.toString() ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      timeSlot: json['time_slot']?.toString() ?? '',
      dateLabel: json['date_label']?.toString() ?? 'Scheduled',
      visitType: json['visit_type']?.toString() ?? 'In-Person',
      chiefComplaint: json['chief_complaint']?.toString() ?? '',
      scheduledLabel: json['scheduled_label']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Scheduled',
    );
  }
}

class PatientHistoryItem {
  final String id;
  final String patientName;
  final int age;
  final String lastVisit;
  final String diagnosis;
  final String prescriptionSummary;
  final String sugarReading;

  PatientHistoryItem({
    required this.id,
    required this.patientName,
    required this.age,
    required this.lastVisit,
    required this.diagnosis,
    required this.prescriptionSummary,
    required this.sugarReading,
  });

  factory PatientHistoryItem.fromJson(Map<String, dynamic> json) {
    return PatientHistoryItem(
      id: (json['id'] ?? '').toString(),
      patientName: (json['patient_name'] ?? 'Patient').toString(),
      age: int.tryParse((json['age'] ?? '0').toString()) ?? 0,
      lastVisit: (json['last_visit'] ?? '').toString(),
      diagnosis: (json['diagnosis'] ?? 'General Consultation').toString(),
      prescriptionSummary:
          (json['prescription_summary'] ?? 'No active medications recorded')
              .toString(),
      sugarReading: (json['sugar_reading'] ?? 'No reading logged').toString(),
    );
  }
}

class DoctorNotificationItem {
  final String id;
  final String title;
  final String message;
  final String timeAgo;
  final String category;
  bool isRead;

  DoctorNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.category,
    this.isRead = false,
  });
}

class DoctorSampleData {
  static List<PatientRequestItem> initialRequests() => [
        PatientRequestItem(
          id: 'REQ-101',
          patientName: 'Aarav Sharma',
          age: 46,
          gender: 'Male',
          symptoms: 'Fasting glucose 186 mg/dL, mild dizziness since morning',
          requestedSlot: 'Today, 10:30 AM',
          urgency: 'High',
        ),
        PatientRequestItem(
          id: 'REQ-102',
          patientName: 'Priya Nair',
          age: 34,
          gender: 'Female',
          symptoms: 'Follow-up for HbA1c report review & diet plan update',
          requestedSlot: 'Today, 11:45 AM',
          urgency: 'Normal',
        ),
        PatientRequestItem(
          id: 'REQ-103',
          patientName: 'Ramesh Patel',
          age: 58,
          gender: 'Male',
          symptoms: 'Tingling sensation in feet, post-meal sugar 215 mg/dL',
          requestedSlot: 'Today, 06:15 PM',
          urgency: 'High',
        ),
        PatientRequestItem(
          id: 'REQ-104',
          patientName: 'Sneha Kulkarni',
          age: 29,
          gender: 'Female',
          symptoms: 'Routine quarterly consultation & medication refill',
          requestedSlot: 'Tomorrow, 09:30 AM',
          urgency: 'Normal',
        ),
      ];

  static List<AppointmentItem> initialAppointments() => [
        AppointmentItem(
          id: 'APT-201',
          patientName: 'Vikram Mehta',
          age: 52,
          timeSlot: '09:30 AM',
          dateLabel: 'Today',
          visitType: 'In-Person',
          chiefComplaint: 'Type 2 Diabetes quarterly checkup',
          status: 'Completed',
        ),
        AppointmentItem(
          id: 'APT-202',
          patientName: 'Ananya Deshmukh',
          age: 41,
          timeSlot: '10:15 AM',
          dateLabel: 'Today',
          visitType: 'Video',
          chiefComplaint: 'Morning hypoglycemia episodes',
          status: 'Scheduled',
        ),
        AppointmentItem(
          id: 'APT-203',
          patientName: 'Suresh Iyer',
          age: 63,
          timeSlot: '05:30 PM',
          dateLabel: 'Today',
          visitType: 'In-Person',
          chiefComplaint: 'Blood pressure & glucose monitoring review',
          status: 'Scheduled',
        ),
        AppointmentItem(
          id: 'APT-204',
          patientName: 'Kavita Joshi',
          age: 38,
          timeSlot: '07:00 PM',
          dateLabel: 'Tomorrow',
          visitType: 'Video',
          chiefComplaint: 'Gestational diabetes dietary guidance',
          status: 'Scheduled',
        ),
      ];

  static List<PatientHistoryItem> initialHistory() => [
        PatientHistoryItem(
          id: 'HIS-301',
          patientName: 'Vikram Mehta',
          age: 52,
          lastVisit: '12 Dec 2026',
          diagnosis: 'Type 2 Diabetes Mellitus (Controlled)',
          prescriptionSummary: 'Metformin 500mg BD, Glimepiride 1mg OD',
          sugarReading: '118 mg/dL (Fasting)',
        ),
        PatientHistoryItem(
          id: 'HIS-302',
          patientName: 'Meera Krishnan',
          age: 49,
          lastVisit: '08 Dec 2026',
          diagnosis: 'Pre-diabetes & Dyslipidemia',
          prescriptionSummary: 'Lifestyle modification, Atorvastatin 10mg HS',
          sugarReading: '106 mg/dL (Fasting)',
        ),
        PatientHistoryItem(
          id: 'HIS-303',
          patientName: 'Rajesh Verma',
          age: 61,
          lastVisit: '02 Dec 2026',
          diagnosis: 'Type 2 Diabetes with Mild Neuropathy',
          prescriptionSummary: 'Metformin SR 1000mg, Methylcobalamin 1500mcg',
          sugarReading: '154 mg/dL (Post-meal)',
        ),
      ];

  static List<DoctorNotificationItem> initialNotifications() => [
        DoctorNotificationItem(
          id: 'NOT-1',
          title: 'Urgent Consultation Request',
          message: 'Aarav Sharma reported fasting glucose of 186 mg/dL.',
          timeAgo: '10 mins ago',
          category: 'Alert',
        ),
        DoctorNotificationItem(
          id: 'NOT-2',
          title: 'Upcoming Video Consultation',
          message: 'Ananya Deshmukh is scheduled for 10:15 AM today.',
          timeAgo: '35 mins ago',
          category: 'Appointment',
        ),
        DoctorNotificationItem(
          id: 'NOT-3',
          title: 'Profile Verified',
          message: 'Your DiaCare Doctor consultation profile is active.',
          timeAgo: '2 hours ago',
          category: 'System',
          isRead: true,
        ),
      ];
}
