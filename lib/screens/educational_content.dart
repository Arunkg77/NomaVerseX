import 'package:flutter/material.dart';

class EducationalContent extends StatelessWidget {
  const EducationalContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn the Concepts'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          InfoCard(
            title: 'What is NOMA?',
            icon: Icons.device_hub,
            content: 'Non-Orthogonal Multiple Access is a 5G technology that allows multiple users to share the same radio resources (time and frequency) at once. It achieves this by assigning different power levels to users and using a clever cancellation technique at the receiver.',
          ),
          InfoCard(
            title: 'How NOMA Works: The Party Analogy',
            icon: Icons.people,
            content: "Imagine a cell tower talking to a near user (quietly) and a far user (LOUDLY) at the same time. The far user only hears the LOUD signal. The near user hears both, but is smart enough to decode the LOUD signal first, digitally subtract it, and then easily read its own quiet message. This is called Successive Interference Cancellation (SIC).",
          ),
          InfoCard(
            title: 'Massive MIMO (Many Antennas)',
            icon: Icons.settings_input_antenna,
            content: 'Instead of one large antenna, Massive MIMO uses hundreds of small antennas at the base station. This allows it to form highly focused "pencil beams" of energy directly at each user, boosting signal strength and drastically reducing interference.',
          ),
          InfoCard(
            title: 'Millimeter Wave (mmWave)',
            icon: Icons.waves,
            content: 'mmWave uses very high-frequency radio waves that provide enormous bandwidth, leading to incredibly fast speeds. The downside is they have a short range and are easily blocked by obstacles, relying on a clear Line-of-Sight (LOS) path.',
          ),
          InfoCard(
            title: 'The Power of Combination',
            icon: Icons.bolt,
            content: 'By combining NOMA (more users), Massive MIMO (stronger signals), and mmWave (more bandwidth), we can create a network with massive capacity, meeting the demands of future applications.',
          ),
        ],
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final String title;
  final String content;
  final IconData icon;

  const InfoCard({
    super.key,
    required this.title,
    required this.content,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 32, color: Colors.deepPurpleAccent),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
