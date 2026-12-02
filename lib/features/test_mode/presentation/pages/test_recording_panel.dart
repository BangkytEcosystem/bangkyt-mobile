part of '_pages.dart';

/// The manual label, record and export controls, the same for both engines.
/// Owns the text field, so give it a new key when the label's unit changes.
class _RecordingPanel extends StatefulWidget {
  const _RecordingPanel({
    required this.label,
    required this.hint,
    required this.activeLabel,
    required this.recording,
    required this.recordedRows,
    required this.sessionId,
    required this.onGroundTruth,
    required this.onStartRecording,
    required this.onStopRecording,
    required this.onExport,
    super.key,
  });

  /// Field label, naming the unit the tester should type.
  final String label;
  final String hint;

  /// Line under the field, for example `Label aktif: 45°`.
  final String activeLabel;

  final bool recording;
  final int recordedRows;
  final String? sessionId;

  /// Called with the typed number, or null to clear the label.
  final ValueChanged<double?> onGroundTruth;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;

  /// Returns the failure to show, or null on success.
  final Future<Failure?> Function() onExport;

  @override
  State<_RecordingPanel> createState() => _RecordingPanelState();
}

class _RecordingPanelState extends State<_RecordingPanel> {
  final _groundTruth = TextEditingController();

  @override
  void dispose() {
    _groundTruth.dispose();
    super.dispose();
  }

  void _apply() {
    final value = double.tryParse(
      _groundTruth.text.trim().replaceAll(',', '.'),
    );
    if (value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan angka yang valid.')),
      );
      return;
    }
    widget.onGroundTruth(value);
  }

  void _clear() {
    _groundTruth.clear();
    widget.onGroundTruth(null);
  }

  Future<void> _export() async {
    final failure = await widget.onExport();
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(failure.message)));
  }

  @override
  Widget build(BuildContext context) {
    final secondary = FontTheme.bodySmall.copyWith(
      color: BaseColors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MainTextField(
          label: widget.label,
          hintText: widget.hint,
          controller: _groundTruth,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 8),
        Text(widget.activeLabel, style: secondary),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MainButton(label: 'Terapkan', onPressed: _apply),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MainButton(
                label: 'Hapus',
                styleType: ButtonStyleType.outlined,
                onPressed: _clear,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (widget.recording)
          MainButton(
            label: 'Berhenti rekam',
            variant: ButtonVariant.danger,
            leftIcon: Icons.stop_circle_outlined,
            onPressed: widget.onStopRecording,
          )
        else
          MainButton(
            label: 'Mulai rekam',
            leftIcon: Icons.fiber_manual_record,
            onPressed: widget.onStartRecording,
          ),
        const SizedBox(height: 8),
        Text(
          'Baris terekam: ${widget.recordedRows}'
          '${widget.sessionId == null ? '' : '  (sesi ${widget.sessionId})'}',
          style: secondary,
        ),
        const SizedBox(height: 12),
        MainButton(
          label: 'Ekspor CSV',
          styleType: ButtonStyleType.outlined,
          leftIcon: Icons.ios_share,
          onPressed: widget.recording || widget.recordedRows == 0
              ? null
              : _export,
        ),
        const SizedBox(height: 16),
        Text(
          'Mode uji hanya merekam angka (sudut, fps, keyakinan). '
          'Tidak ada gambar atau koordinat yang disimpan.',
          style: secondary,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BaseColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BaseColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: FontTheme.labelSmall.copyWith(
              color: BaseColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: FontTheme.titleMedium.copyWith(
              color: BaseColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

String _number(double? value, int decimals) =>
    value == null ? '-' : value.toStringAsFixed(decimals);

/// The tester's own number as typed precision (90, not 90.0).
String _plain(double value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';
