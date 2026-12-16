import type { BooleanLike } from 'tgui-core/react';

export type PrestigeGrade = {
  level: number;
  unlocked: BooleanLike;
  saved: BooleanLike;
  spent: BooleanLike;
};

export type PrestigeData = {
  level: number;
  max_level: number;
  earned: number;
  next: number | null;
  grades: PrestigeGrade[];
};

export type DebugData = {
  bank: number;
  owner_level: number;
  max_owner_level: number;
  max_room_level: number;
  patrons: number;
  patron_kinds: string[];
};

export type GuestTrouble = 'rowdy' | 'brawl' | 'flight';

export type GuestInfo = {
  id: string;
  name: string;
  kind: string;
  goal: string | null;
  stage: string;
  place: string | null;
  status: number;
  mood: number;
  cause: string | null;
  drunk: number;
  trouble: GuestTrouble | null;
  order: GuestOrder | null;
};

export type GuestOrder = {
  state: 'note' | 'wait' | 'meal';
  time_left: number | null;
  morning: BooleanLike;
  dish: string | null;
  dish_ru?: string | null;
  drink: string | null;
  drink_ru?: string | null;
  portion: number;
  wish: BooleanLike;
  urgent: BooleanLike;
  cutlery: BooleanLike;
  wait: number | null;
};

export type LodgingData = {
  rooms: number;
  taken: number;
  cap: number;
};

export type GuestsData = {
  calls_left: number;
  calls_max: number;
  can_call: BooleanLike;
  open: BooleanLike;
  morning_due: BooleanLike;
  morning_kind: string | null;
  morning_locked: BooleanLike;
  present: GuestInfo[];
  lodging: LodgingData;
  renown: number;
  renown_max: number;
  kinds: GuestKindWeight[];
};

export type ChronicleKind =
  | 'order_served'
  | 'order_failed'
  | 'guest_came'
  | 'guest_fed_up'
  | 'guest_offended'
  | 'guest_killed'
  | 'guest_scared'
  | 'guest_upset'
  | 'shift_done'
  | 'brawl'
  | 'theft'
  | 'theft_stopped'
  | 'rent'
  | 'night'
  | 'upgrade'
  | 'repair'
  | 'damage';

export type ChronicleEntry = {
  id: number;
  kind: ChronicleKind;
  time: string;
  guest?: string;
  killer?: string;
  dish?: string;
  dish_ru?: string | null;
  paid?: number;
  tip?: number;
  spilled?: BooleanLike;
  shift?: string;
  missed?: number;
  room?: number;
  room_name?: string;
  purpose?: string | null;
  grouped?: BooleanLike;
  level?: number;
  count?: number;
};

export type DayPart = 'dawn' | 'day' | 'dusk' | 'night';

export type DayData = {
  part: DayPart;
  next: DayPart;
  left: number | null;
};

export type LevelPerk = {
  level: number;
  threshold: number;
  rent_share: number;
  eviction: number;
  order_tier: number;
  order_wait: number;
  bar_wait: number;
  morning_chance: number;
  leave_chance: number;
  water: BooleanLike;
};

export type GuestKindWeight = {
  kind: string;
  status: number;
  weight: number;
};

export type MenuDepartment = 'kitchen' | 'bar';

export type MenuItem = {
  id: number;
  department: MenuDepartment;
  name: string;
  name_ru?: string | null;
  tier: number;
  price: number;
  icon?: string | null;
  icon_state?: string | null;
  color?: string | null;
};

export type MenuData = {
  listed: Record<MenuDepartment, number[]>;
  max_tier: number;
  minimum: number;
  portion: number;
  prices: number[];
  markups: Record<string, number>;
  markup_min: number;
  markup_max: number;
  markup_step: number;
  markup_fair: number;
  markup_dear: number;
};

export type ShiftRules = {
  id: string;
  departments: MenuDepartment[];
  length: number;
  rest: number;
  interval: number;
  crowd: number;
  wait: number;
  urgent_wait: number;
  urgent_chance: number;
  trick_chance: number;
};

export type ShiftResults = {
  served: number;
  missed: number;
  earned: number;
  tips: number;
  stars: number;
};

export type ShiftBlock = 'rest' | 'menu' | 'locked' | 'seats';

export type ShiftData = {
  id: string;
  active: BooleanLike;
  closing: BooleanLike;
  left: number | null;
  rest_left: number;
  block: ShiftBlock | null;
  workers: string[];
  mine: BooleanLike;
  guests: number;
  served: number;
  missed: number;
  earned: number;
  tips: number;
  results: ShiftResults | null;
};

export type PickedRoom = {
  id: number;
  upgrade_cost: number;
  max_level: number;
  can_grade: BooleanLike;
  repair_cost: number;
};

export type AnnexData = {
  docked: BooleanLike;
  allowed: BooleanLike;
};

export type Data = {
  name: string;
  map: string | null;
  floors: FloorInfo[];
  rooms: RoomInfo[];
  perks: LevelPerk[];
  upgrade_costs: number[];
  soon_pages: string[];
  menu_items: MenuItem[];
  shift_rules: ShiftRules[];

  pages: string[];
  can_manage: BooleanLike;
  is_staff: BooleanLike;
  shifts: ShiftData[];
  viewed_z: number | null;
  picked: PickedRoom | null;
  frame: number[] | null;
  book_balance: number;
  earned_round: number;
  earned_today: number;
  prestige: PrestigeData | null;
  guests: GuestsData | null;
  menu: MenuData | null;
  annex: AnnexData | null;
  occupants: Record<string, string> | null;
  damaged: Record<string, number> | null;
  debug: DebugData | null;
  chronicle: ChronicleEntry[];
  day: DayData | null;
  funds: number | null;
};

export type RoomKind = 'guest' | 'service' | 'common';

export type RoomInfo = {
  id: number;
  group: number;
  name: string;
  kind: RoomKind;
  z: number;
  purpose: string | null;
  level: number;
  beds: number;
};

export type FloorInfo = {
  z: number;
  basement: BooleanLike;
  tiles: number;
};

export type IconInfo = {
  name: string;
  icon: string | null;
  icon_state: string | null;
};

export type ContentLine = IconInfo & {
  id: string;
  count: number;
  missing: number;
  misplaced: number;
  broken: number;
};

export type UpgradeLine = {
  id: string;
  count: number;
  from: IconInfo;
  to: IconInfo;
};

export type TenantInfo = {
  name: string;
  patron: BooleanLike;
  time_left: number | null;
  rent: number;
  away: number | null;
  half: BooleanLike;
  needs: string[];
};

export type RoomPage = 'info' | 'upgrade';

export type RoomData = {
  enterprise: string;
  name: string;
  kind: RoomKind;
  purpose: string | null;
  grouped: BooleanLike;
  parts: string[];
  floors: number[];
  tiles: number;
  beds: number;
  page: RoomPage;
  page_seq: number;
  level: number;
  max_level: number;
  effect: string | null;
  next_effect: string | null;
  upgrade_cost: number;
  can_grade: BooleanLike;
  funds: number;
  rent: number;
  seatings: number;
  contents: ContentLine[];
  upgrades: UpgradeLine[];
  repair_cost: number;
  repair_account_cost: number;
  tenant: TenantInfo | null;
};

export type StockEntry = IconInfo & {
  id: string;
  name_ru?: string | null;
  amount: number;
  price: number;
  buyout: number;
};

export type KegDrink = {
  id: string;
  name: string;
  name_ru?: string | null;
  amount: number;
  custom: BooleanLike;
  price: number;
};

export type KegData = {
  stored: number;
  keg_cap: number;
  volume: number;
  volume_cap: number;
  custom: number;
  custom_cap: number;
  water: number;
  water_cap: number;
  water_id: string;
  keg_volume: number;
  share: number;
  staff: BooleanLike;
  funds: number;
  drinks: KegDrink[];
};

export type StockData = {
  enterprise: string;
  level: number;
  cap: number;
  can_buy: BooleanLike;
  funds: number;
  entries: StockEntry[];
  kegs: KegData | null;
};

export type Locale = {
  language: 'ru' | 'en';
  windowTitle: string;
  enterpriseNames: Record<string, string>;
  pages: Record<string, string>;
  purposes: Record<string, string>;
  enterprisePurposes: Record<string, Record<string, string>>;
  purposeUnknown: string;
  levelNames: string[];
  guestKinds: Record<string, string>;
  labels: {
    yourRole: string;
    roleManager: string;
    roleStaff: string;
    roleOutsider: string;
    shift: string;
    shiftInactive: string;
    shiftOpen: string;
    sectionInProgress: string;
    premises: string;
    premisesMissing: string;
    basement: string;
    guestRooms: string;
    guestRoomsNone: string;
    surveyAgain: string;
    resetView: string;
    legend: string;
    legendHint: string;
    legendEmpty: string;
    roomFinished: string;
    bookBalance: string;
    bookHint: string;
    earnedRound: string;
    earnedToday: string;
  };
  prestige: {
    title: string;
    level: string;
    earned: string;
    next: string;
    nextNone: string;
    roundNote: string;
    gradesTitle: string;
    gradesHint: string;
    gradeLocked: string;
    gradeEmpty: string;
    gradeReady: string;
    gradeSpent: string;
  };
  room: {
    info: string;
    upgrade: string;
    about: string;
    purpose: string;
    floor: string;
    parts: string;
    size: string;
    beds: string;
    level: string;
    effect: string;
    effectNone: string;
    rent: string;
    rentNone: string;
    seatings: string;
    tenant: string;
    tenantNone: string;
    tenantName: string;
    tenantPatron: string;
    tenantStay: string;
    tenantStayForever: string;
    tenantRent: string;
    tenantAway: string;
    tenantHalf: string;
    tenantNeeds: string;
    tenantNeedsNone: string;
    contents: string;
    contentsNone: string;
    effectNow: string;
    effectNext: string;
    upgradeItems: string;
    upgradeItemsNone: string;
    upgradeMaxLevel: string;
    upgradeBlocked: string;
    upgradeNotForSale: string;
    upgradeFunds: string;
    prestigeGrade: string;
    prestigeGradeHint: string;
  };
  guests: {
    title: string;
    hint: string;
    morning: string;
    morningDue: string;
    morningNext: string;
    morningLocked: string;
    calls: string;
    call: string;
    callStaff: string;
    callNone: string;
    callLocked: string;
    entrance: string;
    entranceOpen: string;
    entranceClosed: string;
    present: string;
    presentNone: string;
    who: string;
    doing: string;
    barStay: string;
    barWalk: string;
    tableStay: string;
    tableWalk: string;
    roomStay: string;
    roomWalk: string;
    leaving: string;
    idle: string;
  };
  debug: {
    title: string;
    note: string;
    money: string;
    bank: string;
    ownerLevel: string;
    grant: string;
    rooms: string;
    allRooms: string;
    patrons: string;
    patronsCount: string;
    summon: string;
    clearPatrons: string;
    time: string;
    newDay: string;
    evening: string;
    tired: string;
    moodWorse: string;
    moodBetter: string;
    shiftRest: string;
    trouble: string;
    troubleKinds: Record<string, string>;
  };
  stock: {
    title: string;
    hint: string;
    capacity: string;
    empty: string;
    price: string;
    buy: string;
    funds: string;
  };
  kegs: {
    title: string;
    hint: string;
    stored: string;
    volume: string;
    custom: string;
    noKegs: string;
    empty: string;
    store: string;
    takeEmpty: string;
    fill: string;
    other: string;
    water: string;
    funds: string;
    share: string;
  };
  formatPremises: (floors: number, basements: number, tiles: number) => string;
  formatFloor: (number: number) => string;
  formatTiles: (tiles: number) => string;
  formatBeds: (beds: number) => string;
  formatRepair: (cost: number) => string;
  formatRepairHint: (book: number, account: number) => string;
  formatDamaged: (count: number) => string;
  formatGone: (count: number) => string;
  formatMisplaced: (count: number) => string;
  formatBroken: (count: number) => string;
  formatLevel: (level: number, maxLevel: number) => string;
  formatLevelUp: (level: number, nextLevel: number) => string;
  formatStay: (hours: number, minutes: number) => string;
  formatUpgrade: (cost: number) => string;
  formatRent: (rent: number) => string;
  formatBuy: (cost: number) => string;
  formatCapacity: (cap: number) => string;
  formatUnits: (amount: number) => string;
  formatDrinkCost: (cost: number) => string;
  formatShare: (share: number) => string;
  formatMorningCame: (kind: string) => string;
  formatCalls: (left: number, max: number) => string;
  moods: string[];
  moodCauses: Record<string, string>;
  statuses: string[];
  formatMood: (mood: string, cause: string | undefined) => string;
  drunkSteps: string[];
  troubles: Record<GuestTrouble, string>;
  troubleTasks: Record<GuestTrouble, string>;
  troubleHints: Record<GuestTrouble, string>;
  orders: {
    walk: string;
    note: string;
    wait: string;
    meal: string;
    morning: string;
    debugMorning: string;
    barWait: string;
    barMeal: string;
  };
  formatOrderLeft: (minutes: number) => string;
  menu: {
    cardTitle: string;
    departments: Record<MenuDepartment, string>;
    tiers: Record<MenuDepartment, string[]>;
    search: string;
    nothing: string;
    remove: string;
    clear: string;
    clearConfirm: string;
    followed: string;
    asleep: string;
    kitchenHint: string;
    taskTitle: string;
    markup: string;
    markupAll: string;
    markupCheap: string;
    markupFair: string;
    markupDear: string;
  };
  formatMarkup: (value: number) => string;
  formatMenuMissing: (missing: number) => string;
  formatMenuLocked: (count: number, numeral: string) => string;
  formatMenuTier: (tier: number) => string;
  formatMenuBarHint: (portion: number) => string;
  formatTaskMenu: (departments: string[]) => string;
  shifts: {
    names: Record<string, string>;
    about: Record<string, string>;
    extras: Record<string, string[]>;
    blocks: Record<string, string>;
    start: string;
    stop: string;
    stopConfirm: string;
    join: string;
    quit: string;
    toMenu: string;
    left: string;
    closing: string;
    served: string;
    missed: string;
    guests: string;
    earned: string;
    tips: string;
    workers: string;
    last: string;
    annexTitle: string;
    annexAllowed: string;
    annexBarred: string;
  };
  formatSpan: (minutes: number, seconds: number) => string;
  formatShiftPace: (length: string, interval: string, crowd: number) => string;
  formatShiftWait: (wait: string, urgentWait: string, chance: number) => string;
  formatShiftRest: (clock: string) => string;
  formatShiftMenu: (departments: string[]) => string;
  formatShiftResults: (results: ShiftResults) => string;
  nav: {
    manage: string;
    soon: string;
    soonTag: string;
    soonHint: string;
  };
  subtitles: Record<string, string>;
  roman: string[];
  dayParts: Record<DayPart, string>;
  dayNext: Record<DayPart, string>;
  dayHints: Record<DayPart, string>;
  formatDayLeft: (next: string, clock: string) => string;
  kpi: {
    book: string;
    guests: string;
    premises: string;
    intact: string;
    owner: string;
    maxed: string;
    present: string;
    waiting: string;
    morning: string;
    call: string;
    damaged: string;
  };
  formatToday: (amount: number) => string;
  formatWaiting: (count: number) => string;
  formatToNext: (amount: number) => string;
  tasks: {
    title: string;
    quiet: string;
    locked: string;
    lockedMorning: string;
    lockedLater: string;
    damagedHint: string;
    call: string;
    open: string;
  };
  formatTaskWait: (guest: string, dish: string) => string;
  formatTaskNote: (guest: string) => string;
  formatTaskMood: (guest: string, mood: string) => string;
  formatTaskTrouble: (guest: string, trouble: string) => string;
  formatTaskDamaged: (room: string, count: number) => string;
  formatTaskCalls: (left: number) => string;
  formatTaskUpgrade: (room: string, level: number) => string;
  formatTaskUpgradeCost: (cost: number, funds: number) => string;
  formatLeft: (clock: string) => string;
  chronicle: {
    title: string;
    empty: string;
  };
  formatChronicle: (
    entry: ChronicleEntry,
    guest: string,
    room: string,
  ) => string;
  hall: {
    title: string;
    all: string;
    none: string;
  };
  board: {
    ordersTitle: string;
    ordersNone: string;
    guestsTitle: string;
    lodgingTitle: string;
    kindsTitle: string;
    kindsHint: string;
    kindsNever: string;
    wish: string;
    eating: string;
    carrying: string;
    walking: string;
    atBar: string;
    urgent: string;
    cutlery: string;
  };
  formatPortion: (portion: number) => string;
  formatRenown: (numeral: string, max: string) => string;
  formatLodging: (cap: number, rooms: number) => string;
  formatLodgingTaken: (taken: number, cap: number) => string;
  perks: {
    title: string;
    hint: string;
    now: string;
    next: string;
    threshold: string;
    rentShare: string;
    eviction: string;
    evictionNever: string;
    orderTier: string;
    orderWait: string;
    barWait: string;
    morning: string;
    leave: string;
    water: string;
    waterNone: string;
  };
  formatPercent: (value: number) => string;
  formatHours: (hours: number) => string;
  formatMinutes: (minutes: number) => string;
  formatTiers: (tier: number) => string;
  formatOwnerLevel: (numeral: string, max: string) => string;
};

export type PageProps = {
  locale: Locale;
  pageId: string;
  onNavigate: (pageId: string) => void;
};
