import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

class DropdownInput<T> extends StatelessWidget {
  final String hintText;
  final List<T> options;
  final T? value; // Make value nullable to avoid null operator issues
  final String Function(T?) getLabel; // Make T nullable in getLabel
  final void Function(T?) onChanged;

  const DropdownInput({
    super.key,
    this.hintText = 'Please select an Option',
    this.options = const [],
    required this.getLabel,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: DropdownButtonHideUnderline(
        child: FormBuilderDropdown(
          decoration: InputDecoration(
            hintStyle: const TextStyle(),
            //   contentPadding: const EdgeInsets.only(top: 15),
            hintText: hintText,
            //     isDense: true,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(
                color: Colors.black, // Customize this as per your need
                width: 0.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(
                color: Colors.black, // Customize this as per your need
                width: 0.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(
                color: Colors.black, // Customize this as per your need
                width: 0.5,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(
                color: Colors.black, // Customize this as per your need
                width: 0.5,
              ),
            ),
          ),

          name: 'name',
          isExpanded: true,
          isDense: true,

          items: options.map((option) {
            return DropdownMenuItem(
              value: option,
              child: Text(getLabel(option)), // Handle null case in getLabel
            );
          }).toList(),
          onChanged: onChanged, // Pass the callback to onChanged
        ),
      ),
    );
  }
}
