// Dev delivery areas for the Emulator and hika-dev (plan address/01 task 11). Names, fees and times come
// from the address design pages. Doc ids are fixed, so a re-run overwrites the same docs.

import type { SeedDoc } from './menu-data.ts';

export interface LatLng {
  lat: number;
  lng: number;
}

interface Area {
  id: string;
  name: string;
  group: 'city' | 'village';
  fee: number | null;
  minutes: number | null;
  minOrder: number;
  limitKm: number | null;
  // Where the area is, seen from the center. The bearing is in degrees clockwise from north.
  km: number;
  bearing: number;
}

// A made-up test center: whole degrees in the empty Western Desert, not a place anyone lives in.
export const defaultCenter: LatLng = { lat: 27, lng: 29 };

const areas: Area[] = [
  { id: 'city-a', name: 'منطقة أ', group: 'city', fee: 15, minutes: 30, minOrder: 100, limitKm: null, km: 0, bearing: 0 },
  { id: 'city-b', name: 'منطقة ب', group: 'city', fee: 20, minutes: 40, minOrder: 100, limitKm: null, km: 1, bearing: 0 },
  { id: 'city-c', name: 'منطقة ج', group: 'city', fee: 25, minutes: 45, minOrder: 100, limitKm: null, km: 1, bearing: 60 },
  { id: 'city-d', name: 'منطقة د', group: 'city', fee: 30, minutes: 60, minOrder: 100, limitKm: null, km: 1, bearing: 120 },
  { id: 'village-banayin', name: 'البنائين', group: 'village', fee: 40, minutes: 50, minOrder: 150, limitKm: null, km: 3, bearing: 210 },
  { id: 'village-b', name: 'قرية ب', group: 'village', fee: 45, minutes: 55, minOrder: 150, limitKm: null, km: 4, bearing: 270 },
  { id: 'village-c', name: 'قرية ج', group: 'village', fee: 50, minutes: 60, minOrder: 150, limitKm: 2, km: 5, bearing: 330 },
  // By phone: no fee and no time.
  { id: 'village-d', name: 'قرية د', group: 'village', fee: null, minutes: null, minOrder: 150, limitKm: null, km: 6, bearing: 150 },
];

export function deliveryAreas(center: LatLng): SeedDoc[] {
  return areas.map(({ id, km, bearing, ...fields }) => ({
    id,
    data: { ...fields, open: true, center: pointAt(center, km, bearing) },
  }));
}

const CENTER_SHAPE = /^(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)$/;

// `lat,lng`, or null when it is not two numbers in range.
export function parseCenter(raw: string): LatLng | null {
  const match = CENTER_SHAPE.exec(raw);
  if (!match) return null;
  const lat = Number(match[1]);
  const lng = Number(match[2]);
  return Math.abs(lat) <= 90 && Math.abs(lng) <= 180 ? { lat, lng } : null;
}

const EARTH_RADIUS_KM = 6371;

// The great-circle destination formula: a degree of longitude gets shorter away from the equator, and
// this keeps the distances right around any center.
function pointAt(from: LatLng, km: number, bearing: number): LatLng {
  const arc = km / EARTH_RADIUS_KM;
  const direction = toRadians(bearing);
  const fromLat = toRadians(from.lat);
  const lat = Math.asin(
    Math.sin(fromLat) * Math.cos(arc) + Math.cos(fromLat) * Math.sin(arc) * Math.cos(direction),
  );
  const lngShift = Math.atan2(
    Math.sin(direction) * Math.sin(arc),
    Math.cos(fromLat) * Math.cos(arc) - Math.sin(fromLat) * Math.sin(arc) * Math.cos(direction),
  );
  const lng = from.lng + toDegrees(lngShift);
  // Past the 180 line the longitude goes on from the other side.
  return { lat: toDegrees(lat), lng: ((lng + 540) % 360) - 180 };
}

function toRadians(degrees: number): number {
  return (degrees * Math.PI) / 180;
}

function toDegrees(radians: number): number {
  return (radians * 180) / Math.PI;
}
