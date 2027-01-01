class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role; // OPS_ADMIN, SUPERVISOR, PROMOTER

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class ProjectModel {
  final int id;
  final String? projectCode;
  final String name;
  final String clientName;
  final String status;
  final String? startDate;
  final String? endDate;
  final List<String> activeDates;

  ProjectModel({
    required this.id,
    this.projectCode,
    required this.name,
    required this.clientName,
    required this.status,
    this.startDate,
    this.endDate,
    this.activeDates = const [],
  });

  String get displayCode =>
      (projectCode?.trim().isNotEmpty ?? false) ? projectCode!.trim() : '#$id';

  static List<String> parseActiveDates(dynamic raw) {
    if (raw is! List) return const [];
    final set = <String>{};
    for (final item in raw) {
      final str = item?.toString().trim() ?? '';
      if (str.isEmpty) continue;
      set.add(str.contains('T') ? str.split('T').first : str);
    }
    return set.toList()..sort();
  }

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    String? normDate(dynamic v) {
      final s = v?.toString().trim() ?? '';
      if (s.isEmpty) return null;
      return s.contains('T') ? s.split('T').first : s;
    }

    final rawCode = json['project_code']?.toString().trim();
    return ProjectModel(
      id: json['id'] as int,
      projectCode: (rawCode != null && rawCode.isNotEmpty) ? rawCode : null,
      name: json['name'] as String,
      clientName: json['client_name'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      startDate: normDate(json['start_date']),
      endDate: normDate(json['end_date']),
      activeDates: parseActiveDates(json['active_dates']),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class StoreModel {
  final int id;
  final String storeName;
  final String retailer;
  final String emirate;
  final String? customerCode;
  final String? chain;
  final String? city;
  final String? smnContact;
  final String? merchandiserLead;
  final String? branchCode;
  final String? contactPerson;
  final String? contactPhone;

  StoreModel({
    required this.id,
    required this.storeName,
    required this.retailer,
    required this.emirate,
    this.customerCode,
    this.chain,
    this.city,
    this.smnContact,
    this.merchandiserLead,
    this.branchCode,
    this.contactPerson,
    this.contactPhone,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: json['id'] as int,
      storeName: json['store_name'] as String,
      retailer: json['retailer'] as String,
      emirate: json['emirate'] as String,
      customerCode: json['customer_code'] as String?,
      chain: json['chain'] as String?,
      city: json['city'] as String?,
      smnContact: json['smn_contact'] as String?,
      merchandiserLead: json['merchandiser_lead'] as String?,
      branchCode: json['branch_code'] as String?,
      contactPerson: json['contact_person'] as String?,
      contactPhone: json['contact_phone'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoreModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class PromoterModel {
  final int id;
  final String name;
  final String phone;
  final String? nationality;

  PromoterModel({
    required this.id,
    required this.name,
    required this.phone,
    this.nationality,
  });

  factory PromoterModel.fromJson(Map<String, dynamic> json) {
    return PromoterModel(
      id: json['id'] as int,
      name: json['name'] as String,
      phone: json['phone'] as String,
      nationality: json['nationality'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PromoterModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class LivePromoterShift {
  final int scheduleId;
  final int promoterId;
  final String promoterName;
  final String promoterPhone;
  final String startTime;
  final String endTime;
  final String? breakTimings;
  final String status;
  final bool promoterReached;
  final String? reachedAt;
  final int? reachedBy;
  final String? arrivalNote;

  LivePromoterShift({
    required this.scheduleId,
    required this.promoterId,
    required this.promoterName,
    required this.promoterPhone,
    required this.startTime,
    required this.endTime,
    this.breakTimings,
    required this.status,
    this.promoterReached = false,
    this.reachedAt,
    this.reachedBy,
    this.arrivalNote,
  });

  factory LivePromoterShift.fromJson(Map<String, dynamic> json) {
    return LivePromoterShift(
      scheduleId: json['schedule_id'] as int,
      promoterId: json['promoter_id'] as int,
      promoterName: json['promoter_name'] as String,
      promoterPhone: json['promoter_phone'] as String? ?? '',
      startTime: json['start_time'] as String,
      endTime: json['end_time'] as String,
      breakTimings: json['break_timings'] as String?,
      status: json['status'] as String? ?? 'SCHEDULED',
      promoterReached: json['promoter_reached'] == true,
      reachedAt: json['reached_at']?.toString(),
      reachedBy: (json['reached_by'] as num?)?.toInt(),
      arrivalNote: json['arrival_note']?.toString(),
    );
  }
}

class LiveProjectStore {
  final int projectId;
  final String? projectCode;
  final String projectName;
  final List<LivePromoterShift> promoters;

  LiveProjectStore({
    required this.projectId,
    this.projectCode,
    required this.projectName,
    required this.promoters,
  });

  factory LiveProjectStore.fromJson(Map<String, dynamic> json) {
    final code = json['project_code']?.toString().trim();
    return LiveProjectStore(
      projectId: json['project_id'] as int,
      projectCode: (code != null && code.isNotEmpty) ? code : null,
      projectName: json['project_name'] as String,
      promoters: (json['promoters'] as List<dynamic>)
          .map((p) => LivePromoterShift.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LiveStoreHub {
  final int storeId;
  final String storeName;
  final String retailer;
  final String emirate;
  final String? branchCode;
  final String? storeContactPhone;
  final int supervisorId;
  final String supervisorName;
  final String supervisorPhone;
  final List<LiveProjectStore> projects;

  LiveStoreHub({
    required this.storeId,
    required this.storeName,
    required this.retailer,
    required this.emirate,
    this.branchCode,
    this.storeContactPhone,
    required this.supervisorId,
    required this.supervisorName,
    required this.supervisorPhone,
    required this.projects,
  });

  factory LiveStoreHub.fromJson(Map<String, dynamic> json) {
    return LiveStoreHub(
      storeId: json['store_id'] as int,
      storeName: json['store_name'] as String,
      retailer: json['retailer'] as String,
      emirate: json['emirate'] as String,
      branchCode: json['branch_code'] as String?,
      storeContactPhone: json['store_contact_phone'] as String?,
      supervisorId: json['supervisor_id'] as int,
      supervisorName: json['supervisor_name'] as String,
      supervisorPhone: json['supervisor_phone'] as String? ?? '',
      projects: (json['projects'] as List<dynamic>)
          .map((p) => LiveProjectStore.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LogisticsDropItem {
  final int id;
  final int projectId;
  final String projectName;
  final int storeId;
  final String storeName;
  final String emirate;
  final String supervisorName;
  final String scheduledDate;
  final String itemsManifest;
  final String status; // PENDING, DELIVERED

  LogisticsDropItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.storeId,
    required this.storeName,
    required this.emirate,
    required this.supervisorName,
    required this.scheduledDate,
    required this.itemsManifest,
    required this.status,
  });

  factory LogisticsDropItem.fromJson(Map<String, dynamic> json) {
    return LogisticsDropItem(
      id: json['id'] as int,
      projectId: json['project_id'] as int,
      projectName: json['project_name'] as String? ?? '',
      storeId: json['store_id'] as int,
      storeName: json['store_name'] as String? ?? '',
      emirate: json['emirate'] as String? ?? '',
      supervisorName: json['supervisor_name'] as String? ?? '',
      scheduledDate: json['scheduled_drop_date'] as String? ?? '',
      itemsManifest: json['items_manifest'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING',
    );
  }
}

class LogisticsCollectionItem {
  final int id;
  final int projectId;
  final String projectName;
  final int storeId;
  final String storeName;
  final String emirate;
  final String supervisorName;
  final String scheduledDate;
  final String itemsToCollect;
  final String status; // PENDING, COLLECTED

  LogisticsCollectionItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.storeId,
    required this.storeName,
    required this.emirate,
    required this.supervisorName,
    required this.scheduledDate,
    required this.itemsToCollect,
    required this.status,
  });

  factory LogisticsCollectionItem.fromJson(Map<String, dynamic> json) {
    return LogisticsCollectionItem(
      id: json['id'] as int,
      projectId: json['project_id'] as int,
      projectName: json['project_name'] as String? ?? '',
      storeId: json['store_id'] as int,
      storeName: json['store_name'] as String? ?? '',
      emirate: json['emirate'] as String? ?? '',
      supervisorName: json['supervisor_name'] as String? ?? '',
      scheduledDate: json['scheduled_collection_date'] as String? ?? '',
      itemsToCollect: json['items_to_collect'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING',
    );
  }
}

class BadgeModel {
  final int id;
  final String promoterName;
  final int? promoterId;
  final int projectId;
  final String? projectCode;
  final String projectName;
  final int storeId;
  final String storeName;
  final String retailer;
  final String? customerCode;
  final String emirate;
  final String status;
  final String submittedBy;
  final String? badgeNumber;
  final String? notes;
  final String createdAt;

  BadgeModel({
    required this.id,
    required this.promoterName,
    this.promoterId,
    required this.projectId,
    this.projectCode,
    required this.projectName,
    required this.storeId,
    required this.storeName,
    required this.retailer,
    this.customerCode,
    required this.emirate,
    required this.status,
    required this.submittedBy,
    this.badgeNumber,
    this.notes,
    required this.createdAt,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    final code = json['project_code']?.toString().trim();
    return BadgeModel(
      id: json['id'] as int,
      promoterName: json['promoter_name'] as String,
      promoterId: json['promoter_id'] as int?,
      projectId: json['project_id'] as int,
      projectCode: (code != null && code.isNotEmpty) ? code : null,
      projectName: json['project_name'] as String? ?? 'Campaign',
      storeId: json['store_id'] as int,
      storeName: json['store_name'] as String? ?? 'Store',
      retailer: json['retailer'] as String? ?? '',
      customerCode: json['customer_code'] as String?,
      emirate: json['emirate'] as String? ?? 'Dubai',
      status: json['status'] as String? ?? 'Documents ready for collection',
      submittedBy: json['submitted_by'] as String? ?? 'Operations',
      badgeNumber: json['badge_number'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class StoreDailyStatusModel {
  final int id;
  final int projectId;
  final int storeId;
  final String shiftDate;
  final String status; // NOT_STARTED, LIVE, ISSUE
  final bool isLive;
  final String? notes;
  final int? updatedBy;
  final String? updatedAt;

  const StoreDailyStatusModel({
    required this.id,
    required this.projectId,
    required this.storeId,
    required this.shiftDate,
    required this.status,
    required this.isLive,
    this.notes,
    this.updatedBy,
    this.updatedAt,
  });

  factory StoreDailyStatusModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['shift_date']?.toString() ?? '';
    return StoreDailyStatusModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      projectId: (json['project_id'] as num?)?.toInt() ?? 0,
      storeId: (json['store_id'] as num?)?.toInt() ?? 0,
      shiftDate: rawDate.contains('T') ? rawDate.split('T').first : rawDate,
      status: (json['status']?.toString().trim().isNotEmpty ?? false)
          ? json['status'].toString().trim().toUpperCase()
          : 'NOT_STARTED',
      isLive: json['is_live'] == true,
      notes: json['notes']?.toString(),
      updatedBy: (json['updated_by'] as num?)?.toInt(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class EvaluationModel {
  final int id;
  final int projectId;
  final String projectName;
  final int storeId;
  final String storeName;
  final int promoterId;
  final String promoterName;
  final int supervisorId;
  final String supervisorName;
  final String visitDate;
  final int groomingScore;
  final int pitchScore;
  final int engagementScore;
  final int punctualityScore;
  final double overallRating;
  final String? feedbackNotes;
  final String? createdAt;

  const EvaluationModel({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.storeId,
    required this.storeName,
    required this.promoterId,
    required this.promoterName,
    required this.supervisorId,
    required this.supervisorName,
    required this.visitDate,
    required this.groomingScore,
    required this.pitchScore,
    required this.engagementScore,
    required this.punctualityScore,
    required this.overallRating,
    this.feedbackNotes,
    this.createdAt,
  });

  factory EvaluationModel.fromJson(Map<String, dynamic> json) {
    final s = json['stores'] is Map ? json['stores'] as Map : const {};
    final p = json['projects'] is Map ? json['projects'] as Map : const {};
    final pr = json['promoters'] is Map ? json['promoters'] as Map : const {};
    final u = json['users'] is Map ? json['users'] as Map : const {};
    final rawDate = json['visit_date']?.toString() ?? '';
    return EvaluationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      projectId: (json['project_id'] as num?)?.toInt() ?? 0,
      projectName: p['name']?.toString() ?? json['project_name']?.toString() ?? 'Campaign',
      storeId: (json['store_id'] as num?)?.toInt() ?? 0,
      storeName: s['store_name']?.toString() ?? json['store_name']?.toString() ?? 'Store',
      promoterId: (json['promoter_id'] as num?)?.toInt() ?? 0,
      promoterName: pr['name']?.toString() ?? json['promoter_name']?.toString() ?? 'Promoter',
      supervisorId: (json['supervisor_id'] as num?)?.toInt() ?? 0,
      supervisorName: u['name']?.toString() ?? json['supervisor_name']?.toString() ?? 'Supervisor',
      visitDate: rawDate.contains('T') ? rawDate.split('T').first : rawDate,
      groomingScore: (json['grooming_score'] as num?)?.toInt() ?? 0,
      pitchScore: (json['pitch_score'] as num?)?.toInt() ?? 0,
      engagementScore: (json['engagement_score'] as num?)?.toInt() ?? 0,
      punctualityScore: (json['punctuality_score'] as num?)?.toInt() ?? 0,
      overallRating: (json['overall_rating'] as num?)?.toDouble() ?? 0.0,
      feedbackNotes: json['feedback_notes']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PromoterReplacementModel {
  final int id;
  final int projectId;
  final String? projectCode;
  final String projectName;
  final int storeId;
  final String storeName;
  final String emirate;
  final int? oldPromoterId;
  final String oldPromoterName;
  final int? newPromoterId;
  final String newPromoterName;
  final String replacementPhase; // BEFORE_START, DURING_PROJECT
  final String effectiveDate;
  final String? reason;
  final int shiftsUpdatedCount;
  final int? badgeId;
  final int? replacedByUserId;
  final String replacedByName;
  final String createdAt;

  const PromoterReplacementModel({
    required this.id,
    required this.projectId,
    this.projectCode,
    required this.projectName,
    required this.storeId,
    required this.storeName,
    required this.emirate,
    this.oldPromoterId,
    required this.oldPromoterName,
    this.newPromoterId,
    required this.newPromoterName,
    required this.replacementPhase,
    required this.effectiveDate,
    this.reason,
    this.shiftsUpdatedCount = 0,
    this.badgeId,
    this.replacedByUserId,
    required this.replacedByName,
    required this.createdAt,
  });

  factory PromoterReplacementModel.fromJson(Map<String, dynamic> json) {
    final s = json['stores'] is Map ? json['stores'] as Map : const {};
    final p = json['projects'] is Map ? json['projects'] as Map : const {};
    final rawDate = json['effective_date']?.toString() ?? '';
    final code = p['project_code']?.toString().trim() ?? json['project_code']?.toString().trim();
    return PromoterReplacementModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      projectId: (json['project_id'] as num?)?.toInt() ?? 0,
      projectCode: (code != null && code.isNotEmpty) ? code : null,
      projectName: p['name']?.toString() ?? json['project_name']?.toString() ?? 'Campaign',
      storeId: (json['store_id'] as num?)?.toInt() ?? 0,
      storeName: s['store_name']?.toString() ?? json['store_name']?.toString() ?? 'Store',
      emirate: s['emirate']?.toString() ?? json['emirate']?.toString() ?? '',
      oldPromoterId: (json['old_promoter_id'] as num?)?.toInt(),
      oldPromoterName: json['old_promoter_name']?.toString() ?? 'Previous promoter',
      newPromoterId: (json['new_promoter_id'] as num?)?.toInt(),
      newPromoterName: json['new_promoter_name']?.toString() ?? 'Replacement promoter',
      replacementPhase:
          (json['replacement_phase']?.toString().trim().isNotEmpty ?? false)
              ? json['replacement_phase'].toString().trim().toUpperCase()
              : 'DURING_PROJECT',
      effectiveDate: rawDate.contains('T') ? rawDate.split('T').first : rawDate,
      reason: json['reason']?.toString(),
      shiftsUpdatedCount: (json['shifts_updated_count'] as num?)?.toInt() ?? 0,
      badgeId: (json['badge_id'] as num?)?.toInt(),
      replacedByUserId: (json['replaced_by_user_id'] as num?)?.toInt(),
      replacedByName: json['replaced_by_name']?.toString() ?? 'Operations',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class ProjectAssignmentStats {
  final Map<int, Set<int>> storeIdsByProject;
  final Map<int, Set<int>> promoterIdsByProject;

  const ProjectAssignmentStats({
    required this.storeIdsByProject,
    required this.promoterIdsByProject,
  });
}

