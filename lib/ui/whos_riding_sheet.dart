/// "Who's riding?": Me, or someone else by name and mobile number.
library;

import 'package:flutter/material.dart';

import '../core/passenger.dart';
import 'appearance_settings.dart' show sgStrings;
import 'sg_text.dart';
import 'sg_tokens.dart';
import 'sg_widgets.dart';

/// The rider's answer; [passenger] null means "Me".
class RidingAnswer {
  const RidingAnswer(this.passenger);
  final Passenger? passenger;
}

/// Null when the sheet is closed without answering: nothing is booked.
Future<RidingAnswer?> showWhosRidingSheet(
  BuildContext context, {
  required String countryCode,
}) => showModalBottomSheet<RidingAnswer>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: SgColors.bg200,
  builder: (_) => WhosRidingSheet(countryCode: countryCode),
);

class WhosRidingSheet extends StatefulWidget {
  const WhosRidingSheet({super.key, required this.countryCode});
  final String countryCode;

  @override
  State<WhosRidingSheet> createState() => _WhosRidingSheetState();
}

class _WhosRidingSheetState extends State<WhosRidingSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _other = false;
  String? _nameError;
  String? _phoneError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    final l = sgStrings(context);
    final name = _name.text.trim();
    final phone = passengerPhoneE164(_phone.text, widget.countryCode);
    setState(() {
      _nameError = name.isEmpty ? l.passengerNameRequired : null;
      _phoneError = phone == null ? l.passengerPhoneInvalid : null;
    });
    if (name.isEmpty || phone == null) return;
    Navigator.of(
      context,
    ).pop(RidingAnswer(Passenger(name: name, phone: phone)));
  }

  @override
  Widget build(BuildContext context) {
    final l = sgStrings(context);
    final dial = widget.countryCode.toUpperCase() == 'US' ? '+1 ' : '+91 ';
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        SgSpace.s4,
        SgSpace.s4,
        SgSpace.s4,
        SgSpace.s4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.whosRiding, style: SgText.heading),
          SizedBox(height: SgSpace.s3),
          SgPrimaryButton(
            key: const Key('riding_me'),
            label: l.ridingMe,
            onPressed: () =>
                Navigator.of(context).pop(const RidingAnswer(null)),
          ),
          SizedBox(height: SgSpace.s3),
          if (!_other)
            OutlinedButton(
              key: const Key('riding_other'),
              onPressed: () => setState(() => _other = true),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: SgSpace.s3),
                child: Text(l.ridingSomeoneElse),
              ),
            )
          else ...[
            TextField(
              key: const Key('passenger_name'),
              controller: _name,
              autofocus: true,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l.passengerNameLabel,
                errorText: _nameError,
                counterText: '',
              ),
            ),
            SizedBox(height: SgSpace.s3),
            TextField(
              key: const Key('passenger_phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l.passengerPhoneLabel,
                prefixText: dial,
                errorText: _phoneError,
              ),
              onSubmitted: (_) => _submit(),
            ),
            SizedBox(height: SgSpace.s3),
            OutlinedButton(
              key: const Key('riding_continue'),
              onPressed: _submit,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: SgSpace.s3),
                child: Text(l.signInContinue),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
