import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/empty_state_widget.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../domain/entities/document_entity.dart';
import '../cubit/documents_cubit.dart';
import '../cubit/documents_state.dart';
import 'document_viewer_page.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<DocumentsCubit>().state.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.localeCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('documents.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.documentAdd),
        icon: const Icon(Icons.upload_file_rounded),
        label: Text('documents.add_title'.tr()),
      ),
      body: BlocBuilder<DocumentsCubit, DocumentsState>(
        builder: (context, state) {
          if (state.status == DocumentsStatus.loading &&
              state.documents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = state.filteredDocuments;

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      context.read<DocumentsCubit>().setSearchQuery(v),
                  decoration: InputDecoration(
                    hintText: 'documents.search_hint'.tr(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              context.read<DocumentsCubit>().setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    FilterChip(
                      selected: state.typeFilter == null,
                      label: Text('common.all'.tr()),
                      onSelected: (_) =>
                          context.read<DocumentsCubit>().setTypeFilter(null),
                    ),
                    ...AppConstants.documentTypes.map((type) {
                      final selected = state.typeFilter == type;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: FilterChip(
                          selected: selected,
                          label: Text('documents.types.$type'.tr()),
                          onSelected: (_) => context
                              .read<DocumentsCubit>()
                              .setTypeFilter(selected ? null : type),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.folder_copy_outlined,
                        title: 'documents.empty_title'.tr(),
                        subtitle: 'documents.empty_subtitle'.tr(),
                        actionLabel: 'documents.add_title'.tr(),
                        onAction: () =>
                            context.push(RouteConstants.documentAdd),
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            context.read<DocumentsCubit>().loadDocuments(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final doc = filtered[index];
                            final fileExists = File(doc.filePath).existsSync();
                            final assetName = doc.assetId != null
                                ? state.assetsById[doc.assetId!]?.name
                                : null;

                            return AppCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      DocumentViewerPage(document: doc),
                                ),
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: (doc.isPdf
                                              ? AppColors.error
                                              : AppColors.primary)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      doc.isPdf
                                          ? Icons.picture_as_pdf_rounded
                                          : Icons.image_outlined,
                                      color: doc.isPdf
                                          ? AppColors.error
                                          : AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          doc.name,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          [
                                            'documents.types.${doc.type}'.tr(),
                                            ?assetName,
                                            DateFormatter.formatDate(
                                              doc.addedAt,
                                              locale,
                                            ),
                                          ].join(' • '),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (!fileExists) ...<Widget>[
                                          const SizedBox(height: 6),
                                          StatusBadge(
                                            label: 'documents.file_missing'.tr(),
                                            color: AppColors.error,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => context.push(
                                      RouteConstants.documentEdit
                                          .replaceFirst(':id', doc.id),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: theme.colorScheme.error,
                                    ),
                                    onPressed: () => _confirmDelete(context, doc),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, DocumentEntity doc) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'documents.delete_title'.tr(),
      message: 'documents.delete_message'.tr(
        namedArgs: <String, String>{'name': doc.name},
      ),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;

    final ok = await context.read<DocumentsCubit>().deleteDocument(doc);
    if (context.mounted && ok) {
      context.showSuccessSnackBar('common.success_deleted'.tr());
    }
  }
}
