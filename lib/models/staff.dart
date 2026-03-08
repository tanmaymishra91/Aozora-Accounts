enum StaffRole { owner, admin, staff }

class Staff {
  final String id;
  final String companyId;
  final String name;
  final String role; // Keep as String for JSON compatibility
  final String pin;
  final String? profilePicturePath;
  final String? phone;
  final String? dob;
  final String? timezone;
  final String? ownerUid;

   Staff({
    required this.id,
    required this.companyId,
    required this.name,
    required this.role,
    required this.pin,
    this.profilePicturePath,
    this.phone,
    this.dob,
    this.timezone,
    this.ownerUid,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'name': name,
      'role': role,
      'pin': pin,
      'profilePicturePath': profilePicturePath,
      'phone': phone,
      'dob': dob,
      'timezone': timezone,
      'ownerUid': ownerUid,
    };
  }

  factory Staff.fromJson(Map<String, dynamic> json) {
    return Staff(
      id: json['id'] ?? '',
      companyId: json['companyId'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'staff',
      pin: json['pin'] ?? '',
      profilePicturePath: json['profilePicturePath'],
      phone: json['phone'],
      dob: json['dob'],
      timezone: json['timezone'],
      ownerUid: json['ownerUid'],
    );
  }

  StaffRole get staffRole {
    switch (role.toLowerCase()) {
      case 'owner': return StaffRole.owner;
      case 'admin': return StaffRole.admin;
      default: return StaffRole.staff;
    }
  }

  bool get isOwnerOrAdmin => staffRole == StaffRole.owner || staffRole == StaffRole.admin;

  Staff copyWith({
    String? name,
    String? pin,
    String? profilePicturePath,
    String? phone,
    String? dob,
    String? timezone,
    String? ownerUid,
  }) {
    return Staff(
      id: id,
      companyId: companyId,
      name: name ?? this.name,
      role: role,
      pin: pin ?? this.pin,
      profilePicturePath: profilePicturePath ?? this.profilePicturePath,
      phone: phone ?? this.phone,
      dob: dob ?? this.dob,
      timezone: timezone ?? this.timezone,
      ownerUid: ownerUid ?? this.ownerUid,
    );
  }
}
