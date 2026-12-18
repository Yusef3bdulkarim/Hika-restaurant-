// Dev promo codes for the Emulator and hika-dev (plan menu/07-06). The public codes come from the design
// page M4-14 Offers. The doc id is the code, so a re-run overwrites the same docs.

import { daysFromNow, type SeedDoc } from './menu-data.ts';

export const promoCodes: SeedDoc[] = [
  {
    id: 'HIKA20',
    data: {
      public: true,
      active: true,
      type: 'percent',
      value: 20,
      maxDiscount: 50,
      minOrder: 200,
      endsAt: daysFromNow(1),
    },
  },
  {
    id: 'FETEER15',
    data: {
      public: true,
      active: true,
      type: 'amount',
      value: 15,
      minOrder: 150,
      endsAt: daysFromNow(20),
    },
  },
  {
    // Not on any page: the rules must keep it away from the app.
    id: 'VIP30',
    data: { public: false, active: true, type: 'percent', value: 30, endsAt: daysFromNow(30) },
  },
  {
    // Ended yesterday: the expired state of the cart bill (plan cart/01-10).
    id: 'OLD10',
    data: { public: false, active: true, type: 'percent', value: 10, endsAt: daysFromNow(-1) },
  },
];
