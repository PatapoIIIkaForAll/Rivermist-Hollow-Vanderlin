import type { BooleanLike } from 'tgui-core/react';

export type Feature =
  | 'kitchen'
  | 'commissions'
  | 'grades'
  | 'stores'
  | 'mood'
  | 'trouble'
  | 'gold';

export type PlanSprite = [
  icon: number,
  state: string,
  dir: number,
  plane: number,
  layer: number,
  x?: number,
  y?: number,
  tint?: string | null,
  alpha?: number,
  turn?: number[] | null,
];

export type FloorPlanData = {
  floor: number;
  version: string;
  width: number;
  height: number;
  icons: string[];
  sprites: PlanSprite[];
  looks: number[][];
  cells: (number[] | 0)[];
  owners: number[];
};

export type PrestigeGrade = {
  id: number;
  saved: BooleanLike;
  spent: BooleanLike;
};

export type PrestigeData = {
  level: number;
  max_level: number;
  house: number;
  share: number;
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
  mood: number | null;
  cause: string | null;
  drunk: number;
  trouble: GuestTrouble | null;
  order: GuestOrder | null;
  regular: BooleanLike;
};

export type RegularState = 'here' | 'gone' | 'due';

export type RegularInfo = {
  id: number;
  name: string;
  kind: string;
  status: number;
  favourite: string;
  favourite_ru: string | null;
  offered: BooleanLike;
  visits: number;
  trust: number;
  state: RegularState;
};

export type ReviewInfo = {
  id: number;
  name: string;
  kind: string;
  regular: BooleanLike;
  mark: number;
  praise: string | null;
  grudge: string | null;
  time: string;
};

export type ReviewsData = {
  rating: number | null;
  entries: ReviewInfo[];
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
  regulars: RegularInfo[];
  regulars_max: number;
  reviews: ReviewsData | null;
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
  | 'damage'
  | 'opened'
  | 'closed'
  | 'tax'
  | 'withdrawn'
  | 'deposited'
  | 'hired'
  | 'fired'
  | 'promoted'
  | 'demoted'
  | 'wages'
  | 'hand_on'
  | 'hand_off'
  | 'hand_quit'
  | 'hand_wages'
  | 'sold'
  | 'commission_asked'
  | 'commission_done'
  | 'commission_failed'
  | 'tipped'
  | 'forged'
  | 'pickpocket'
  | 'guest_robbed'
  | 'guest_snatched'
  | 'hand_harassed'
  | 'indecency'
  | 'regular_new'
  | 'regular_came'
  | 'regular_gift'
  | 'regular_lost'
  | 'tavern_sold'
  | 'tavern_taken';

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
  who?: string | null;
  hand?: string;
  role?: string;
  smudged?: BooleanLike;
};

export type DayPart = 'dawn' | 'day' | 'dusk' | 'night';

export type DayData = {
  part: DayPart;
  next: DayPart;
  left: number | null;
};

export type LevelPerk = {
  id: number;
  threshold: number;
  player_limit: number | null;
  rent_share: number;
  eviction: number;
  menu_places: number;
  whim_chance: number;
  order_tier: number;
  order_wait: number;
  bar_wait: number;
  morning_chance: number;
  leave_chance: number;
  water: BooleanLike;
};

export type GuestKindWeight = {
  id: string;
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
  base: number;
  icon?: string | null;
  icon_state?: string | null;
  color?: string | null;
};

export type MenuData = {
  listed: Record<MenuDepartment, number[]>;
  departments: MenuDepartment[];
  places: number;
  portion: number;
  markups: Record<string, number> | null;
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
  crowd: number;
  wait: number;
  urgent_wait: number;
  urgent_chance: number;
};

export type ShiftResults = {
  served: number;
  missed: number;
  earned: number;
  tips: number;
  stars: number;
  record: BooleanLike;
};

export type ShiftBlock =
  | 'rest'
  | 'menu'
  | 'locked'
  | 'seats'
  | 'closed'
  | 'zone';

export type ShiftData = {
  id: string;
  active: BooleanLike;
  closing: BooleanLike;
  left: number | null;
  rest_left: number | null;
  block: ShiftBlock | null;
  workers: string[];
  mine: BooleanLike;
  short: BooleanLike;
  guests: number;
  served: number;
  missed: number;
  earned: number;
  tips: number;
  best: number;
  results: ShiftResults | null;
};

export type PickedRoom = {
  id: number;
  repair_cost: number;
};

export type HouseData = {
  open: BooleanLike;
  zones: { id: string; open: BooleanLike }[];
  tax: number;
  can_withdraw: BooleanLike;
  players: number;
  players_limit: number | null;
  debt: number;
};

export type PersonInfo = {
  id: number;
  name: string;
  title: string | null;
  rank: number;
  wage: number | null;
  owed: number | null;
  dismissed: BooleanLike;
  here: BooleanLike;
  shifts: number;
  paid: number;
  commanded: BooleanLike;
};

export type StaffData = {
  rank: number;
  people: PersonInfo[];
  recruits: { id: string; name: string }[];
  wage_max: number;
  handbook: BooleanLike | null;
};

export type HandInfo = {
  id: number;
  role: string;
  name: string;
  temper: string;
  grade: number;
  look: string;
  about: string;
  portrait: string;
  applicant: BooleanLike;
  on_duty: BooleanLike;
  state: string;
  energy: number;
  mood: number;
  wage: number;
  debt: number;
  posted: BooleanLike;
  bedded: BooleanLike;
  song?: string | null;
  songs?: string[];
  route?: number;
  route_max?: number;
};

export type HandRules = {
  id: string;
  looks: string[];
  wages: number[];
};

export type HandForm = {
  role: string;
  name: string;
  look: string;
  temper: string;
  grade: number;
  about: string;
  portrait: string;
};

export type CookingInfo = {
  id: number;
  name: string;
  name_ru: string | null;
  guest: BooleanLike;
  customer: string | null;
  started: BooleanLike;
};

export type CommissionInfo = {
  id: number;
  town: BooleanLike;
  name: string;
  name_ru: string | null;
  drink: BooleanLike;
  tier: number;
  amount: number;
  given: number;
  reward: number;
  customer: string;
  customer_ru: string;
  left: number;
  ready: BooleanLike;
  mine: BooleanLike;
  tip_max: number;
};

export type ExportInfo = {
  id: number;
  name: string;
  name_ru: string | null;
  drink: BooleanLike;
  amount: number;
  customer: string;
  customer_ru: string;
  time: string;
};

export type SaleItem = {
  id: number;
  department: MenuDepartment;
  name: string;
  name_ru: string | null;
  price: number;
  supply: 'ready' | 'cooked' | null;
};

export type SaleData = {
  enterprise: string;
  seller: string;
  role: string;
  portion: number;
  items: SaleItem[];
};

export type TrystStep =
  | 'whisper'
  | 'kiss'
  | 'caress'
  | 'embrace'
  | 'tease'
  | 'yield';

export type TrystData = {
  language?: string;
  partner: string;
  mutual: BooleanLike;
  partner_pct: number;
  own_pct: number;
  left: number;
  last: TrystStep | null;
  steps: TrystStep[];
};

export type HostHouse = {
  id: string;
  earned: number;
  level: number;
  grades: number[];
  owner: BooleanLike;
  round: number;
};

export type HostPlayer = {
  ckey: string;
  key: string;
  online: BooleanLike;
  name: string;
  houses: HostHouse[];
};

export type HostHouseInfo = {
  id: string;
  thresholds: number[];
};

export type HostData = {
  language?: string;
  houses: HostHouseInfo[];
  grades: number[];
  earned_max: number;
  players: HostPlayer[];
};

export type AnnexData = {
  docked: BooleanLike;
  allowed: BooleanLike;
};

export type Data = {
  language: string;
  translate: BooleanLike;
  name: string;
  floors: FloorInfo[];
  rooms: RoomInfo[];
  perks: LevelPerk[];
  features: Feature[];
  menu_items: MenuItem[];
  shift_rules: ShiftRules[];
  hand_rules: HandRules[];

  pages: string[];
  can_manage: BooleanLike;
  is_staff: BooleanLike;
  shifts: ShiftData[];
  plan?: FloorPlanData;
  picked: PickedRoom | null;
  book_balance: number;
  earned_round: number;
  earned_today: number;
  prestige: PrestigeData | null;
  guests: GuestsData | null;
  menu: MenuData | null;
  annex: AnnexData | null;
  house: HouseData | null;
  staff: StaffData | null;
  hands: HandInfo[] | null;
  cooking: CookingInfo[];
  commissions: CommissionInfo[] | null;
  exports: ExportInfo[];
  occupants: Record<string, string> | null;
  damaged: Record<string, number> | null;
  soiled: Record<string, number[]> | null;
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
  upgrade_cost: number;
  beds: number;
};

export type FloorInfo = {
  id: number;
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
  from: IconInfo | null;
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
  keys: number | null;
  keys_max: number;
  debt: number;
  missed: number;
  missed_max: number;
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
  level: number;
  effect: string[] | null;
  next_effect: string[] | null;
  upgrade_cost: number;
  can_grade: BooleanLike;
  funds: number;
  seatings: number;
  contents: ContentLine[];
  upgrades: UpgradeLine[];
  stains: number;
  bodies: number;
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

export type GuideStep = {
  target: string;
  title: string;
  text: string;
  since?: Feature;
  until?: Feature;
};

export type Locale = {
  language: 'ru' | 'en';
  guide: {
    open: string;
    back: string;
    next: string;
    done: string;
    steps: Record<string, GuideStep[]>;
  };
  windowTitle: string;
  enterpriseNames: Record<string, string>;
  pages: Record<string, string>;
  purposes: Record<string, string>;
  enterprisePurposes: Record<string, Record<string, string>>;
  purposeUnknown: string;
  levelNames: string[];
  gradeNames: string[];
  guestKinds: Record<string, string>;
  labels: {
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
    surveyAgain: string;
    resetView: string;
    legend: string;
    planWaiting: string;
    legendEmpty: string;
    bookBalance: string;
    earnedRound: string;
    earnedToday: string;
    takeoverDebt: string;
  };
  prestige: {
    title: string;
    level: string;
    earned: string;
    next: string;
    nextNone: string;
    house: string;
    gradesTitle: string;
    gradeEmpty: string;
    gradeReady: string;
    gradeSpent: string;
  };
  room: {
    info: string;
    upgrade: string;
    repair: string;
    about: string;
    purpose: string;
    floor: string;
    parts: string;
    size: string;
    beds: string;
    level: string;
    effect: string;
    effectNone: string;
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
    tenantKeys: string;
    tenantMissed: string;
    tenantDebt: string;
    tenantNeeds: string;
    tenantNeedsNone: string;
    contents: string;
    effectNow: string;
    effectNext: string;
    upgradeTitle: string;
    before: string;
    after: string;
    upgradeItems: string;
    upgradeItemsNone: string;
    upgradeMaxLevel: string;
    upgradeBlocked: string;
    upgradeFunds: string;
    prestigeGrade: string;
  };
  guests: {
    title: string;
    morning: string;
    morningDue: string;
    morningCame: string;
    morningNext: string;
    morningLocked: string;
    call: string;
    callStaff: string;
    callNone: string;
    callLocked: string;
    entranceClosed: string;
    present: string;
    presentNone: string;
    barStay: string;
    barWalk: string;
    tableStay: string;
    tableWalk: string;
    roomStay: string;
    roomWalk: string;
    leaving: string;
    idle: string;
    regular: string;
  };
  regulars: {
    title: string;
    missing: string;
    states: Record<RegularState, string>;
  };
  formatRegulars: (count: number, max: number) => string;
  formatVisits: (visits: number) => string;
  formatTrust: (trust: number, max: number) => string;
  reviews: {
    title: string;
    none: string;
    lines: Record<string, string[]>;
  };
  formatRating: (rating: number) => string;
  debug: {
    title: string;
    note: string;
    money: string;
    bank: string;
    players: string;
    debt: string;
    ownerLevel: string;
    grant: string;
    sell: string;
    rooms: string;
    allRooms: string;
    patrons: string;
    patronsCount: string;
    summon: string;
    clearPatrons: string;
    time: string;
    newDay: string;
    evening: string;
    night: string;
    tired: string;
    moodWorse: string;
    moodBetter: string;
    shiftRest: string;
    trouble: string;
    troubleKinds: Record<string, string>;
    handsTired: string;
    handsRested: string;
  };
  stock: {
    title: string;
    capacity: string;
    empty: string;
    price: string;
    funds: string;
  };
  kegs: {
    title: string;
    stored: string;
    volume: string;
    custom: string;
    empty: string;
    store: string;
    takeEmpty: string;
    fill: string;
    other: string;
    water: string;
    funds: string;
    share: string;
  };
  formatFloor: (number: number) => string;
  formatTiles: (tiles: number) => string;
  formatRepair: (cost: number) => string;
  formatRepairHint: (book: number, account: number) => string;
  formatDamaged: (count: number) => string;
  formatStains: (count: number) => string;
  formatBodies: (count: number) => string;
  formatGone: (count: number) => string;
  formatMisplaced: (count: number) => string;
  formatBroken: (count: number) => string;
  formatStay: (hours: number, minutes: number) => string;
  formatUpgrade: (cost: number) => string;
  formatBuy: (cost: number) => string;
  formatUnits: (amount: number) => string;
  formatDrinkCost: (cost: number) => string;
  formatShare: (share: number) => string;
  formatCalls: (left: number, max: number) => string;
  moods: string[];
  moodCauses: Record<string, string>;
  statuses: string[];
  formatMood: (mood: string, cause: string | undefined) => string;
  drunkSteps: string[];
  troubles: Record<GuestTrouble, string>;
  troubleTasks: Record<GuestTrouble, string>;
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
  menu: {
    cardTitle: string;
    departments: Record<MenuDepartment, string>;
    tiers: Record<MenuDepartment, string[]>;
    search: string;
    nothing: string;
    remove: string;
    clear: string;
    clearConfirm: string;
    ready: string;
    taskTitle: string;
    markup: string;
    markupAll: string;
    markupCheap: string;
    markupFair: string;
    markupDear: string;
  };
  formatMarkup: (value: number) => string;
  formatMenuPlaces: (taken: number, places: number) => string;
  formatMenuTier: (tier: number) => string;
  formatTaskMenu: (departments: string[]) => string;
  shifts: {
    names: Record<string, string>;
    blocks: Record<string, string>;
    start: string;
    stop: string;
    stopConfirm: string;
    stopShort: string;
    join: string;
    quit: string;
    quitConfirm: string;
    quitShort: string;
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
    best: string;
    record: string;
    annexTitle: string;
    annexAllowed: string;
    annexBarred: string;
  };
  formatSpan: (minutes: number, seconds: number) => string;
  house: {
    open: string;
    closed: string;
    openIt: string;
    closeIt: string;
    closeConfirm: string;
    doors: string;
    zones: Record<string, string>;
    zoneClosed: string;
    cash: string;
    put: string;
    take: string;
    takeAll: string;
  };
  formatTax: (percent: number) => string;
  formatPlayers: (sum: number, limit: number) => string;
  formatExperience: (percent: number) => string;
  staff: {
    tabPeople: string;
    tabHands: string;
    tabApplicants: string;
    ranks: string[];
    away: string;
    dismissed: string;
    wage: string;
    recruit: string;
    lookAround: string;
    recruitNone: string;
    promote: string;
    demote: string;
    dismiss: string;
    recall: string;
    sure: string;
    copyHandbook: string;
    copiedToday: string;
    handsNone: string;
    applicantsNone: string;
    roles: Record<string, string>;
    grades: string[];
    tempers: Record<string, string>;
    formatTemper: (temper: string) => string;
    looks: Record<string, string>;
    states: Record<string, string>;
    energy: string;
    take: string;
    work: string;
    leave: string;
    edit: string;
    create: string;
    post: string;
    bed: string;
    route: string;
    usual: string;
    chosen: string;
    here: string;
    reset: string;
    song: string;
    songAny: string;
    queue: string;
    queueNone: string;
    queueAdd: string;
    queuePick: string;
    queueClear: string;
    queueGuest: string;
    name: string;
    look: string;
    temper: string;
    grade: string;
    role: string;
    about: string;
    portrait: string;
    portraitHint: string;
    save: string;
    cancel: string;
  };
  formatWage: (wage: number) => string;
  formatShifts: (shifts: number, paid: number, owed: number) => string;
  formatDebt: (days: number) => string;
  formatRoute: (points: number, max: number) => string;
  formatCustomer: (name: string) => string;
  commissions: {
    town: string;
    townNone: string;
    people: string;
    peopleNone: string;
    sent: string;
    sentNone: string;
    give: string;
    ready: string;
  };
  formatReward: (reward: number) => string;
  formatAmount: (amount: number, drink: boolean) => string;
  formatGiven: (given: number, amount: number) => string;
  sale: {
    title: string;
    order: string;
    cooked: string;
    none: string;
    empty: string;
  };
  formatSeller: (name: string, role: string) => string;
  tryst: {
    title: string;
    you: string;
    leave: string;
    left: (seconds: number) => string;
    steps: Record<TrystStep, string>;
  };
  host: {
    title: string;
    warning: string;
    players: string;
    search: string;
    refresh: string;
    offline: string;
    level: string;
    earned: string;
    save: string;
    round: string;
    grades: string;
  };
  shiftRules: {
    length: string;
    crowd: string;
    wait: string;
    urgent: string;
    best: string;
  };
  formatShiftRest: (clock: string) => string;
  formatShiftMenu: (departments: string[]) => string;
  formatShiftResults: (results: ShiftResults) => string;
  roman: string[];
  dayParts: Record<DayPart, string>;
  dayNext: Record<DayPart, string>;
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
    call: string;
    open: string;
    closed: string;
  };
  formatTaskWait: (guest: string, dish: string) => string;
  formatTaskNote: (guest: string) => string;
  formatTaskMood: (guest: string, mood: string) => string;
  formatTaskTrouble: (guest: string, trouble: string) => string;
  formatTaskCalls: (left: number) => string;
  formatTaskUpgrade: (room: string, level: number) => string;
  formatTaskUpgradeCost: (cost: number, funds: number) => string;
  formatTaskDebt: (name: string) => string;
  formatLeft: (clock: string) => string;
  chronicle: {
    title: string;
    empty: string;
    more: string;
    less: string;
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
  formatLodgingTaken: (taken: number, cap: number) => string;
  perks: {
    title: string;
    now: string;
    next: string;
    threshold: string;
    playerLimit: string;
    playerAny: string;
    rentShare: string;
    eviction: string;
    evictionNever: string;
    menuPlaces: string;
    whim: string;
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
