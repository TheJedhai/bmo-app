class CodingProject {
  final int id;
  final String name;
  final String primaryPath;
  final List<String> extraPaths;
  final String permissionMode;
  final List<String> allowRules;
  final List<String> denyRules;
  final String? knowledge;

  /// Branch base do projeto (só leitura no app).
  final String? baseBranch;

  /// Switch "Modelo local": conversa e tarefas do projeto no Mac.
  final bool localModel;

  /// Tarefas no modelo local rodam `agora` ou à `noite`.
  final String localWhen;

  /// Quem confere os passos no modelo local: `flash` (DeepSeek) ou `local`.
  final String localReviewer;

  final String createdAt;
  final String updatedAt;

  const CodingProject({
    required this.id,
    required this.name,
    required this.primaryPath,
    required this.extraPaths,
    required this.permissionMode,
    required this.allowRules,
    required this.denyRules,
    this.knowledge,
    this.baseBranch,
    this.localModel = false,
    this.localWhen = 'agora',
    this.localReviewer = 'flash',
    required this.createdAt,
    required this.updatedAt,
  });

  factory CodingProject.fromJson(Map<String, dynamic> json) {
    return CodingProject(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      primaryPath: json['primary_path'] as String? ?? '',
      extraPaths: (json['extra_paths'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      permissionMode: json['permission_mode'] as String? ?? 'default',
      allowRules: (json['allow_rules'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      denyRules: (json['deny_rules'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      knowledge: json['knowledge'] as String?,
      baseBranch: json['base_branch'] as String?,
      localModel: json['local_model'] == true,
      localWhen: json['local_when'] as String? ?? 'agora',
      localReviewer: json['local_reviewer'] as String? ?? 'flash',
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'primary_path': primaryPath,
      'extra_paths': extraPaths,
      'permission_mode': permissionMode,
      'allow_rules': allowRules,
      'deny_rules': denyRules,
      if (knowledge != null) 'knowledge': knowledge,
    };
  }

  CodingProject copyWith({
    int? id,
    String? name,
    String? primaryPath,
    List<String>? extraPaths,
    String? permissionMode,
    List<String>? allowRules,
    List<String>? denyRules,
    String? knowledge,
    String? baseBranch,
    bool? localModel,
    String? localWhen,
    String? localReviewer,
    String? createdAt,
    String? updatedAt,
  }) {
    return CodingProject(
      id: id ?? this.id,
      name: name ?? this.name,
      primaryPath: primaryPath ?? this.primaryPath,
      extraPaths: extraPaths ?? this.extraPaths,
      permissionMode: permissionMode ?? this.permissionMode,
      allowRules: allowRules ?? this.allowRules,
      denyRules: denyRules ?? this.denyRules,
      knowledge: knowledge ?? this.knowledge,
      baseBranch: baseBranch ?? this.baseBranch,
      localModel: localModel ?? this.localModel,
      localWhen: localWhen ?? this.localWhen,
      localReviewer: localReviewer ?? this.localReviewer,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
