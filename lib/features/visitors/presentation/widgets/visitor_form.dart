import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/visitor.dart';
import 'country_selector.dart';
import 'visiting_card_picker.dart';

class VisitorForm extends StatefulWidget {
  const VisitorForm({super.key, required this.onSave, this.visitor});

  final Visitor? visitor;
  final Future<void> Function(Visitor) onSave;

  @override
  State<VisitorForm> createState() => _VisitorFormState();
}

class _VisitorFormState extends State<VisitorForm> {
  final _form = GlobalKey<FormState>();
  late final _newId = const Uuid().v4();
  late final _name = TextEditingController(text: widget.visitor?.name);
  late final _organization = TextEditingController(
    text: widget.visitor?.organization,
  );
  late final _designation = TextEditingController(
    text: widget.visitor?.designation,
  );
  late final _email = TextEditingController(text: widget.visitor?.email);
  late final _mobile = TextEditingController(text: widget.visitor?.mobile);
  late Country? _country = widget.visitor == null
      ? null
      : Country.parse(widget.visitor!.countryCode);
  late VisitingCard? _card = widget.visitor?.card;
  late LeadPriority _priority = widget.visitor?.priority ?? LeadPriority.normal;
  late FollowUpStatus _followUp =
      widget.visitor?.followUp ?? FollowUpStatus.none;
  bool _saving = false;
  bool _picking = false;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _organization.dispose();
    _designation.dispose();
    _email.dispose();
    _mobile.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty ||
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return null;
    }
    return 'Enter a valid email address.';
  }

  String? _validateMobile(String? value) {
    final mobile = value?.trim() ?? '';
    if (mobile.isEmpty) return null;
    final normalized = mobile.replaceAll(RegExp(r'[\s().-]'), '');
    if (RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(normalized)) return null;
    return 'Include the country code, such as +91.';
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final previous = widget.visitor;
      // Keep the original ID and registration timestamp when editing.
      await widget.onSave(
        Visitor(
          id: previous?.id ?? _newId,
          name: _name.text.trim(),
          organization: _organization.text.trim(),
          designation: _designation.text.trim(),
          mobile: _mobile.text.trim(),
          email: _email.text.trim(),
          countryCode: _country!.countryCode,
          createdAt: previous?.createdAt ?? DateTime.now(),
          createdBy: previous?.createdBy,
          updatedAt: previous?.updatedAt,
          priority: _priority,
          followUp: _followUp,
          card: _card!,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    required int maxLength,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    String? hint,
    String? autofillHint,
  }) => TextFormField(
    controller: controller,
    enabled: !_saving,
    keyboardType: keyboard,
    textInputAction: TextInputAction.next,
    autofillHints: autofillHint == null ? null : [autofillHint],
    validator: (value) => (value?.trim().runes.length ?? 0) > maxLength
        ? 'Use at most $maxLength characters.'
        : validator?.call(value),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tabletOrDesktop = MediaQuery.sizeOf(context).width >= 600;
    final fields = [
      _field(
        _name,
        'Visitor Name *',
        Icons.person_outline,
        maxLength: 200,
        validator: _required,
        autofillHint: AutofillHints.name,
      ),
      _field(
        _organization,
        'Organization / Hospital *',
        Icons.domain_outlined,
        maxLength: 250,
        validator: _required,
        autofillHint: AutofillHints.organizationName,
      ),
      _field(
        _designation,
        'Designation',
        Icons.work_outline,
        maxLength: 200,
        autofillHint: AutofillHints.jobTitle,
      ),
      _field(
        _mobile,
        'Mobile Number',
        Icons.phone_outlined,
        maxLength: 32,
        validator: _validateMobile,
        keyboard: TextInputType.phone,
        hint: '+91 98765 43210',
        autofillHint: AutofillHints.telephoneNumber,
      ),
      _field(
        _email,
        'Email Address',
        Icons.mail_outline,
        maxLength: 254,
        validator: _validateEmail,
        keyboard: TextInputType.emailAddress,
        autofillHint: AutofillHints.email,
      ),
      CountrySelector(
        country: _country,
        onChanged: (country) => _country = country,
      ),
      DropdownButtonFormField<LeadPriority>(
        isExpanded: true,
        initialValue: _priority,
        decoration: const InputDecoration(
          labelText: 'Lead priority',
          prefixIcon: Icon(Icons.flag_outlined),
        ),
        items: LeadPriority.values
            .map(
              (value) =>
                  DropdownMenuItem(value: value, child: Text(value.label)),
            )
            .toList(),
        onChanged: _saving
            ? null
            : (value) => setState(() => _priority = value!),
      ),
      DropdownButtonFormField<FollowUpStatus>(
        isExpanded: true,
        initialValue: _followUp,
        decoration: const InputDecoration(
          labelText: 'Follow-up status',
          prefixIcon: Icon(Icons.schedule_outlined),
        ),
        items: FollowUpStatus.values
            .map(
              (value) =>
                  DropdownMenuItem(value: value, child: Text(value.label)),
            )
            .toList(),
        onChanged: _saving
            ? null
            : (value) => setState(() => _followUp = value!),
      ),
    ];
    final information = AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, field) in fields.indexed) ...[
            if (index != 0) SizedBox(height: tabletOrDesktop ? 14 : 10),
            field,
          ],
        ],
      ),
    );
    final card = VisitingCardPicker(
      initialCard: widget.visitor?.card,
      enabled: !_saving,
      onChanged: (card) => _card = card,
      onBusyChanged: (busy) => setState(() => _picking = busy),
    );
    return Form(
      key: _form,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tabletOrDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: information),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: card),
              ],
            )
          else ...[
            information,
            const SizedBox(height: 20),
            card,
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: tabletOrDesktop ? 240 : double.infinity,
              child: FilledButton.icon(
                onPressed: _saving || _picking ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving
                      ? 'Saving…'
                      : widget.visitor == null
                      ? 'Save Visitor'
                      : 'Save Changes',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
