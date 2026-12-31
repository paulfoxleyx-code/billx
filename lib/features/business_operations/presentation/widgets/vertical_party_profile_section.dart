import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/business_domain_models.dart';
import '../../domain/entities/business_vertical_spec.dart';

/// Displays and edits a customer/supplier's vertical-specific CRM profile
/// (e.g. chronic Rx notes, registered IMEIs/vehicles, student batch, tax PAN)
/// plus real recorded [VerticalBillTag] history for that party.
class VerticalPartyProfileSection extends StatefulWidget {
  final String partyId;
  final BusinessVerticalSpec spec;

  const VerticalPartyProfileSection({
    super.key,
    required this.partyId,
    required this.spec,
  });

  @override
  State<VerticalPartyProfileSection> createState() =>
      _VerticalPartyProfileSectionState();
}

class _VerticalPartyProfileSectionState
    extends State<VerticalPartyProfileSection> {
  VerticalPartyProfile? _profile;
  List<VerticalBillTag> _partyBills = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant VerticalPartyProfileSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partyId != widget.partyId ||
        oldWidget.spec.key != widget.spec.key) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final profile = await InjectionContainer.businessOperationsStore
          .getPartyProfile(
        partyId: widget.partyId,
        verticalKey: widget.spec.key,
      );
      final allTags = await InjectionContainer.businessOperationsStore
          .getBillTags(verticalKey: widget.spec.key);
      final matching = allTags
          .where((t) => (t.partyId ?? '').trim() == widget.partyId)
          .take(8)
          .toList();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _partyBills = matching;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editProfile() async {
    final saved = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _PartyProfileEditDialog(
        spec: widget.spec,
        initialAttributes: _profile?.attributes ?? const {},
      ),
    );
    if (saved == null) return;

    final updated = VerticalPartyProfile(
      partyId: widget.partyId,
      verticalKey: widget.spec.key,
      attributes: saved,
      updatedAt: DateTime.now(),
    );
    await InjectionContainer.businessOperationsStore.savePartyProfile(updated);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.spec.usesSpecializedCosmeticsModule) {
      return const SizedBox.shrink();
    }

    return Container(
      key: ValueKey('party_details_vertical_card_${widget.spec.key}'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12, bottom: 12),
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
                  widget.spec.partyProfileTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (widget.spec.partyFields.isNotEmpty)
                TextButton.icon(
                  key: const ValueKey('edit_vertical_party_profile_btn'),
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: widget.spec.accentColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if ((_profile == null || !_profile!.hasAnyAttribute) &&
              _partyBills.isEmpty)
            Text(
              'Tap Edit to save ${widget.spec.partyFields.map((f) => f.label).join(', ')} or complete a bill with details.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            )
          else ...[
            if (_profile != null)
              for (final f in widget.spec.partyFields)
                if ((_profile!.attributes[f.key] ?? '').trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            f.label,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 5,
                          child: Text(
                            _profile!.attributes[f.key]!,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            if (_partyBills.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                widget.spec.registerTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: widget.spec.accentColor,
                ),
              ),
              const SizedBox(height: 6),
              for (final tag in _partyBills)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: widget.spec.accentBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            tag.invoiceNumber,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('d MMM yyyy').format(tag.createdAt.toLocal()),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (tag.teamMemberName.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '${widget.spec.teamRoleTitle}: ${tag.teamMemberName}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      for (final entry in tag.contextFields.entries)
                        if (entry.value.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${_labelForField(entry.key)}: ${entry.value}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  String _labelForField(String key) {
    for (final f in widget.spec.billFields) {
      if (f.key == key) return f.label;
    }
    return key;
  }
}

class _PartyProfileEditDialog extends StatefulWidget {
  final BusinessVerticalSpec spec;
  final Map<String, String> initialAttributes;

  const _PartyProfileEditDialog({
    required this.spec,
    required this.initialAttributes,
  });

  @override
  State<_PartyProfileEditDialog> createState() =>
      _PartyProfileEditDialogState();
}

class _PartyProfileEditDialogState extends State<_PartyProfileEditDialog> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final f in widget.spec.partyFields) {
      _controllers[f.key] = TextEditingController(
        text: widget.initialAttributes[f.key] ?? '',
      );
    }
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
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        widget.spec.partyProfileTitle,
        style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < widget.spec.partyFields.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              TextField(
                key: ValueKey(
                  'vertical_party_edit_${widget.spec.partyFields[i].key}',
                ),
                controller: _controllers[widget.spec.partyFields[i].key],
                maxLines: widget.spec.partyFields[i].type ==
                        VerticalFieldType.multiline
                    ? 3
                    : 1,
                decoration: InputDecoration(
                  labelText: widget.spec.partyFields[i].label,
                  hintText: widget.spec.partyFields[i].hint,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const ValueKey('vertical_party_save_btn'),
          onPressed: () {
            final map = <String, String>{};
            for (final entry in _controllers.entries) {
              final v = entry.value.text.trim();
              if (v.isNotEmpty) map[entry.key] = v;
            }
            Navigator.of(context).pop(map);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
