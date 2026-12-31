/// A material to cut the gem from.
enum Stone {
  jasper('Jasper', '#e0442e', roughness: 0.25, clearcoat: 0.6),
  sapphire('Sapphire', '#1f6bff', roughness: 0.12, clearcoat: 0.6, iridescence: 0.3),
  emerald('Emerald', '#0fbf6b', roughness: 0.15, clearcoat: 0.6),
  gold('Gold', '#ffb52e', metallic: 1, roughness: 0.14);

  const Stone(
    this.label,
    this.color, {
    this.metallic = 0,
    this.roughness = 0,
    this.clearcoat = 0,
    this.iridescence = 0,
  });

  final String label;
  final String color;
  final double metallic;
  final double roughness;
  final double clearcoat;
  final double iridescence;
}
