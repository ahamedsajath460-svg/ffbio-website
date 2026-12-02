// GENERATED from backend/internal/seed/data.json - phrases, palettes and decorations.
// The app is fully offline: no API, no server, no keys.

class LibCategory {
  const LibCategory(this.slug, this.name, this.phrases);
  final String slug, name;
  final List<String> phrases;
}

class LibPalette {
  const LibPalette(this.name, this.colors);
  final String name;
  final List<int> colors; // 0xRRGGBB
}

const libCategories = <LibCategory>[
  LibCategory('attitude', 'Attitude', ['King of Kings', 'No Mercy', 'Born to Rule', 'Dont Mess', 'Silent Killer', 'Boss Mode', 'Fear Me', 'Alpha Male', 'Dark Soul', 'Own Rules', 'Unstoppable', 'Pure Attitude']),
  LibCategory('gaming', 'Gaming', ['Headshot Only', 'Booyah', 'Rush Master', 'Sniper Elite', 'Clutch God', 'Pro Player', 'Rank Pusher', 'Heroic Soul', 'Grandmaster', 'Last Zone', 'One Tap', 'Squad Leader']),
  LibCategory('clan', 'Clan & Guild', ['Guild Leader', 'Clan Legend', 'Team Elite', 'Squad Goals', 'Family First', 'War Ready', 'Brothers', 'Ghost Squad', 'Royal Clan', 'United', 'Top Guild', 'Elite Force']),
  LibCategory('love', 'Love', ['Love You', 'My Queen', 'Only You', 'Forever Mine', 'Heart Beat', 'True Love', 'My Everything', 'Soulmate', 'Sweet Heart', 'Always Yours', 'Mine Forever', 'Love Story']),
  LibCategory('sad', 'Sad', ['Broken Soul', 'Lonely Night', 'Lost Alone', 'Silent Tears', 'Empty Heart', 'Missing You', 'Hurt Inside', 'Fading Away', 'No One', 'Pain Within', 'Cold World', 'Lost Hope']),
  LibCategory('funny', 'Funny', ['Noob Slayer', 'Lag Victim', 'Pro Noob', 'Just Vibing', 'Chill Bro', 'Camper King', 'Snack Break', 'Ping 999', 'Oops Dead', 'Lucky Guy', 'Not Pro', 'Bush Camper']),
  LibCategory('stylish', 'Stylish', ['Royal Vibes', 'Style King', 'Cool Boy', 'Neon Soul', 'Star Boy', 'Golden Era', 'Diamond', 'Swag Mode', 'Ice Cold', 'Rare Gem', 'Classy', 'Legend Vibes']),
  LibCategory('motivation', 'Motivation', ['Never Quit', 'Stay Strong', 'Rise Again', 'Keep Going', 'Be Fearless', 'Dream Big', 'Hustle Hard', 'Stay Humble', 'Believe', 'Work Silently', 'No Limits', 'Win Daily']),
];

const libPalettes = <LibPalette>[
  LibPalette('Fire', [0xFF0000, 0xFF9900]),
  LibPalette('Sunset', [0xFF512F, 0xF09819]),
  LibPalette('Ocean', [0x00C6FF, 0x0072FF]),
  LibPalette('Toxic', [0x39FF14, 0x00FFFF]),
  LibPalette('Royal Gold', [0xFFD700, 0xFF8C00]),
  LibPalette('Candy', [0xFF69B4, 0x00BFFF]),
  LibPalette('Mint', [0x00FFA3, 0x03E1FF]),
  LibPalette('Lava', [0xFF0000, 0xFF4500, 0xFFD700]),
  LibPalette('Rainbow', [0xFF0000, 0xFF9900, 0xFFFF00, 0x00FF00, 0x00BFFF, 0x8B00FF]),
  LibPalette('Aurora', [0x00FF87, 0x60EFFF]),
  LibPalette('Violet Storm', [0x8A2BE2, 0xFF00FF]),
  LibPalette('Ice', [0xFFFFFF, 0x00E5FF]),
  LibPalette('Blood', [0x8B0000, 0xFF0000]),
  LibPalette('Peach', [0xFF9A9E, 0xFECFEF]),
  LibPalette('Galaxy', [0x7F00FF, 0xE100FF]),
  LibPalette('Lime', [0xCCFF00, 0x00FF00]),
  LibPalette('Cherry', [0xFF0844, 0xFFB199]),
  LibPalette('Cyber', [0x00F5FF, 0xFF00E5]),
  LibPalette('Emerald', [0x00B09B, 0x96C93D]),
  LibPalette('Gold Rush', [0xF7971E, 0xFFD200]),
  LibPalette('Pinky', [0xFF0080, 0xFF8CFF]),
  LibPalette('Electric', [0x00FFFF, 0x7B68EE]),
  LibPalette('Fresh', [0x43E97B, 0x38F9D7]),
  LibPalette('Flame Blue', [0x00D2FF, 0x3A47D5]),
  LibPalette('Warm', [0xF83600, 0xF9D423]),
  LibPalette('Purple Rain', [0xDA22FF, 0x9733EE]),
  LibPalette('Silver', [0xFFFFFF, 0xBDBDBD]),
  LibPalette('Tropical', [0xFF512F, 0xDD2476, 0xFFD700]),
  LibPalette('Spring', [0x00FF00, 0xFFFF00]),
  LibPalette('Pastel', [0xFFB6C1, 0xB0E0E6, 0x98FB98]),
  LibPalette('Red Blue', [0xFF0000, 0x0000FF]),
  LibPalette('Sky', [0x87CEEB, 0xFFFFFF]),
  LibPalette('Gold Pink', [0xFFD700, 0xFF1493]),
  LibPalette('Matrix', [0x00FF41, 0x008F11]),
  LibPalette('Magenta Gold', [0xFF00FF, 0xFFD700]),
  LibPalette('Orange Teal', [0xFF8C00, 0x00CED1]),
  LibPalette('Cotton', [0xA18CD1, 0xFBC2EB]),
  LibPalette('Solid White', [0xFFFFFF]),
  LibPalette('Solid Red', [0xFF0000]),
  LibPalette('Solid Cyan', [0x00FFFF]),
];

/// [prefix, suffix] pairs wrapped around a phrase.
const libDecors = <List<String>>[
  ['', ''],
  ['★ ', ' ★'],
  ['꧁', '꧂'],
  ['『', '』'],
  ['【', '】'],
  ['〄 ', ''],
  ['☠ ', ' ☠'],
  ['♛ ', ' ♛'],
  ['✦ ', ' ✦'],
  ['⚡', '⚡'],
  ['♥ ', ' ♥'],
  ['⌈', '⌋'],
  ['ツ', ''],
  ['༺', '༻'],
  ['•°', '°•'],
  ['★彡', '彡★'],
  ['❖ ', ' ❖'],
  ['☆ ', ' ☆'],
  ['✿ ', ' ✿'],
  ['⚔ ', ' ⚔'],
  ['◥', '◤'],
  ['▶ ', ' ◀'],
  ['♠ ', ' ♠'],
  ['☬ ', ' ☬'],
];
