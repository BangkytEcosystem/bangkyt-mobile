part of '_pages.dart';

/// Placeholder for the "Hari ini" screen; replaced once exercises exist.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('bangkyt')),
      body: Center(child: Text('Hari ini', style: textTheme.headlineLarge)),
    );
  }
}
