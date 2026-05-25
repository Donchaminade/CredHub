import 'dart:convert';

enum PlatformType { mobile, web, desktop, other }

class Credential {
  const Credential({
    required this.id,
    required this.projectName,
    required this.email,
    required this.password,
    this.url,
    this.username,
    this.storageFolder,
    this.notes,
    this.platform = PlatformType.web,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const [],
  });

  final String id;
  final String projectName;
  final String email;
  final String password;
  final String? url;
  final String? username;
  final String? storageFolder;
  final String? notes;
  final PlatformType platform;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> tags;

  Credential copyWith({
    String? projectName,
    String? email,
    String? password,
    String? url,
    String? username,
    String? storageFolder,
    String? notes,
    PlatformType? platform,
    DateTime? updatedAt,
    List<String>? tags,
  }) {
    return Credential(
      id: id,
      projectName: projectName ?? this.projectName,
      email: email ?? this.email,
      password: password ?? this.password,
      url: url ?? this.url,
      username: username ?? this.username,
      storageFolder: storageFolder ?? this.storageFolder,
      notes: notes ?? this.notes,
      platform: platform ?? this.platform,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectName': projectName,
        'email': email,
        'password': password,
        'url': url,
        'username': username,
        'storageFolder': storageFolder,
        'notes': notes,
        'platform': platform.name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'tags': tags,
      };

  factory Credential.fromJson(Map<String, dynamic> json) => Credential(
        id: json['id'] as String,
        projectName: json['projectName'] as String,
        email: json['email'] as String,
        password: json['password'] as String,
        url: json['url'] as String?,
        username: json['username'] as String?,
        storageFolder: json['storageFolder'] as String?,
        notes: json['notes'] as String?,
        platform: PlatformType.values.firstWhere(
          (p) => p.name == json['platform'],
          orElse: () => PlatformType.other,
        ),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      );

  static String encodeList(List<Credential> list) =>
      jsonEncode(list.map((c) => c.toJson()).toList());

  static List<Credential> decodeList(String raw) {
    if (raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Credential.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  String get platformLabel => switch (platform) {
        PlatformType.mobile => 'Mobile',
        PlatformType.web => 'Web',
        PlatformType.desktop => 'Desktop',
        PlatformType.other => 'Autre',
      };
}
