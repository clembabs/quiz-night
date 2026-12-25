import 'dart:math';

/// Team names that belong together, dealt at random when the host picks Teams.
/// Shapes are left out on purpose: they mark the answer buttons.
abstract final class TeamSets {
  /// Every set has [HostSetupLimits.teams].max names, all short enough for
  /// the big screen.
  static const all = [
    [
      'Lions',
      'Sharks',
      'Wolves',
      'Eagles',
      'Cobras',
      'Panthers',
      'Rhinos',
      'Falcons',
    ],
    ['Fire', 'Water', 'Wind', 'Earth', 'Thunder', 'Ice', 'Lava', 'Storm'],
    [
      'Comets',
      'Rockets',
      'Meteors',
      'Planets',
      'Stars',
      'Moons',
      'Galaxies',
      'Satellites',
    ],
    [
      'Marbles',
      'Hopscotch',
      'Tug of War',
      'Hide and Seek',
      'Dodgeball',
      'Skipping Rope',
      'Musical Chairs',
      'Freeze Tag',
    ],
    [
      'Jollof',
      'Suya',
      'Puff Puff',
      'Chin Chin',
      'Akara',
      'Plantain',
      'Moi Moi',
      'Egusi',
    ],
    [
      'Drums',
      'Trumpets',
      'Guitars',
      'Pianos',
      'Violins',
      'Flutes',
      'Shakers',
      'Saxophones',
    ],
  ];

  /// A random set in random order, never the one [current] came from.
  static List<String> deal(Random random, {List<String> current = const []}) {
    final others = [
      for (final set in all)
        if (current.isEmpty || !set.contains(current.first)) set,
    ];
    return [...others[random.nextInt(others.length)]]..shuffle(random);
  }
}
