import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';

class CountrySelector extends StatelessWidget {
  const CountrySelector({
    super.key,
    required this.country,
    required this.onChanged,
  });

  final Country? country;
  final ValueChanged<Country> onChanged;

  @override
  Widget build(BuildContext context) {
    return FormField<Country>(
      initialValue: country,
      validator: (value) => value == null ? 'Select a country.' : null,
      builder: (field) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showCountryPicker(
          context: context,
          onSelect: (value) {
            field.didChange(value);
            onChanged(value);
          },
        ),
        child: InputDecorator(
          isEmpty: field.value == null,
          decoration: InputDecoration(
            labelText: 'Country *',
            prefixIcon: const Icon(Icons.language),
            suffixIcon: const Icon(Icons.keyboard_arrow_down),
            errorText: field.errorText,
          ),
          child: Text(
            field.value?.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
