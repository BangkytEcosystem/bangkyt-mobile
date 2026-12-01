part of '_pages.dart';

/// Placeholder for the "Hari ini" screen; replaced once exercises exist.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const MainAppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hari ini', style: textTheme.headlineLarge),
            if (kDebugMode) ...[
              const SizedBox(height: 24),
              MainButton(
                label: 'Galeri widget (debug)',
                styleType: ButtonStyleType.outlined,
                expand: false,
                leftIcon: Icons.widgets_outlined,
                onPressed: () => context.push(WidgetShowcasePage.route),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
