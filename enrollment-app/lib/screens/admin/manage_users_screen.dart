import '../../widgets/pagination_controls.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/role_style.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_manage_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import '../../widgets/user_avatar.dart';
import 'user_form_screen.dart';

class ManageUsersScreen extends StatefulWidget {
  final String? initialRole;

  const ManageUsersScreen({super.key, this.initialRole});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final _service = UserManageService();

  List<User> _items = [];
  String? _role; // null = all roles
  String _search = '';
  int _page = 1;
  int _requestedPage = 1;
  int _lastPage = 1;

  bool _loading = true;
  String? _error;

  Timer? _debounce;
  int _requestId = 0; // ignores answers from out-of-date requests

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    final id = ++_requestId;
    final target = page;

    setState(() {
      _loading = true;
      _requestedPage = target;
      _error = null;
    });

    try {
      final res = await _service.fetch(
        role: _role,
        search: _search.trim(),
        page: target,
      );
      if (!mounted || id != _requestId) return;

      if (target > res.lastPage) {
        await _load(page: res.lastPage);
        return;
      }
      setState(() {
        _items = res.items;
        _page = target;
        _lastPage = res.lastPage;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = context.tr('Could not load users.');
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search = value;
      _items = [];
      _page = 1;
      _load();
    });
  }

  void _setRole(String? role) {
    if (_role == role) return;
    _role = role;
    _items = [];
    _page = 1;
    _load();
  }

  /// Opens the form: a new user when [user] is null, otherwise edit [user].
  Future<void> _openForm([User? user]) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => UserFormScreen(user: user)));
    if (saved == true && mounted) _load(page: _page);
  }

  Future<void> _delete(User u) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete user?'),
      message: tr("Remove {0}? This cannot be undone.", [u.name]),
      confirmLabel: tr('Delete'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _service.delete(u.id);
      messenger.showSnackBar(AppToast(tr('User deleted.')));
      _load(page: _page);
    } on ApiException catch (e) {
      // e.g. 409: this user has enrollment history
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Users'))),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.tr('New user'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('New')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: TextField(
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: context.tr('Search by name or email'),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                CategoryChip(
                  label: context.tr('All'),
                  icon: Icons.groups_rounded,
                  color: AppColors.primary,
                  selected: _role == null,
                  onTap: () => _setRole(null),
                ),
                for (final r in const ['student', 'teacher', 'admin']) ...[
                  const SizedBox(width: 10),
                  CategoryChip(
                    label: context.tr(roleStyle(r).label),
                    icon: roleStyle(r).icon,
                    color: roleStyle(r).color,
                    selected: _role == r,
                    onTap: () => _setRole(r),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListPageView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                emptyState: _error == null && !_loading && _items.isEmpty
                    ? EmptyState(
                        message: _search.isEmpty && _role == null
                            ? context.tr('No users yet')
                            : context.tr('No users found'),
                        description: _search.isEmpty && _role == null
                            ? context.tr('Create a user to get started.')
                            : context.tr('Try another role or search.'),
                      )
                    : null,
                children: _listChildren(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _listChildren(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    return [
      if (_error != null) ...[
        ErrorBanner(_error!),
        TextButton.icon(
          onPressed: () => _load(page: _requestedPage),
          icon: const Icon(Icons.refresh),
          label: Text(context.tr('Try again')),
        ),
      ],
      if (_loading) const LinearProgressIndicator(),

      if (_role == null)
        for (final role in const ['admin', 'teacher', 'student']) ...[
          if (_items.any((user) => user.role == role)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  context.tr(roleStyle(role).label),
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            for (final user in _items.where((user) => user.role == role))
              _tile(context, user),
          ],
        ]
      else
        for (final user in _items) _tile(context, user),
      if (_items.isNotEmpty)
        PaginationControls(
          page: _page,
          lastPage: _lastPage,
          isLoading: _loading,
          onPageChanged: (page) => _load(page: page),
        ),
    ];
  }

  Widget _tile(BuildContext context, User u) {
    final theme = Theme.of(context);
    final hasPhone = u.phone?.isNotEmpty == true;
    final isSelf = context.read<AuthProvider>().user?.id == u.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openForm(u),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            children: [
              UserAvatar(name: u.name, url: u.profileImageUrl, radius: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      u.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    if (hasPhone)
                      Text(
                        u.phone!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(u.isActive ? 'Active' : 'Inactive'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: u.isActive
                            ? const Color(0xFF15803D)
                            : AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  switch (v) {
                    case 'edit':
                      _openForm(u);
                    case 'delete':
                      _delete(u);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(context.tr('Edit'))),
                  // Admin accounts and your own account cannot be deleted.
                  if (!isSelf && !u.isAdmin)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        context.tr('Delete'),
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
