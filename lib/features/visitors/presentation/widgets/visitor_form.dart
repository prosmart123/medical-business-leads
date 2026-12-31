import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../data/ocr/card_details.dart';
import '../../data/ocr/card_reader.dart';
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
  late VisitingCard? _backCard = widget.visitor?.backCard;
  String _frontText = '';
  String _backText = '';
  late LeadPriority _priority = widget.visitor?.priority ?? LeadPriority.normal;
  late FollowUpStatus _followUp =
      widget.visitor?.followUp ?? FollowUpStatus.none;
  bool _saving = false;
  bool _picking = false;
  bool _submitted = false;
  bool _scanning = false;
  int _scanVersion = 0;
  String? _scanMessage;
  final _automaticValues = <TextEditingController, String>{};
  String? _automaticCountry;

  Future<void> _cardChanged(VisitingCard? card, {bool back = false}) async {
    if (back) {
      _backCard = card;
      _backText = '';
    } else {
      _card = card;
      _frontText = '';
    }
    if (widget.visitor != null) return;
    final version = ++_scanVersion;
    final bytes = card?.bytes;
    setState(() {
      for (final entry in _automaticValues.entries) {
        if (entry.key.text == entry.value) entry.key.clear();
      }
      _automaticValues.clear();
      if (_country?.countryCode == _automaticCountry) _country = null;
      _automaticCountry = null;
      _scanning = bytes != null;
      _scanMessage = null;
    });
    if (bytes == null && _frontText.isEmpty && _backText.isEmpty) return;
    try {
      if (bytes != null) {
        final text = await readCardText(bytes);
        if (!mounted || version != _scanVersion) return;
        if (back) {
          _backText = text;
        } else {
          _frontText = text;
        }
      }
      final details = CardDetails.parse([_frontText, _backText].join('\n'));
      if (!mounted || version != _scanVersion) return;
      setState(() {
        final values = {
          _name: details.name,
          _organization: details.organization,
          _designation: details.designation,
          _mobile: details.mobile,
          _email: details.email,
        };
        for (final entry in values.entries) {
          final controller = entry.key;
          if (controller.text.trim().isEmpty) {
            controller.text = entry.value;
            _automaticValues[controller] = entry.value;
          }
        }
        if (_country == null) {
          _country = details.country;
          _automaticCountry = details.country?.countryCode;
        }
        _scanMessage = details.isEmpty
            ? 'No details recognized. Enter visitor information manually.'
            : 'Scan complete. Review the details and fill any missing fields.';
      });
    } catch (_) {
      if (!mounted || version != _scanVersion) return;
      setState(
        () => _scanMessage =
            'Could not scan this card. Try another photo or enter details manually.',
      );
    } finally {
      if (mounted && version == _scanVersion) {
        setState(() => _scanning = false);
      }
    }
  }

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
    if (_saving || _picking || _scanning) return;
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
          card: _card,
          backCard: _backCard,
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
        key: ValueKey(_country?.countryCode),
        country: _country,
        onChanged: (country) => setState(() {
          _country = country;
          _automaticCountry = null;
        }),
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
      label: 'Front of visiting card (optional)',
      enabled: !_saving && !_scanning && !_picking,
      onChanged: (value) => _cardChanged(value),
      onBusyChanged: (busy) => setState(() => _picking = busy),
    );
    final backCard = VisitingCardPicker(
      initialCard: widget.visitor?.backCard,
      label: 'Back of visiting card (optional)',
      enabled: !_saving && !_scanning && !_picking,
      onChanged: (value) => _cardChanged(value, back: true),
      onBusyChanged: (busy) => setState(() => _picking = busy),
    );
    final cardSides = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [card, const SizedBox(height: 16), backCard],
    );
    final scanPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Scan a visiting card',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        const Text(
          'Scan a card to fill details automatically, or enter details manually.',
        ),
        const SizedBox(height: 12),
        cardSides,
        if (_scanning) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          const Text('Reading visiting card…'),
        ],
        if (_scanMessage != null) ...[
          const SizedBox(height: 12),
          Text(_scanMessage!),
        ],
      ],
    );
    final review = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Review visitor details',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        information,
      ],
    );
    return Form(
      key: _form,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.visitor == null && tabletOrDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: scanPanel),
                const SizedBox(width: 24),
                Expanded(flex: 6, child: review),
              ],
            )
          else if (widget.visitor == null) ...[
            scanPanel,
            const SizedBox(height: 24),
            review,
          ] else if (tabletOrDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: information),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: cardSides),
              ],
            )
          else ...[
            information,
            const SizedBox(height: 20),
            cardSides,
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: tabletOrDesktop ? 240 : double.infinity,
              child: FilledButton.icon(
                onPressed: _saving || _picking || _scanning ? null : _save,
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
