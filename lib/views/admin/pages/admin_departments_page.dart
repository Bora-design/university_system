import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/department_model.dart';
import 'package:ums_app/viewmodels/department_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

class AdminDepartmentsPage extends StatelessWidget {
  const AdminDepartmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DepartmentViewModel()
        ..load()
        ..loadHeads(),
      child: const _DepartmentsView(),
    );
  }
}

class _DepartmentsView extends StatefulWidget {
  const _DepartmentsView();

  @override
  State<_DepartmentsView> createState() => _DepartmentsViewState();
}

class _DepartmentsViewState extends State<_DepartmentsView> {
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
  Future<void> _openForm({DepartmentModel? existing, required bool wide}) async {
    final vm = context.read<DepartmentViewModel>();
    await vm.loadHeads();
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
                constraints: const BoxConstraints(maxWidth: 460),
                child: _DepartmentForm(vm: vm, existing: existing),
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
              child: _DepartmentForm(vm: vm, existing: existing),
            ),
          );

    if (saved == true && mounted) {
      _snack(vm.message ?? 'Saved');
    }
  }

  Future<void> _confirmDelete(DepartmentModel d) async {
    final vm = context.read<DepartmentViewModel>();

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var busy = false;
        return StatefulBuilder(
          builder: (context, setDialog) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Delete department?'),
            content: Text(
              'Delete "${d.name}"? Its users and courses are kept, but they '
              'will no longer belong to a department. This cannot be undone.',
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
                        final done = await vm.remove(d.id);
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
  Future<void> _showActions(DepartmentModel d) async {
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
                d.name,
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
      _openForm(existing: d, wide: false);
    } else if (action == 'delete') {
      _confirmDelete(d);
    }
  }

  Widget _searchRow(DepartmentViewModel vm) {
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TextField(
              controller: _searchController,
              onChanged: vm.setSearch,
              decoration: const InputDecoration(
                hintText: 'Search departments...',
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
            vm.loadHeads();
          },
        ),
      ],
    );
  }

  Widget _content(DepartmentViewModel vm, bool wide) {
    if (vm.isLoading && vm.departments.isEmpty) {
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

    if (vm.departments.isEmpty) {
      final searching = _searchController.text.trim().isNotEmpty;
      return _MessageView(
        icon: Icons.apartment_outlined,
        title: searching ? 'No departments found' : 'No departments yet',
        buttonText: searching ? null : 'Add Department',
        onPressed: () => _openForm(wide: wide),
      );
    }

    if (wide) {
      return ListView.separated(
        itemCount: vm.departments.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, color: _borderColor),
        itemBuilder: (context, i) {
          final d = vm.departments[i];
          return _DepartmentRow(
            department: d,
            onEdit: () => _openForm(existing: d, wide: true),
            onDelete: () => _confirmDelete(d),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: vm.departments.length,
      itemBuilder: (context, i) {
        final d = vm.departments[i];
        return _DepartmentCard(department: d, onTap: () => _showActions(d));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DepartmentViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: wide
              ? null
              : FloatingActionButton(
                  tooltip: 'Add Department',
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
                                label: const Text('Add Department'),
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
          Expanded(flex: 3, child: Text('Head of Department', style: style)),
          SizedBox(
            width: 96,
            child: Text('Actions', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _DepartmentRow extends StatelessWidget {
  final DepartmentModel department;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DepartmentRow({
    required this.department,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final head = department.headName;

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
                  const _DeptIcon(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      department.name,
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
              flex: 3,
              child: Text(
                head ?? 'No head assigned',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: head == null ? AppColors.textGrey : AppColors.textDark,
                  fontStyle: head == null ? FontStyle.italic : FontStyle.normal,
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

class _DepartmentCard extends StatelessWidget {
  final DepartmentModel department;
  final VoidCallback onTap;

  const _DepartmentCard({required this.department, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final head = department.headName;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const _DeptIcon(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      department.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      head == null ? 'No head assigned' : 'Head: $head',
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

class _DeptIcon extends StatelessWidget {
  const _DeptIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.apartment_outlined,
          size: 22, color: AppColors.primary),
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

class _DepartmentForm extends StatefulWidget {
  final DepartmentViewModel vm;
  final DepartmentModel? existing;

  const _DepartmentForm({required this.vm, this.existing});

  @override
  State<_DepartmentForm> createState() => _DepartmentFormState();
}

class _DepartmentFormState extends State<_DepartmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  int? _headId;
  String? _error;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _headId = widget.existing?.headId;
  }

  @override
  void dispose() {
    _name.dispose();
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
      headId: _headId,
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
    final heads = widget.vm.heads;

    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('None')),
      ...heads.map(
        (h) => DropdownMenuItem<int?>(value: h.id, child: Text(h.name)),
      ),
    ];
    // Keep the current head selectable even if the heads list did not load.
    if (_headId != null && !heads.any((h) => h.id == _headId)) {
      items.add(
        DropdownMenuItem<int?>(
          value: _headId,
          child: Text(widget.existing?.headName ?? 'Head #$_headId'),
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
              _isEdit ? 'Edit Department' : 'Add Department',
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
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Department name',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Please enter the department name';
                if (text.length < 2) return 'Name is too short';
                if (text.length > 60) return 'Name is too long (max 60)';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _headId,
              isExpanded: true,
              items: items,
              onChanged: _saving ? null : (v) => setState(() => _headId = v),
              decoration: const InputDecoration(
                labelText: 'Head of Department (optional)',
                prefixIcon: Icon(Icons.supervisor_account_outlined),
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
