import { describe, expect, test } from 'vitest';

import { defaultCenter, deliveryAreas, type LatLng, parseCenter } from '../../../seed/areas-data.js';
import { readDeliveryArea } from '../../../src/core/delivery-area.js';

const centers: LatLng[] = [
  defaultCenter,
  { lat: 0, lng: 0 },
  { lat: 60, lng: 25 },
  { lat: -45.5, lng: -70.25 },
  { lat: 10, lng: 180 },
  { lat: 90, lng: 0 },
];

function areaCenters(center: LatLng, group: 'city' | 'village'): LatLng[] {
  return deliveryAreas(center)
    .filter(({ data }) => data.group === group)
    .map(({ data }) => data.center as LatLng);
}

// Haversine, apart from the formula the seed uses.
function distanceKm(a: LatLng, b: LatLng): number {
  const rad = (degrees: number): number => (degrees * Math.PI) / 180;
  const h =
    Math.sin(rad(b.lat - a.lat) / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(rad(b.lng - a.lng) / 2) ** 2;
  return 2 * 6371 * Math.asin(Math.sqrt(h));
}

describe('deliveryAreas', () => {
  test('should hold the areas of the plan', () => {
    const rows = deliveryAreas(defaultCenter).map(({ id, data }) => [
      id,
      data.name,
      data.group,
      data.fee,
      data.minutes,
      data.minOrder,
      data.limitKm,
      data.open,
    ]);

    expect(rows).toEqual([
      ['city-a', 'منطقة أ', 'city', 15, 30, 100, null, true],
      ['city-b', 'منطقة ب', 'city', 20, 40, 100, null, true],
      ['city-c', 'منطقة ج', 'city', 25, 45, 100, null, true],
      ['city-d', 'منطقة د', 'city', 30, 60, 100, null, true],
      ['village-banayin', 'البنائين', 'village', 40, 50, 150, null, true],
      ['village-b', 'قرية ب', 'village', 45, 55, 150, null, true],
      ['village-c', 'قرية ج', 'village', 50, 60, 150, 2, true],
      ['village-d', 'قرية د', 'village', null, null, 150, null, true],
    ]);
  });

  test('should hold only the fields of the schema when seeded', () => {
    const fields = ['center', 'fee', 'group', 'limitKm', 'minOrder', 'minutes', 'name', 'open'];

    for (const { data } of deliveryAreas(defaultCenter)) expect(Object.keys(data).sort()).toEqual(fields);
  });

  test.each(centers)('should pass the server reader when the center is $lat,$lng', (center) => {
    for (const { id, data } of deliveryAreas(center)) expect(readDeliveryArea(id, data), id).not.toBeNull();
  });

  test.each(centers)('should put each city area about 1 km from the next when the center is $lat,$lng', (center) => {
    const cities = areaCenters(center, 'city');

    for (const city of cities) {
      const nearest = Math.min(...cities.filter((other) => other !== city).map((other) => distanceKm(city, other)));
      expect(nearest).toBeCloseTo(1, 2);
    }
  });

  test.each(centers)('should put the villages 3 to 6 km away when the center is $lat,$lng', (center) => {
    const distances = areaCenters(center, 'village').map((village) => distanceKm(center, village));

    expect(distances.map((km) => Number(km.toFixed(2)))).toEqual([3, 4, 5, 6]);
  });
});

describe('parseCenter', () => {
  test.each([
    ['30.5,31.25', { lat: 30.5, lng: 31.25 }],
    ['30.5, 31.25', { lat: 30.5, lng: 31.25 }],
    ['-90,180', { lat: -90, lng: 180 }],
  ])('should read the point when given %j', (raw, point) => {
    expect(parseCenter(raw)).toEqual(point);
  });

  test.each(['', '30', '30,', ',31', '30,31,32', '30 31', 'a,b', 'NaN,31', '1e1,31', '90.1,31', '30,-180.1'])(
    'should return null when given %j',
    (raw) => {
      expect(parseCenter(raw)).toBeNull();
    },
  );
});
