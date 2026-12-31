import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/business_domain_models.dart';
import '../../domain/entities/business_vertical_spec.dart';

/// Mutable counter-billing context draft passed between [QuickCounterBillPage]
/// and [VerticalBillContextCard].
class VerticalBillContextDraft {
  String teamMemberName;
  double commissionPercent;
  final Map<String, String> contextFields;

  VerticalBillContextDraft({
    this.teamMemberName = '',
    this.commissionPercent = 0.0,
    Map<String, String>? contextFields,
  }) : contextFields = contextFields ?? {};

  bool get hasAnyData =>
      teamMemberName.trim().isNotEmpty ||
      contextFields.values.any((v) => v.trim().isNotEmpty);

  void clear() {
    teamMemberName = '';
    commissionPercent = 0.0;
    contextFields.clear();
  }
}

/// Vertical-specific counter billing card rendering staff/rep/technician/doctor
/// attribution and industry bill fields (IMEI, Rx, KOT token, Job Card, LR/Route,
/// Milestone ref) without seeding any dummy team records.
class VerticalBillContextCard extends StatefulWidget {
  final BusinessVerticalSpec spec;
  final BusinessOperationsSettings settings;
  final VerticalBillContextDraft draft;
  final VoidCallback onDraftChanged;

  const VerticalBillContextCard({
    super.key,
    required this.spec,
    required this.settings,
    required this.draft,
    required this.onDraftChanged,
  });

  @override
  State<VerticalBillContextCard> createState() =>
      _VerticalBillContextCardState();
}

class _VerticalBillContextCardState extends State<VerticalBillContextCard> {
  final Map<String, TextEditingController> _controllers = {};
  List<VerticalTeamMember> _members = const [];
  bool _expanded = false;
  bool _loadingMembers = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.settings.enableTeamAttribution ||
        widget.settings.enableBillJobContext ||
        widget.draft.hasAnyData;
    _syncControllers();
    _loadTeamMembers();
  }

  @override
  void didUpdateWidget(covariant VerticalBillContextCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.key != widget.spec.key) {
      _expanded = widget.settings.enableTeamAttribution ||
          widget.settings.enableBillJobContext ||
          widget.draft.hasAnyData;
      _syncControllers();
      _loadTeamMembers();
    } else if (oldWidget.settings != widget.settings && !_expanded) {
      if (widget.settings.enableTeamAttribution ||
          widget.settings.enableBillJobContext) {
        _expanded = true;
      }
    }
  }

  void _syncControllers() {
    final activeKeys = widget.spec.billFields.map((f) => f.key).toSet();
    final stale =
        _controllers.keys.where((k) => !activeKeys.contains(k)).toList();
    for (final k in stale) {
      _controllers.remove(k)?.dispose();
    }
    for (final field in widget.spec.billFields) {
      final text = widget.draft.contextFields[field.key] ?? '';
      final existing = _controllers[field.key];
      if (existing == null) {
        _controllers[field.key] = TextEditingController(text: text);
      } else if (existing.text != text) {
        existing.text = text;
      }
    }
  }

  Future<void> _loadTeamMembers() async {
    setState(() => _loadingMembers = true);
    try {
      final members = await InjectionContainer.businessOperationsStore
          .getTeamMembers(verticalKey: widget.spec.key);
      if (!mounted) return;
      setState(() {
        _members = members.where((m) => m.isActive).toList();
        _loadingMembers = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _showAddMemberDialog() async {
    final created = await showDialog<VerticalTeamMember>(
      context: context,
      builder: (_) => _BillAddMemberDialog(spec: widget.spec),
    );
    if (created == null) return;
    await InjectionContainer.businessOperationsStore.saveTeamMember(created);
    await _loadTeamMembers();
    if (!mounted) return;
    setState(() {
      widget.draft.teamMemberName = created.name;
      widget.draft.commissionPercent = created.commissionPercent;
    });
    widget.onDraftChanged();
  }

  Future<void> _issueNextToken(String fieldKey) async {
    final token = await InjectionContainer.businessOperationsStore
        .allocateNextToken(widget.spec);
    final label = widget.spec.key == 'repair' ? 'JC-$token' : '#$token';
    _controllers[fieldKey]?.text = label;
    widget.draft.contextFields[fieldKey] = label;
    widget.onDraftChanged();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showTeam = widget.settings.enableTeamAttribution;
    final showFields =
        widget.settings.enableBillJobContext || widget.spec.billFields.isNotEmpty;

    if (!showTeam && !showFields) {
      return const SizedBox.shrink();
    }

    if (!_expanded) {
      return Container(
        key: ValueKey('vertical_bill_collapsed_${widget.spec.key}'),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        child: OutlinedButton.icon(
          onPressed: () => setState(() => _expanded = true),
          icon: Icon(widget.spec.hubIcon, size: 17, color: widget.spec.accentColor),
          label: Text(
            'Add ${widget.spec.billContextTitle} (Optional)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: widget.spec.accentColor,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: widget.spec.accentSoftBg,
            side: BorderSide(color: widget.spec.accentBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusMedium,
            ),
          ),
        ),
      );
    }

    return Container(
      key: ValueKey('vertical_bill_context_card_${widget.spec.key}'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.spec.accentSoftBg,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: widget.spec.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.spec.hubIcon, size: 18, color: widget.spec.accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.spec.billContextTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (!widget.settings.enableTeamAttribution &&
                  !widget.settings.enableBillJobContext)
                InkWell(
                  onTap: () => setState(() => _expanded = false),
                  child: const Icon(Icons.expand_less, size: 20),
                ),
            ],
          ),
          if (showTeam) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  widget.spec.teamRoleTitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  key: const ValueKey('vertical_bill_add_team_btn'),
                  onPressed: _showAddMemberDialog,
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 15),
                  label: Text('Add ${widget.spec.teamRoleTitle}'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: widget.spec.accentColor,
                  ),
                ),
              ],
            ),
            if (!_loadingMembers && _members.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Unassigned'),
                    selected: widget.draft.teamMemberName.isEmpty,
                    onSelected: (_) {
                      setState(() {
                        widget.draft.teamMemberName = '';
                        widget.draft.commissionPercent = 0;
                      });
                      widget.onDraftChanged();
                    },
                  ),
                  ..._members.map((m) {
                    final selected = widget.draft.teamMemberName == m.name;
                    return ChoiceChip(
                      label: Text(
                        m.commissionPercent > 0
                            ? '${m.name} (${m.commissionPercent.toStringAsFixed(1)}%)'
                            : m.name,
                      ),
                      selected: selected,
                      selectedColor:
                          widget.spec.accentColor.withValues(alpha: 0.14),
                      onSelected: (_) {
                        setState(() {
                          if (selected) {
                            widget.draft.teamMemberName = '';
                            widget.draft.commissionPercent = 0;
                          } else {
                            widget.draft.teamMemberName = m.name;
                            widget.draft.commissionPercent = m.commissionPercent;
                          }
                        });
                        widget.onDraftChanged();
                      },
                    );
                  }),
                ],
              ),
          ],
          if (showFields && widget.spec.billFields.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (int i = 0; i < widget.spec.billFields.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildBillField(widget.spec.billFields[i]),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildBillField(VerticalFieldDef field) {
    if (field.type == VerticalFieldType.choice && field.options.isNotEmpty) {
      final current = (widget.draft.contextFields[field.key] ?? '').trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: field.options.map((opt) {
              final selected = current == opt;
              return ChoiceChip(
                key: ValueKey('vertical_bill_choice_${field.key}_$opt'),
                label: Text(opt),
                selected: selected,
                selectedColor: widget.spec.accentColor.withValues(alpha: 0.14),
                backgroundColor: Colors.white,
                onSelected: (_) {
                  setState(() {
                    widget.draft.contextFields[field.key] = selected ? '' : opt;
                  });
                  widget.onDraftChanged();
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    final isTokenField = widget.spec.supportsOrderTokenCounter &&
        widget.spec.tokenFieldKey == field.key;
    final controller = _controllers.putIfAbsent(
      field.key,
      () => TextEditingController(
        text: widget.draft.contextFields[field.key] ?? '',
      ),
    );

    return TextField(
      key: ValueKey('vertical_bill_field_${field.key}'),
      controller: controller,
      decoration: InputDecoration(
        labelText: field.label,
        hintText: field.hint,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        suffixIcon: isTokenField
            ? TextButton(
                key: const ValueKey('vertical_issue_next_token_btn'),
                onPressed: () => _issueNextToken(field.key),
                child: Text(
                  'Next #${widget.settings.nextTokenNumber}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: widget.spec.accentColor,
                  ),
                ),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      onChanged: (v) {
        widget.draft.contextFields[field.key] = v;
        widget.onDraftChanged();
      },
    );
  }
}

class _BillAddMemberDialog extends StatefulWidget {
  final BusinessVerticalSpec spec;

  const _BillAddMemberDialog({required this.spec});

  @override
  State<_BillAddMemberDialog> createState() => _BillAddMemberDialogState();
}

class _BillAddMemberDialogState extends State<_BillAddMemberDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _commCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _commCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Add ${widget.spec.teamRoleTitle}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('vertical_bill_add_member_name'),
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: '${widget.spec.teamRoleTitle} Name',
              hintText: 'Enter full name',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('vertical_bill_add_member_commission'),
            controller: _commCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Commission % (optional)',
              hintText: '0',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const ValueKey('vertical_bill_save_member_btn'),
          onPressed: () {
            final cleanName = _nameCtrl.text.trim();
            if (cleanName.isEmpty) return;
            final comm =
                (double.tryParse(_commCtrl.text.trim()) ?? 0.0).clamp(0.0, 50.0);
            Navigator.of(context).pop(
              VerticalTeamMember(
                id: 'tm_${DateTime.now().microsecondsSinceEpoch}',
                verticalKey: widget.spec.key,
                name: cleanName,
                roleLabel: widget.spec.teamRoleTitle,
                commissionPercent: comm,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
