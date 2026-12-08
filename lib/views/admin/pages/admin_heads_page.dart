import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/department_head_model.dart';
import 'package:ums_app/viewmodels/department_head_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

class AdminHeadsPage extends StatelessWidget {
  const AdminHeadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DepartmentHeadViewModel()
        ..load()
        ..loadDepartments(),
      child: const _HeadsView(),
    );
  }
}

class _HeadsView extends StatefulWidget {
  const _HeadsView();

  @override
  State<_HeadsView> createState() => _HeadsViewState();
}

class _HeadsViewState extends State<_HeadsView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _snack(String text, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: error ? AppColors.error : AppColors.success,
        ),
      );
  }

  // Add (existing == null) or Edit. Dialog on wide screens, bottom sheet on phones.
  Future<void> _openForm(
      {DepartmentHeadModel? existing, required bool wide}) async {
    final vm = context.read<DepartmentHeadViewModel>();
    await vm.loadDepartments();
    if (!mounted) return;

    final saved = wide
        ? await showDialog<bool>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _HeadForm(vm: vm, existing: existing),
              ),
            ),
          )
        : await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            backgroundColor: Colors.white,
            builder: (sheetContext) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: _HeadForm(vm: vm, existing: existing),
            ),
          );

    if (saved == true && mounted) {
      _snack(vm.message ?? 'Saved');
    }
  }

  Future<void> _confirmDelete(DepartmentHeadModel h) async {
    final vm = context.read<DepartmentHeadViewModel>();

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var busy = false;
        return StatefulBuilder(
          builder: (context, setDialog) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Delete department head?'),
            content: Text(
              'Delete "${h.name}"? Their account is removed. If they lead a '
              'department, that department will have no head. This cannot '
              'be undone.',
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: busy
                    ? null
                    : () async {
                        setDialog(() => busy = true);
                        final done = await vm.remove(h.id);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, done);
                        }
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Delete'),
              ),
            ],
          ),
        );
      },
    );

    if (ok == null || !mounted) return;
    _snack(vm.message ?? '', error: !ok);
  }

  // Phone: tap a card to see Edit / Delete.
  Future<void> _showActions(DepartmentHeadModel h) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                h.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
              title: const Text('Edit'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text(
                'Delete',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'edit') {
      _openForm(existing: h, wide: false);
    } else if (action == 'delete') {
      _confirmDelete(h);
    }
  }

  Widget _searchRow(DepartmentHeadViewModel vm) {
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TextField(
              controller: _searchController,
              onChanged: vm.setSearch,
              decoration: const InputDecoration(
                hintText: 'Search by name or username...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: () {
            vm.load();
            vm.loadDepartments();
          },
        ),
      ],
    );
  }

  Widget _content(DepartmentHeadViewModel vm, bool wide) {
    if (vm.isLoading && vm.heads.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.error != null) {
      return _MessageView(
        icon: Icons.cloud_off_outlined,
        title: vm.error!,
        buttonText: 'Retry',
        onPressed: vm.load,
      );
    }

    if (vm.heads.isEmpty) {
      final searching = _searchController.text.trim().isNotEmpty;
      return _MessageView(
        icon: Icons.supervisor_account_outlined,
        title: searching ? 'No department heads found' : 'No department heads yet',
        buttonText: searching ? null : 'Add Head',
        onPressed: () => _openForm(wide: wide),
      );
    }

    if (wide) {
      return ListView.separated(
        itemCount: vm.heads.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, color: _borderColor),
        itemBuilder: (context, i) {
          final h = vm.heads[i];
          return _HeadRow(
            head: h,
            onEdit: () => _openForm(existing: h, wide: true),
            onDelete: () => _confirmDelete(h),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: vm.heads.length,
      itemBuilder: (context, i) {
        final h = vm.heads[i];
        return _HeadCard(head: h, onTap: () => _showActions(h));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DepartmentHeadViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: wide
              ? null
              : FloatingActionButton(
                  tooltip: 'Add Head',
                  onPressed: () => _openForm(wide: false),
                  child: const Icon(Icons.add),
                ),
          body: wide
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(child: _searchRow(vm)),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: () => _openForm(wide: true),
                                icon: const Icon(Icons.add),
                                label: const Text('Add Head'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: _borderColor),
                        const _TableHeader(),
                        const Divider(height: 1, color: _borderColor),
                        Expanded(child: _content(vm, true)),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                      child: _searchRow(vm),
                    ),
                    Expanded(child: _content(vm, false)),
                  ],
                ),
        );
      },
    );
  }
}

// ---------- Wide screen: table header and row ----------

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.textGrey,
      fontSize: 13,
    );
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('Name', style: style)),
          Expanded(flex: 2, child: Text('Username', style: style)),
          Expanded(flex: 3, child: Text('Department', style: style)),
          SizedBox(
            width: 96,
            child: Text('Actions', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _HeadRow extends StatelessWidget {
  final DepartmentHeadModel head;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HeadRow({
    required this.head,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dept = head.departmentName;

    return InkWell(
      hoverColor: AppColors.primaryLight.withValues(alpha: 0.5),
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  _Avatar(name: head.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      head.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                head.username,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textDark),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                dept ?? 'No department',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: dept == null ? AppColors.textGrey : AppColors.textDark,
                  fontStyle: dept == null ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ),
            SizedBox(
              width: 96,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined,
                        color: AppColors.primary),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.error),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Phone: card ----------

class _HeadCard extends StatelessWidget {
  final DepartmentHeadModel head;
  final VoidCallback onTap;

  const _HeadCard({required this.head, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dept = head.departmentName;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _Avatar(name: head.name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      head.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${head.username}',
                      style: const TextStyle(color: AppColors.textGrey),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dept ?? 'No department',
                      style: const TextStyle(color: AppColors.textGrey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_vert, color: AppColors.textGrey),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;

  const _Avatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.primaryLight,
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ---------- Empty and error state ----------

class _MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? buttonText;
  final VoidCallback onPressed;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.onPressed,
    this.buttonText,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.accent),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textGrey,
              ),
            ),
            if (buttonText != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onPressed, child: Text(buttonText!)),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------- Add / Edit form (used in the dialog and the bottom sheet) ----------

class _HeadForm extends StatefulWidget {
  final DepartmentHeadViewModel vm;
  final DepartmentHeadModel? existing;

  const _HeadForm({required this.vm, this.existing});

  @override
  State<_HeadForm> createState() => _HeadFormState();
}

class _HeadFormState extends State<_HeadForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  final _password = TextEditingController();
  int? _departmentId;
  bool _hidePassword = true;
  String? _error;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _username = TextEditingController(text: widget.existing?.username ?? '');
    _departmentId = widget.existing?.departmentId;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final ok = await widget.vm.save(
      id: widget.existing?.id,
      name: _name.text.trim(),
      username: _username.text.trim(),
      password: _password.text,
      departmentId: _departmentId,
    );
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.vm.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final departments = widget.vm.departments;

    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('None')),
      ...departments.map(
        (d) => DropdownMenuItem<int?>(value: d.id, child: Text(d.name)),
      ),
    ];
    // Keep the current department selectable even if the list did not load.
    if (_departmentId != null &&
        !departments.any((d) => d.id == _departmentId)) {
      items.add(
        DropdownMenuItem<int?>(
          value: _departmentId,
          child: Text(
              widget.existing?.departmentName ?? 'Department #$_departmentId'),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Department Head' : 'Add Department Head',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Please enter the head name';
                if (text.length < 2) return 'Name is too short';
                if (text.length > 60) return 'Name is too long (max 60)';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _username,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Username',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Please enter a username';
                if (text.length < 3) return 'Username needs at least 3 characters';
                if (text.contains(' ')) return 'Username cannot contain spaces';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_saving,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: _isEdit ? 'New password (optional)' : 'Password',
                helperText:
                    _isEdit ? 'Leave empty to keep the current password' : null,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _hidePassword ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (value) {
                final text = value ?? '';
                if (_isEdit && text.isEmpty) return null;
                if (text.isEmpty) return 'Please enter a password';
                if (text.length < 6) return 'Password needs at least 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _departmentId,
              isExpanded: true,
              items: items,
              onChanged:
                  _saving ? null : (v) => setState(() => _departmentId = v),
              decoration: const InputDecoration(
                labelText: 'Department (optional)',
                helperText:
                    'To make this head lead a department, set it in the Departments page',
                helperMaxLines: 2,
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
