import 'dart:math';

class BeginnerTipService {
  final Random _random = Random();

  final List<String> beginnerTips = [
    // Basics
    "Start with short distances like 1–2 km. Build gradually.",
    "Consistency is more important than speed for beginners.",
    "Run at a comfortable pace where you can still talk.",

    // Form
    "Keep your back straight and shoulders relaxed.",
    "Try to land mid-foot instead of heavy heel striking.",
    "Maintain a steady cadence between 160–180 steps per minute.",

    // Injury
    "Do not increase your weekly distance by more than 10%.",
    "If you feel pain (not fatigue), stop immediately.",
    "Always warm up before your run.",

    // Breathing
    "Try a 2:2 breathing rhythm while running.",
    "Breathe through both nose and mouth for better oxygen intake.",

    // Nutrition
    "Drink water before your run to stay hydrated.",
    "Avoid heavy meals before running.",

    // Motivation
    "Small progress is still progress. Keep going.",
    "Do not compare your pace with others.",
    "Focus on building the habit first.",
  ];

  String getRandomTip() {
    return beginnerTips[_random.nextInt(beginnerTips.length)];
  }
}
