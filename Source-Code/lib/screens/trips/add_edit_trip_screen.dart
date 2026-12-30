import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../utils/date_formatter.dart';
import '../invalid_route_screen.dart';

class AddEditTripScreen extends StatefulWidget {
  const AddEditTripScreen({super.key, this.tripId});

  final String? tripId;

  @override
  State<AddEditTripScreen> createState() => _AddEditTripScreenState();
}

class _AddEditTripScreenState extends State<AddEditTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _origin = TextEditingController();
  final _destination = TextEditingController();
  final _distance = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final tripId = widget.tripId;
    if (tripId == null) return;
    final trip = context.read<TripProvider>().trips.where(
          (item) => item.id == tripId,
        ).firstOrNull;
    if (trip == null) return;
    _name.text = trip.name;
    _origin.text = trip.origin;
    _destination.text = trip.destination;
    _distance.text = trip.distanceKm.toStringAsFixed(1);
    _startDate = trip.startDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _origin.dispose();
    _destination.dispose();
    _distance.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _startDate = date);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final distance = double.tryParse(_distance.text.trim());
    if (distance == null || !distance.isFinite || distance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid distance.')),
      );
      return;
    }
    setState(() => _saving = true);
    final provider = context.read<TripProvider>();
    final tripId = widget.tripId;
    final trip = tripId == null
        ? Trip.create(
            name: _name.text.trim(),
            origin: _origin.text.trim(),
            destination: _destination.text.trim(),
            startDate: _startDate,
            distanceKm: distance,
          )
        : Trip(
            id: tripId,
            name: _name.text.trim(),
            origin: _origin.text.trim(),
            destination: _destination.text.trim(),
            startDate: _startDate,
            distanceKm: distance,
          );
    final result = tripId == null
        ? await provider.addTrip(trip)
        : await provider.updateTrip(trip);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save trip: ${result.message}')),
      );
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tripId = widget.tripId;
    if (tripId != null &&
        !context.watch<TripProvider>().trips.any(
          (trip) => trip.id == tripId,
        )) {
      return const InvalidRouteScreen(
        message: 'This trip no longer exists.',
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tripId == null ? 'Add trip' : 'Edit trip'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Trip name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter a trip name.'
                        : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _origin,
                decoration: const InputDecoration(
                  labelText: 'Origin',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter an origin.'
                        : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _destination,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter a destination.'
                        : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _distance,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Distance',
                  suffixText: 'km',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final number = double.tryParse(value ?? '');
                  if (number == null || !number.isFinite || number <= 0) {
                    return 'Enter a distance greater than zero.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(DateFormatter.format(_startDate)),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ||
                        context.watch<TripProvider>().isSubmitting
                    ? null
                    : _save,
                child: Text(
                  _saving
                      ? 'Saving...'
                      : tripId == null
                          ? 'Add trip'
                          : 'Save changes',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
