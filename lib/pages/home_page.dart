import 'package:material_ui/material_ui.dart';

import '../models/habit_tip.dart';
import '../models/quote.dart';
import '../services/habit_tip_service.dart';
import '../services/quote_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.isDarkMode,
    required this.onDarkModeChanged,
  });

  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<Quote> _quoteFuture;
  late Future<List<HabitTip>> _tipsFuture;
  int _tipIndex = 0;

  @override
  void initState() {
    super.initState();
    _quoteFuture = QuoteService.fetchRandomQuote();
    _tipsFuture = HabitTipService.loadTips();
  }

  void _loadAnotherQuote() {
    final nextQuote = QuoteService.fetchRandomQuote();
    setState(() {
      _quoteFuture = nextQuote;
    });
  }

  void _showNextTip(int tipCount) {
    setState(() {
      _tipIndex = (_tipIndex + 1) % tipCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            subtitle: const Text('Save this setting on this device'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: widget.isDarkMode,
            onChanged: widget.onDarkModeChanged,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: FutureBuilder<List<HabitTip>>(
                  future: _tipsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError || snapshot.data!.isEmpty) {
                      return const Text('Could not load habit tips.');
                    }

                    final tips = snapshot.data!;
                    final tip = tips[_tipIndex % tips.length];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Habit tip',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tip.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(tip.description),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _showNextTip(tips.length),
                          icon: const Icon(Icons.lightbulb_outline),
                          label: const Text('Another tip'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily inspiration',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<Quote>(
                      future: _quoteFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Could not load a quote. Check your internet and try again.',
                              ),
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: _loadAnotherQuote,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Try again'),
                              ),
                            ],
                          );
                        }

                        final quote = snapshot.data!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '“${quote.text}”',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text('— ${quote.author}'),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _loadAnotherQuote,
                              icon: const Icon(Icons.refresh),
                              label: const Text('New quote'),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
