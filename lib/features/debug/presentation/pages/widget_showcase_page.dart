part of '_pages.dart';

/// Debug-only gallery of every global widget in each variant and state.
/// Registered in the router only when `kDebugMode` is true.
class WidgetShowcasePage extends StatefulWidget {
  const WidgetShowcasePage({super.key});

  static const String route = '/debug/widgets';

  @override
  State<WidgetShowcasePage> createState() => _WidgetShowcasePageState();
}

class _WidgetShowcasePageState extends State<WidgetShowcasePage> {
  bool _disabled = false;
  bool _loading = false;
  int _navIndex = 0;

  VoidCallback? get _onPressed => _disabled ? null : () {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainAppBar(title: 'Galeri Widget', showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SwitchListTile(
            title: const Text('Nonaktifkan'),
            value: _disabled,
            onChanged: (v) => setState(() => _disabled = v),
          ),
          SwitchListTile(
            title: const Text('Memuat'),
            value: _loading,
            onChanged: (v) => setState(() => _loading = v),
          ),
          _Section(
            title: 'Tombol',
            children: [
              for (final style in ButtonStyleType.values)
                for (final variant in ButtonVariant.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MainButton(
                      label: '${variant.name} / ${style.name}',
                      variant: variant,
                      styleType: style,
                      isLoading: _loading,
                      leftIcon: Icons.play_arrow,
                      onPressed: _onPressed,
                    ),
                  ),
              MainButton(
                label: 'Tidak melebar',
                expand: false,
                onPressed: _onPressed,
              ),
            ],
          ),
          const _Section(
            title: 'Kolom teks',
            children: [
              MainTextField(label: 'Kode pasien', hintText: 'Contoh: P-001'),
              SizedBox(height: 12),
              MainTextField(label: 'Sandi', obscureText: true),
            ],
          ),
          _Section(
            title: 'Chip status',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tone in FeedbackTone.values)
                    StatusChip(label: tone.name, tone: tone),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Banner umpan balik',
            children: [
              for (final tone in FeedbackTone.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FeedbackBanner(
                    message: 'Banner ${tone.name}: turunkan bahu, rileks.',
                    tone: tone,
                  ),
                ),
              // The camera view is a dark picture, so show the overlay on one.
              ColoredBox(
                color: Colors.black,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    spacing: 8,
                    children: [
                      for (final tone in FeedbackTone.values)
                        FeedbackBanner.overlay(
                          message: 'Overlay ${tone.name}',
                          tone: tone,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          _Section(
            title: 'Kartu latihan',
            children: [
              ExerciseCard(
                title: 'Angkat Lengan ke Depan',
                subtitle: '10 pengulangan',
                statusLabel: 'Belum mulai',
                onTap: _onPressed,
              ),
              const SizedBox(height: 12),
              ExerciseCard(
                title: 'Tekuk Siku',
                subtitle: '8 pengulangan',
                statusLabel: 'Selesai',
                statusTone: FeedbackTone.good,
                onTap: _onPressed,
              ),
              const SizedBox(height: 12),
              ExerciseCard(
                title: 'Tanpa status',
                subtitle: 'Kartu tanpa chip',
                onTap: _onPressed,
              ),
            ],
          ),
          _Section(
            title: 'Keadaan kosong',
            children: [
              SizedBox(
                height: 340,
                child: EmptyState(
                  title: 'Belum ada latihan',
                  message: 'Latihan hari ini akan muncul di sini.',
                  actionLabel: 'Muat ulang',
                  onAction: _onPressed,
                ),
              ),
            ],
          ),
          const _Section(
            title: 'Memuat',
            children: [
              SizedBox(
                height: 140,
                child: LoadingView(message: 'Menyiapkan kamera...'),
              ),
            ],
          ),
          _Section(
            title: 'Navigasi bawah',
            children: [
              NavBar(
                currentIndex: _navIndex,
                onTap: (i) => setState(() => _navIndex = i),
                items: const [
                  NavBarItem(
                    label: 'Hari ini',
                    icon: Icons.today_outlined,
                    selectedIcon: Icons.today,
                  ),
                  NavBarItem(
                    label: 'Riwayat',
                    icon: Icons.history,
                    selectedIcon: Icons.history,
                  ),
                  NavBarItem(
                    label: 'Profil',
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: FontTheme.headlineMedium.copyWith(color: BaseColors.primary),
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }
}
