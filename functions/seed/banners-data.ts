// Dev Home banners for the Emulator and hika-dev (plan menu/08-07). The first three come from the design
// page M3-08 Home. A title marked `design range` is not on any page. Targets are the ids in menu-data.ts.
// Doc ids are fixed, so a re-run overwrites the same docs.

import type { SeedDoc } from './menu-data.ts';

type Target = { type: 'item' | 'meal' | 'category'; id: string } | { type: 'offers' };

const banners: [id: string, title: string, target: Target][] = [
  ['combo-night', 'كومبو السهرة', { type: 'meal', id: 'combo-night' }],
  ['pizza-tuna', 'بيتزا تونة', { type: 'item', id: 'pizza-tuna' }],
  [
    'sweet-feteer-four-seasons',
    'فطير حلو فور سيزون',
    { type: 'item', id: 'sweet-feteer-four-seasons' },
  ],
  // Sold out in the menu seed, so the app must hide it and show the two after it.
  ['pizza-shrimp', 'بيتزا جمبري', { type: 'item', id: 'pizza-shrimp' }],
  // design range.
  ['crepe', 'كل أنواع الكريب', { type: 'category', id: 'crepe' }],
  ['offers', 'عروض هيكا', { type: 'offers' }],
];

export const homeBanners: SeedDoc[] = banners.map(([id, title, target], index) => ({
  id,
  data: { title, target, order: index + 1, active: true },
}));
