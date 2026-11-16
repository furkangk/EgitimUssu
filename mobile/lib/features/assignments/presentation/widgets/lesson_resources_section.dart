import 'dart:io';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/lesson_resources_cubit.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/lesson_resources_state.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

/// M06-1 (P04): Ders kaynakları bölümü — hem öğretmen (ekle/sil) hem öğrenci (görüntüle) ekranlarında.
///
/// Yetki sunucuda zorlanır; [canManage] yalnız arayüzü sadeleştirir.
class LessonResourcesSection extends StatefulWidget {
  const LessonResourcesSection({
    super.key,
    this.teacherUserId,
    this.studentId,
    this.lessonSessionId,
    this.canManage = false,
    this.cubit,
  });

  /// Öğretmen görünümü: kendi kaynakları.
  final String? teacherUserId;

  /// Öğrenci görünümü: kendisine açık kaynaklar.
  final String? studentId;

  final String? lessonSessionId;

  /// Öğretmen ise ekleme/silme eylemleri gösterilir.
  final bool canManage;

  /// Testlerde hazır cubit verilebilir.
  final LessonResourcesCubit? cubit;

  @override
  State<LessonResourcesSection> createState() => _LessonResourcesSectionState();
}

class _LessonResourcesSectionState extends State<LessonResourcesSection> {
  late final LessonResourcesCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? LessonResourcesCubit.create();
    _cubit.load(
      teacherUserId: widget.teacherUserId,
      studentId: widget.studentId,
      lessonSessionId: widget.lessonSessionId,
    );
  }

  @override
  void didChangeDependencies(){super.didChangeDependencies();_cubit.setLocalizations(AppLocalizations.of(context));}

  @override
  void dispose() {
    if (widget.cubit == null) {
      _cubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LessonResourcesCubit>.value(
      value: _cubit,
      child: BlocBuilder<LessonResourcesCubit, LessonResourcesState>(
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.folder_shared_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).p21request_resources,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.canManage)
                    TextButton.icon(
                      onPressed: state.isSaving ? null : _showAddSheet,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(AppLocalizations.of(context).p21request_addResource),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (state.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.errorMessage != null)
                _InfoText(text: state.errorMessage!, isError: true)
              else if (state.resources.isEmpty)
                _InfoText(
                  text: widget.canManage
                      ? AppLocalizations.of(context).p21request_emptyTeacher
                      : AppLocalizations.of(context).p21request_emptyStudent,
                )
              else
                ...state.resources.map(
                  (resource) => _ResourceTile(
                    resource: resource,
                    canManage: widget.canManage,
                    onOpen: () => _openResource(resource),
                    onArchive: () => _archive(resource),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openResource(LessonResource resource) async {
    final l=AppLocalizations.of(context);
    if (!resource.isFile) {
      final url = resource.url;
      if (url == null) return;
      final uri = Uri.tryParse(url);
      if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _notify(l.p21request_linkFailed);
      }
      return;
    }

    final downloadUrl = resource.downloadUrl;
    if (downloadUrl == null) return;

    try {
      // Dosya yetkili uçtan indirilir (public URL yok), geçici dizine yazılır.
      final bytes = await injector<ApiClient>().getBytes(downloadUrl);
      if (bytes == null) {
        _notify(l.p21request_fileMissing);
        return;
      }

      final file = File(
        '${Directory.systemTemp.path}/${resource.fileName ?? 'kaynak'}',
      );
      await file.writeAsBytes(bytes);
      _notify(l.p21request_downloaded);
    } catch (_) {
      _notify(l.p21request_downloadFailed);
    }
  }

  Future<void> _archive(LessonResource resource) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).p21request_removeResource),
        content: Text(AppLocalizations.of(context).p21request_removeHint),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context).common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context).p21request_removeResource),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _cubit.archiveResource(resource.id);
    }
  }

  void _showAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.attach_file_rounded),
              title: Text(AppLocalizations.of(context).p21request_upload),
              subtitle: Text(AppLocalizations.of(context).p21request_uploadHint),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _addFileResource();
              },
            ),
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: Text(AppLocalizations.of(context).p21request_addLink),
              subtitle: Text(AppLocalizations.of(context).p21request_linkHint),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _addLinkResource();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addFileResource() async {
    final l=AppLocalizations.of(context);
    final picked = await FilePicker.platform.pickFiles();
    final path = picked?.files.single.path;
    if (path == null) return;

    final title = await _askText(
      title: l.p21request_resourceTitle,
      initialValue: picked!.files.single.name,
    );
    if (title == null || title.trim().isEmpty) return;

    final ok = await _cubit.addResource(title: title.trim(), filePath: path);
    _notify(ok ? l.p21request_resourceAdded : _cubit.state.errorMessage ?? l.p21request_resourceFailed);
  }

  Future<void> _addLinkResource() async {
    final l=AppLocalizations.of(context);
    final url = await _askText(title: l.p21request_linkAddress, initialValue: 'https://');
    if (url == null || url.trim().isEmpty) return;

    final title = await _askText(title: l.p21request_resourceTitle, initialValue: '');
    if (title == null || title.trim().isEmpty) return;

    final ok = await _cubit.addResource(title: title.trim(), url: url.trim());
    _notify(ok ? l.p21request_resourceAdded : _cubit.state.errorMessage ?? l.p21request_resourceFailed);
  }

  Future<String?> _askText({
    required String title,
    required String initialValue,
  }) {
    final controller = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context).common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(AppLocalizations.of(context).common_continue),
          ),
        ],
      ),
    );
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ResourceTile extends StatelessWidget {
  const _ResourceTile({
    required this.resource,
    required this.canManage,
    required this.onOpen,
    required this.onArchive,
  });

  final LessonResource resource;
  final bool canManage;
  final VoidCallback onOpen;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onOpen,
        leading: Icon(
          resource.isFile ? Icons.description_rounded : Icons.link_rounded,
          color: AppColors.primary,
        ),
        title: Text(
          resource.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          resource.isFile
              ? '${resource.fileName ?? ''} · ${_formatSize(context,resource.sizeBytes)}'
              : (resource.url ?? ''),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: canManage
            ? IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: onArchive,
                tooltip: AppLocalizations.of(context).p21request_removeResource,
              )
            : null,
      ),
    );
  }

  static String _formatSize(BuildContext context,int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return AppLocalizations.of(context).p21request_sizeB('$bytes');
    if (bytes < 1024 * 1024) return AppLocalizations.of(context).p21request_sizeKB((bytes / 1024).toStringAsFixed(0));
    return AppLocalizations.of(context).p21request_sizeMB((bytes / (1024 * 1024)).toStringAsFixed(1));
  }
}

class _InfoText extends StatelessWidget {
  const _InfoText({required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: isError ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }
}
