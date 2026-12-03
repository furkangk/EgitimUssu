import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/children/children_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/children/children_widgets.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Veli "Çocuklarım" (`/parent/children`, ÇK1): onaylı çocuk kartları, bekleyen
/// bağlar, "Çocuk ekle" satırı ve katlanır geçmiş. Hiç onaylı/bekleyen çocuk
/// yoksa kod formu sayfada açık gelir.
class ParentChildrenPage extends StatelessWidget {
  const ParentChildrenPage({super.key});
  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null) return const SessionRequiredView();
    return BlocProvider(
      create: (_) =>
          ParentCubit.create()
            ..load(session.userId, fullName: session.fullName),
      child: _ChildrenContent(
        userId: session.userId,
        fullName: session.fullName,
      ),
    );
  }
}

class _ChildrenContent extends StatefulWidget {
  const _ChildrenContent({required this.userId, required this.fullName});
  final String userId, fullName;
  @override
  State<_ChildrenContent> createState() => _ChildrenContentState();
}

class _ChildrenContentState extends State<_ChildrenContent> {
  final _code = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _historyOpen = false;

  /// Son başarılı yüklemenin bağları: yenileme sırasında (cubit listeyi
  /// boşaltırken) kartlar ekranda kalır, kaydırma ve açık geçmiş korunur.
  List<ChildLink> _lastLinks = const <ChildLink>[];

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final cubit = context.read<ParentCubit>();
    if (cubit.state.claiming) return;
    await cubit.refresh(widget.userId, fullName: widget.fullName);
  }

  Future<void> _claimInline() async {
    if (!_form.currentState!.validate()) return;
    final message = AppLocalizations.of(context).parentChildren_addSuccess;
    final success = await context.read<ParentCubit>().claimInvite(
      widget.userId,
      _code.text,
      fullName: widget.fullName,
    );
    if (!success || !mounted) return;
    _code.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ux_rules §2: sonuç beklenmez; kaydederken geri gidilse de liste yenilenir.
  Future<void> _openAdd() async {
    await context.push<bool>('/parent/children/add');
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.p21parent_children,
      bottomNavigationBar: const ParentBottomNav(
        current: ParentNavTab.children,
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<ParentCubit, ParentState>(
          builder: (context, state) {
            if (state.status == ParentStatus.loaded) {
              _lastLinks = state.children;
            } else if (state.status == ParentStatus.error) {
              _lastLinks = const <ChildLink>[];
            }
            final links = state.isLoading ? _lastLinks : state.children;
            final groups = groupChildLinks(links);
            final loaded = state.status == ParentStatus.loaded;
            final children = <Widget>[
              if (state.status == ParentStatus.error)
                ErrorStateView(
                  message: state.errorMessage ?? l.p20parent_error,
                  onRetry: _refresh,
                ),
              for (var i = 0; i < groups.linked.length; i++)
                ChildSummaryCard(
                  link: groups.linked[i],
                  colorIndex: i,
                  onTap: () => context.push(
                    '/parent/child-detail',
                    extra: groups.linked[i].studentId,
                  ),
                ),
              for (final link in groups.pending) PendingChildCard(link: link),
              if (loaded && groups.isEmpty)
                EmptyAddChildCard(
                  formKey: _form,
                  controller: _code,
                  busy: state.claiming,
                  error: state.errorMessage,
                  onSubmit: _claimInline,
                ),
              if (loaded && !groups.isEmpty) AddChildRow(onTap: _openAdd),
              if (groups.history.isNotEmpty)
                ChildHistorySection(
                  links: groups.history,
                  open: _historyOpen,
                  onToggle: () => setState(() => _historyOpen = !_historyOpen),
                ),
            ];
            // İlerleme çubuğu listenin dışında sabit bir yuvada: liste
            // öğelerinin sırası kaymaz.
            return Column(
              children: <Widget>[
                SizedBox(
                  height: 4,
                  child: state.isLoading || state.claiming
                      ? const LinearProgressIndicator()
                      : null,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: children.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, index) => children[index],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
