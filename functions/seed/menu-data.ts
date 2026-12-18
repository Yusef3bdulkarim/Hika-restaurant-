// Dev menu for the Emulator and hika-dev (plan menu/01-11). Names and prices come from the design pages
// M4-11 Menu, M4-12 Item and M4-13 Meal. A value marked `design range` is not on any page and was picked
// to fit the prices around it. Doc ids are fixed, so a re-run overwrites the same docs.

type SizeKey = 'small' | 'medium' | 'large';

export interface SeedDoc {
  id: string;
  data: Record<string, unknown>;
}

interface ItemInput {
  id: string;
  name: string;
  description?: string;
  price?: number;
  sizes?: { key: SizeKey; price: number; soldOut: boolean }[];
  addons?: { id: string; name: string; price: number }[];
  flavors?: { count: number; options: { id: string; name: string }[] };
  discount?: { percent: number; endsAt: Date };
  isBestSeller?: boolean;
  isNew?: boolean;
  soldOut?: boolean;
  // Cross-sell in the cart (plan cart/01 B14).
  showInCart?: boolean;
}

const DAY_MS = 24 * 60 * 60 * 1000;

export const daysFromNow = (days: number) => new Date(Date.now() + days * DAY_MS);

// Small, medium and large, 50 apart (M4-12: 170 / 220 / 270).
const sizes = (small: number, soldOut: SizeKey[] = []) =>
  (['small', 'medium', 'large'] as const).map((key, index) => ({
    key,
    price: small + index * 50,
    soldOut: soldOut.includes(key),
  }));

const pizzaAddons = [
  { id: 'extra-mozzarella', name: 'جبنة موتزاريلا زيادة', price: 30 },
  { id: 'stuffed-crust', name: 'أطراف محشية', price: 40 },
  { id: 'ranch-sauce', name: 'صوص رانش', price: 15 },
  { id: 'extra-olives', name: 'زيتون زيادة', price: 10 },
  // design range: M4-12 shows «4 إضافات أخرى» without names.
  { id: 'extra-peppers', name: 'فلفل ألوان زيادة', price: 10 },
  { id: 'mushroom', name: 'مشروم', price: 20 },
  { id: 'extra-sausage', name: 'سجق زيادة', price: 30 },
  { id: 'extra-pastrami', name: 'بسطرمة زيادة', price: 35 },
];

const sarokhAddons = [
  { id: 'extra-mozzarella', name: 'جبنة موتزاريلا زيادة', price: 30 },
  { id: 'ranch-sauce', name: 'صوص رانش', price: 15 },
  { id: 'extra-olives', name: 'زيتون زيادة', price: 10 },
  { id: 'extra-peppers', name: 'فلفل ألوان زيادة', price: 10 },
  // design range: M4-12 shows «4 إضافات أخرى» without names.
  { id: 'mushroom', name: 'مشروم', price: 20 },
  { id: 'extra-cheddar', name: 'شيدر زيادة', price: 25 },
  { id: 'jalapeno', name: 'هالبينو', price: 10 },
  { id: 'extra-onion', name: 'بصل زيادة', price: 5 },
];

const categories: [id: string, name: string, items: ItemInput[]][] = [
  [
    'pizza',
    'بيتزا',
    [
      {
        id: 'pizza-margherita',
        name: 'بيتزا مارجريتا',
        description: 'موتزاريلا وصوص طماطم وريحان',
        sizes: sizes(130),
        addons: pizzaAddons,
      },
      {
        id: 'pizza-sausage',
        name: 'بيتزا سجق',
        description: 'سجق وفلفل ألوان وبصل وموتزاريلا',
        sizes: sizes(130),
        addons: pizzaAddons,
      },
      {
        id: 'pizza-minced-meat',
        name: 'بيتزا مفروم',
        description: 'لحم مفروم وفلفل ألوان وموتزاريلا',
        sizes: sizes(130),
        addons: pizzaAddons,
      },
      {
        id: 'pizza-mixed-meat',
        name: 'بيتزا ميكس لحوم',
        description: 'سجق ومفروم وبسطرمة وموتزاريلا وصوص طماطم',
        sizes: sizes(170),
        addons: pizzaAddons,
        isBestSeller: true,
      },
      {
        id: 'pizza-mixed-chicken',
        name: 'بيتزا ميكس فراخ',
        description: 'فراخ مشوية وفراخ بانيه وفلفل ألوان وموتزاريلا',
        sizes: sizes(150),
        addons: pizzaAddons,
        isNew: true,
      },
      {
        id: 'pizza-mixed-cheese',
        name: 'بيتزا ميكس جبن',
        description: 'موتزاريلا وشيدر ورومي وجبنة بيضاء',
        sizes: sizes(150),
        addons: pizzaAddons,
      },
      {
        id: 'pizza-pepperoni',
        name: 'بيتزا بيبروني',
        description: 'بيبروني وموتزاريلا وصوص طماطم',
        sizes: sizes(160),
        addons: pizzaAddons,
      },
      {
        // 20 % off 150 → starts from 120 (M4-11).
        id: 'pizza-tuna',
        name: 'بيتزا تونة',
        description: 'تونة وزيتون وبصل وفلفل ألوان وموتزاريلا',
        sizes: sizes(150),
        addons: pizzaAddons,
        discount: { percent: 20, endsAt: daysFromNow(30) },
      },
      {
        id: 'pizza-pastrami',
        name: 'بيتزا بسطرمة',
        description: 'بسطرمة وموتزاريلا وفلفل ألوان',
        sizes: sizes(160),
        addons: pizzaAddons,
      },
      {
        // design range: the small price (the page shows it sold out, with no price).
        id: 'pizza-four-seasons',
        name: 'بيتزا فور سيزون',
        description: 'أربع نكهات في بيتزا واحدة ميكس لحوم وفراخ وتونة وميكس جبن',
        sizes: sizes(160, ['small']),
        addons: pizzaAddons,
        isNew: true,
      },
      {
        id: 'pizza-shrimp',
        name: 'بيتزا جمبري',
        description: 'جمبري وفلفل ألوان وزيتون وموتزاريلا',
        sizes: sizes(180),
        addons: pizzaAddons,
        // 15 % off 180 → starts from 153, sold out (M4-14). design range: the end date (the page hides it).
        discount: { percent: 15, endsAt: daysFromNow(15) },
        soldOut: true,
      },
    ],
  ],
  [
    'feteer',
    'فطير',
    [
      {
        id: 'feteer-mixed-cheese',
        name: 'فطير ميكس جبن',
        description: 'موتزاريلا وشيدر ورومي',
        sizes: sizes(200),
        // 15 % off 200 → starts from 170 (M4-14).
        discount: { percent: 15, endsAt: daysFromNow(25) },
        isBestSeller: true,
      },
      // design range: the rest of the فطير category.
      {
        id: 'feteer-sausage',
        name: 'فطير سجق',
        description: 'سجق وفلفل ألوان وموتزاريلا',
        sizes: sizes(210),
      },
      {
        id: 'feteer-minced-meat',
        name: 'فطير مفروم',
        description: 'لحم مفروم وبصل وموتزاريلا',
        sizes: sizes(210),
      },
      {
        id: 'feteer-mixed-meat',
        name: 'فطير ميكس لحوم',
        description: 'سجق ومفروم وبسطرمة وموتزاريلا',
        sizes: sizes(240),
      },
    ],
  ],
  [
    'sweet-feteer',
    'فطير حلو',
    [
      {
        id: 'sweet-feteer-four-seasons',
        name: 'فطير حلو فور سيزون',
        description: 'أربع نكهات في فطيرة واحدة تختار من القائمة',
        price: 180,
        flavors: {
          count: 4,
          options: [
            { id: 'sugar-milk', name: 'سكر ولبن' },
            { id: 'custard', name: 'كاستر' },
            { id: 'chocolate', name: 'شيكولاتة' },
            { id: 'mixed-chocolate', name: 'ميكس شيكولاتة' },
            { id: 'cream-honey', name: 'قشطة وعسل' },
            { id: 'nuts', name: 'مكسرات' },
            { id: 'lotus', name: 'لوتس' },
          ],
        },
        isNew: true,
      },
      // design range: the rest of the فطير حلو category.
      { id: 'sweet-feteer-sugar-milk', name: 'فطير سكر ولبن', price: 90 },
      { id: 'sweet-feteer-cream-honey', name: 'فطير قشطة وعسل', price: 120 },
    ],
  ],
  [
    'sarokh',
    'صاروخ',
    [
      // Same order as the M4-13 rocket sheet. design range: every price but فراخ 120 and جمبري (+30 in the meal).
      { id: 'sarokh-minced-meat', name: 'صاروخ مفروم', price: 110, addons: sarokhAddons },
      { id: 'sarokh-sausage', name: 'صاروخ سجق', price: 110, addons: sarokhAddons },
      { id: 'sarokh-curry-sausage', name: 'صاروخ سجق كيري', price: 115, addons: sarokhAddons },
      { id: 'sarokh-turkey', name: 'صاروخ رومي', price: 100, addons: sarokhAddons },
      { id: 'sarokh-mixed-chicken', name: 'صاروخ ميكس فراخ', price: 130, addons: sarokhAddons },
      {
        id: 'sarokh-chicken',
        name: 'صاروخ فراخ',
        description: 'فراخ مشوية وفلفل ألوان وموتزاريلا وصوص رانش',
        price: 120,
        addons: sarokhAddons,
        isBestSeller: true,
      },
      { id: 'sarokh-pastrami', name: 'صاروخ بسطرمة', price: 125, addons: sarokhAddons },
      { id: 'sarokh-mixed-cheese', name: 'صاروخ ميكس جبن', price: 110, addons: sarokhAddons },
      { id: 'sarokh-shrimp', name: 'صاروخ جمبري', price: 150, addons: sarokhAddons },
      { id: 'sarokh-tuna', name: 'صاروخ تونة', price: 120, addons: sarokhAddons, soldOut: true },
    ],
  ],
  [
    'crepe',
    'كريب',
    [
      { id: 'crepe-potato', name: 'كريب بطاطس', description: 'بطاطس وموتزاريلا وكاتشب', price: 70 },
      {
        id: 'crepe-pane',
        name: 'كريب بانيه',
        description: 'فراخ بانيه وخس وطماطم ومايونيز',
        price: 90,
        isBestSeller: true,
      },
      {
        id: 'crepe-chicken',
        name: 'كريب فراخ',
        description: 'فراخ مشوية وفلفل ألوان وموتزاريلا',
        price: 120,
        // design range: a simple item on offer (added from its ticket), ending soon. 10 % off 120 → 108.
        discount: { percent: 10, endsAt: daysFromNow(2) },
      },
      {
        id: 'crepe-mixed-cheese',
        name: 'كريب ميكس جبن',
        description: 'موتزاريلا وشيدر ورومي',
        price: 110,
      },
      {
        id: 'crepe-strips',
        name: 'كريب استريبس',
        description: 'استريبس فراخ وصوص رانش وموتزاريلا',
        price: 120,
        isNew: true,
      },
    ],
  ],
  [
    'pasta',
    'باستا',
    [
      {
        id: 'pasta-pepperoni',
        name: 'باستا بيبروني',
        description: 'بيبروني وصوص طماطم وموتزاريلا',
        price: 85,
      },
      {
        id: 'pasta-pastrami',
        name: 'باستا بسطرمة',
        description: 'بسطرمة وصوص وايت وموتزاريلا',
        price: 95,
      },
    ],
  ],
  [
    'hawawshi',
    'حواوشي',
    [
      // design range: both prices (the page shows the whole category sold out).
      {
        id: 'hawawshi-plain',
        name: 'حواوشي سادة',
        description: 'لحم مفروم متبل في عيش بلدي',
        price: 60,
        soldOut: true,
      },
      {
        id: 'hawawshi-cheese',
        name: 'حواوشي بالجبن',
        description: 'لحم مفروم متبل وموتزاريلا',
        price: 75,
        soldOut: true,
      },
    ],
  ],
  [
    'drinks',
    'مشروبات',
    [
      { id: 'drink-water', name: 'مياه معدنية', price: 10 },
      { id: 'drink-can', name: 'كانز', price: 20, showInCart: true },
      // design range.
      { id: 'drink-pepsi-liter', name: 'بيبسي لتر', price: 35 },
    ],
  ],
  [
    'extras',
    'إضافات',
    [
      // design range: every price. These are the meal fries and sauce options.
      { id: 'extra-fries', name: 'باكيت بطاطس', price: 35, showInCart: true },
      { id: 'extra-cheese-fries', name: 'بطاطس بالجبن', price: 50 },
      { id: 'extra-ranch-sauce', name: 'صوص رانش', price: 15 },
      { id: 'extra-bbq-sauce', name: 'صوص باربكيو', price: 15, showInCart: true },
      { id: 'extra-cheese-sauce', name: 'صوص جبنة', price: 15, showInCart: true },
    ],
  ],
];

const toItemData = (categoryId: string, order: number, item: ItemInput) => {
  const data: Record<string, unknown> = {
    categoryId,
    name: item.name,
    order,
    active: true,
    isBestSeller: item.isBestSeller ?? false,
    isNew: item.isNew ?? false,
    soldOut: item.soldOut ?? false,
    showInCart: item.showInCart ?? false,
  };
  if (item.description !== undefined) data.description = item.description;
  if (item.price !== undefined) data.price = item.price;
  if (item.sizes !== undefined) data.sizes = item.sizes;
  if (item.addons !== undefined) data.addons = item.addons;
  if (item.flavors !== undefined) data.flavors = item.flavors;
  if (item.discount !== undefined) data.discount = item.discount;
  return data;
};

export const menuCategories: SeedDoc[] = categories.map(([id, name], index) => ({
  id,
  data: { name, order: index + 1, active: true },
}));

export const menuItems: SeedDoc[] = categories.flatMap(([categoryId, , items]) =>
  items.map((item, index) => ({ id: item.id, data: toItemData(categoryId, index + 1, item) })),
);

const sauceSlot = {
  name: 'الصوص',
  fixed: false,
  defaultItemId: 'extra-ranch-sauce',
  options: [
    { itemId: 'extra-ranch-sauce', priceDiff: 0 },
    { itemId: 'extra-bbq-sauce', priceDiff: 0 },
    { itemId: 'extra-cheese-sauce', priceDiff: 0 },
  ],
};

export const combos: SeedDoc[] = [
  {
    id: 'meal-single',
    data: {
      name: 'وجبة الفرد',
      price: 160,
      oldPrice: 180,
      order: 1,
      active: true,
      soldOut: false,
      slots: [
        {
          name: 'الصاروخ',
          fixed: false,
          defaultItemId: 'sarokh-chicken',
          options: menuItems
            .filter((item) => item.data.categoryId === 'sarokh')
            .map((item) => ({ itemId: item.id, priceDiff: item.id === 'sarokh-shrimp' ? 30 : 0 })),
        },
        {
          name: 'البطاطس',
          fixed: false,
          defaultItemId: 'extra-fries',
          options: [
            { itemId: 'extra-fries', priceDiff: 0 },
            // design range: the cheese fries step up.
            { itemId: 'extra-cheese-fries', priceDiff: 15 },
          ],
        },
        sauceSlot,
      ],
    },
  },
  {
    id: 'combo-night',
    data: {
      name: 'كومبو السهرة',
      price: 265,
      oldPrice: 295,
      order: 2,
      active: true,
      soldOut: false,
      slots: [
        {
          name: 'البيتزا',
          fixed: true,
          defaultItemId: 'pizza-mixed-meat',
          options: [{ itemId: 'pizza-mixed-meat', sizeKey: 'medium', priceDiff: 0 }],
        },
        {
          name: 'البطاطس',
          fixed: false,
          defaultItemId: 'extra-cheese-fries',
          options: [
            { itemId: 'extra-cheese-fries', priceDiff: 0 },
            { itemId: 'extra-fries', priceDiff: 0 },
          ],
        },
        sauceSlot,
      ],
    },
  },
];
