import guide from './guide.en';
import type { Locale } from './types';

const locale: Locale = {
  language: 'en',
  guide: {
    open: 'What is what',
    back: 'Back',
    next: 'Next',
    done: 'Got it',
    steps: guide,
  },
  windowTitle: 'Enterprise Ledger',
  enterpriseNames: {
    enterprise: 'Enterprise',
    tavern: 'Tavern',
  },
  pages: {
    overview: 'Summary',
    guests: 'Guests and orders',
    premises: 'Premises',
    prestige: 'Standing',
    menu: 'Menu',
    shifts: 'Shifts',
    staff: 'Staff',
    commissions: 'Commissions',
    debug: 'Debug',
  },
  purposes: {
    storage: 'Storage',
    drink_storage: 'Drinks storage',
    guest_room: 'Guest room',
    service_hall: 'Service room',
    staff_quarters: 'Staff quarters',
    kitchen: 'Kitchen',
    horny_room: 'Horny Room',
    terrace: 'Terrace',
  },
  enterprisePurposes: {
    tavern: {
      service_hall: 'Meeting hall',
    },
  },
  purposeUnknown: 'Room',
  levelNames: ['Bare', 'Wood', 'Iron and bronze', 'Silver', 'Gold'],
  guestKinds: {
    traveller: 'Traveller',
    labourer: 'Labourer',
    merchant: 'Travelling merchant',
    sellsword: 'Sellsword',
    minstrel: 'Minstrel',
    noble: 'Noble guest',
    vagrant: 'Wanderer',
    drunkard: 'Drunkard',
    gambler: 'Gambler',
    cutpurse: 'Shifty stranger',
    townsman: 'Townsman',
    artisan: 'Artisan',
    adventurer: 'Adventurer',
    caravaneer: 'Caravaneer',
    guard: 'Off-duty guard',
    seer: 'Fortune teller',
    citizen: 'Wealthy citizen',
    priest: 'Priest',
    veteran: 'Seasoned adventurer',
    knight: 'Knight',
    guildmaster: 'Guildmaster',
  },
  labels: {
    yourRole: 'Your role',
    roleManager: 'Manager',
    roleStaff: 'Staff',
    roleOutsider: 'Outsider',
    shift: 'Shift',
    shiftInactive: 'Not started',
    shiftOpen: 'To the shifts',
    sectionInProgress: 'This section of the ledger is still blank.',
    premises: 'Premises',
    premisesMissing: 'Not found: the ledger stands outside the premises.',
    basement: 'Basement',
    guestRooms: 'Guest rooms',
    guestRoomsNone: 'None found',
    surveyAgain: 'Survey again',
    resetView: 'Reset view',
    legend: 'Rooms on this floor',
    legendHint:
      'Click a room on the plan or in the list. Drag the plan with the mouse and zoom with the wheel.',
    legendEmpty: 'There are no rooms on this floor.',
    roomFinished: 'As good as it gets',
    bookBalance: 'In the till',
    bookHint: 'Coins go into the till when you put them on the ledger.',
    earnedRound: 'Earned this round',
    earnedToday: 'Earned today',
  },
  prestige: {
    title: 'Prestige',
    level: 'Owner level',
    earned: 'Earned in all',
    next: 'Next level at',
    nextNone: 'The highest level is reached',
    roundNote: 'What you earn this round is counted when the round ends.',
    gradesTitle: 'Saved upgrades',
    gradesHint:
      'The first upgrade you buy of each level stays with you. Next round you can put it into any room once, for free.',
    gradeLocked: 'Opens with that owner level',
    gradeEmpty: 'Not bought yet',
    gradeReady: 'Ready to use',
    gradeSpent: 'Already used this round',
  },
  room: {
    info: 'Info',
    upgrade: 'Upgrade',
    about: 'Room',
    purpose: 'Purpose',
    floor: 'Floor',
    parts: 'Made of',
    size: 'Size',
    beds: 'Beds',
    level: 'Level',
    effect: 'Effect',
    effectNone: 'Gives nothing',
    rent: 'A night costs',
    rentNone: 'Nothing',
    seatings: 'Table sets',
    tenant: 'Tenant',
    tenantNone: 'Nobody lives here.',
    tenantName: 'Lives here',
    tenantPatron: 'a lodger of the house',
    tenantStay: 'Is put out in',
    tenantStayForever: 'Never put out',
    tenantRent: 'Pays a night',
    tenantAway: 'Out of the game for',
    tenantHalf: 'over an hour: pays half in the evening',
    tenantNeeds: 'Asks for',
    tenantNeedsNone: 'Nothing',
    contents: 'Contents',
    contentsNone: 'The room is empty.',
    effectNow: 'Now',
    effectNext: 'After the upgrade',
    upgradeItems: 'What will change',
    upgradeItemsNone: 'The furniture in this room will stay the same.',
    upgradeMaxLevel: 'This room cannot get any better.',
    upgradeBlocked:
      'Bring the things back or repair the room: it cannot be upgraded while anything in it is gone, out of place or broken.',
    upgradeNotForSale:
      'The first level cannot be bought: it opens with the first owner level.',
    upgradeFunds: 'Till and account together',
    prestigeGrade: 'Use a saved one',
    prestigeGradeHint:
      'Free: it spends an upgrade of this level saved earlier.',
  },
  guests: {
    title: 'Guests',
    hint: 'One guest comes by themselves every morning at 8. A manager may send for two more a day.',
    morning: 'Morning guest',
    morningDue: 'Comes at 8 in the morning',
    morningNext: 'The next one comes tomorrow at 8',
    morningLocked: 'every way in was locked at 8, so the guest left',
    calls: 'Can send for today',
    call: 'Send for a guest',
    callStaff: 'Only a manager may send for guests.',
    callNone: 'No more guests can be sent for today.',
    callLocked: 'Every way in is locked: no guest could come in.',
    entrance: 'Way in',
    entranceOpen: 'Open',
    entranceClosed: 'Every outside door is locked',
    present: 'In the house now',
    presentNone: 'No guests.',
    who: 'Guest',
    doing: 'Doing',
    barStay: 'At the bar',
    barWalk: 'On the way to the bar',
    tableStay: 'At a table',
    tableWalk: 'Looking for a table',
    roomStay: 'Resting in a room',
    roomWalk: 'On the way to a room',
    leaving: 'Leaving',
    idle: 'Looking around',
  },
  debug: {
    title: 'Debug',
    note: 'Money and levels are real here: what you earn this round goes into prestige.',
    money: 'Money',
    bank: 'My bank account',
    ownerLevel: 'Owner level',
    grant: 'Give the rooms of this owner level',
    rooms: 'Room levels',
    allRooms: 'All rooms',
    patrons: 'Guests (NPC)',
    patronsCount: 'In the house',
    summon: 'Summon',
    clearPatrons: 'Send them all away',
    time: 'Time and sleep',
    newDay: 'Start a new day',
    evening: 'Evening: lodgers pay',
    tired: 'Make me tired',
    moodWorse: 'Worsen every mood',
    moodBetter: 'Lift every mood',
    shiftRest: 'Skip the break between shifts',
    trouble: 'Trouble: every guest at once',
    troubleKinds: {
      drunk: 'Get them drunk',
      rowdy: 'Make them rowdy',
      thief: 'Make them thieves',
      brawl: 'Start a brawl',
    },
    handsTired: 'Hands worn out',
    handsRested: 'Hands rested',
  },
  stock: {
    title: 'Buying post',
    hint: 'Bring food here and you are paid at once. A manager can buy it back for the kitchen.',
    capacity: 'Holds of each kind',
    empty: 'Nothing has been brought in yet.',
    price: 'Paid',
    buy: 'Buy out',
    funds: 'Till and account together',
  },
  kegs: {
    title: 'Kegs and drink',
    hint: 'Pour a bottle or a mug in here. Drag a keg up and press "Hand in a keg". The town pays for alcohol, not for water. The staff buy drink back for less, and anyone may draw water. It is poured into the keg next to you or into an empty one from the store.',
    stored: 'Empty kegs kept',
    volume: 'Drink in store',
    custom: 'Other drinks',
    noKegs: 'kept from the first level',
    empty: 'There is no drink in the store yet.',
    store: 'Hand in a keg',
    takeEmpty: 'Take an empty keg',
    fill: 'Pour',
    other: 'other',
    water: 'Water',
    funds: 'Till and account together',
    share: 'You pay',
  },
  formatPremises: (floors, basements, tiles) =>
    `Floors: ${floors}, basement levels: ${basements}, tiles: ${tiles}`,
  formatFloor: (number) => `Floor ${number}`,
  formatTiles: (tiles) => `${tiles} tiles`,
  formatBeds: (beds) => `beds: ${beds}`,
  formatRepair: (cost) => `Repair: ${cost}`,
  formatRepairHint: (book, account) =>
    `${book} from the till, or ${account} from your account if the till is short`,
  formatDamaged: (count) => `out of order: ${count}`,
  formatGone: (count) => `gone: ${count}`,
  formatMisplaced: (count) => `out of place: ${count}`,
  formatBroken: (count) => `broken: ${count}`,
  formatLevel: (level, maxLevel) => `${level} of ${maxLevel}`,
  formatLevelUp: (level, nextLevel) => `Level ${level} → ${nextLevel}`,
  formatStay: (hours, minutes) => `${hours} h ${minutes} min`,
  formatUpgrade: (cost) => `Upgrade for ${cost}`,
  formatRent: (rent) => `${rent} a night`,
  formatBuy: (cost) => `Buy out for ${cost}`,
  formatCapacity: (cap) => `${cap} of each kind`,
  formatUnits: (amount) => `${amount} ligulae`,
  formatDrinkCost: (cost) => `Buy out for ${cost}`,
  formatShare: (share) => `${share}% of the price`,
  formatMorningCame: (kind) => `Already here: ${kind}`,
  formatCalls: (left, max) => `${left} of ${max}`,
  moods: ['Aggressive', 'Lousy', 'Neutral', 'Good', 'Great'],
  moodCauses: {
    seat: 'found no place here',
    table: 'someone else ate at their table',
    place_good: 'likes the place',
    place_bad: 'finds the place too poor',
    order_good: 'liked the order',
    order_bad: 'was let down by the order',
    late: 'the order never came',
    thrown: 'crockery was thrown nearby',
    spilled: 'a drink was spilled nearby',
    music: 'there is music',
    dear: 'the prices are robbery',
    cheap: 'the prices are kind',
    rowdy: 'someone is making trouble nearby',
    hurt: 'was treated roughly',
    company: 'enjoys the company',
    refused: 'was turned down',
    robbed: 'robbed right here',
    game: 'a good game',
  },
  statuses: ['rabble', 'commoners', 'respected folk', 'nobility'],
  formatMood: (mood, cause) =>
    cause ? `Mood: ${mood}, ${cause}` : `Mood: ${mood}`,
  drunkSteps: ['', 'merry', 'drunk'],
  troubles: { rowdy: 'rowdy', brawl: 'brawling', flight: 'thief' },
  troubleTasks: {
    rowdy: 'is making trouble',
    brawl: 'is in a brawl',
    flight: 'is running off with the loot',
  },
  troubleHints: {
    rowdy: 'Examine the guest to show them the door, or use force.',
    brawl: 'A beaten guest is carried out; the rest will leave soon.',
    flight: 'Knock them down and it will all fall out.',
  },
  orders: {
    walk: 'Going back to the table',
    note: 'Taking an order note to the bar',
    wait: 'Waiting for an order',
    meal: 'Eating',
    morning: 'a morning order',
    debugMorning: 'Morning: lodgers order',
    barWait: 'Waiting at the bar',
    barMeal: 'Drinking at the bar',
  },
  formatOrderLeft: (minutes) => `${minutes} min left`,
  menu: {
    cardTitle: 'Bill of fare',
    departments: { kitchen: 'Kitchen', bar: 'Bar' },
    tiers: {
      kitchen: [
        'Meagre food',
        'Poor food',
        'Plain food',
        'Fine food',
        'Lavish food',
      ],
      bar: [
        'Plain drinks',
        'Pleasant drinks',
        'Good drinks',
        'Excellent drinks',
        'Rare drinks',
      ],
    },
    search: 'Find by name',
    nothing: 'Nothing like that here.',
    remove: 'Take off the menu',
    clear: 'Take everything off',
    clearConfirm: 'Take it all off?',
    followed: 'Guests order only from here.',
    asleep: 'Guests do not ask for this at your owner level yet.',
    kitchenHint:
      "The price of a dish: its products at today's market price, half as much again, and your markup.",
    taskTitle: 'The menu is not set',
    markup: 'Markup',
    markupAll: 'Markup for everything',
    markupCheap: 'Cheaper than usual: guests are pleased',
    markupFair: 'The usual price',
    markupDear: 'Too dear: guests are displeased',
  },
  formatMarkup: (value) => `${value}%`,
  formatMenuMissing: (missing) =>
    `Guests ask for anything. Add ${missing} more and they will order from here.`,
  formatMenuLocked: (count, numeral) =>
    `${count} listed, from owner level ${numeral}`,
  formatMenuTier: (tier) => `tier ${tier}`,
  formatMenuBarHint: (portion) =>
    `The price of a portion, ${portion} ligulae: the drink at today's market price, half as much again, and your markup.`,
  formatTaskMenu: (departments) =>
    `${departments.join(' and ')}: guests ask for anything until then.`,
  shifts: {
    names: { bar: 'Barkeep', waitress: 'Waitress', cook: 'Cook' },
    about: {
      bar: 'Guests sit down at the bar and ask for a drink.',
      waitress: 'Guests sit down at the tables and wait to be served.',
      cook: 'The hungry come to the bar, and they all want food.',
    },
    extras: {
      bar: [
        'A happy guest may ask for another.',
        'Some come drunk, rowdy or light-fingered.',
      ],
      waitress: [
        'A dish needs a fork or a spoon on the table.',
        'A happy guest may grow fussy and order more.',
        'A drunk one may trip you or catch you by the sleeve.',
      ],
      cook: [
        'Now and then they want a dish that is not on the menu.',
        'They eat in an instant and do not mind thrown food.',
        'Some come drunk, rowdy or light-fingered.',
      ],
    },
    blocks: {
      locked: 'Every way in is locked: no guest can come in.',
      seats: 'There is no free seat.',
      closed: 'The tavern is closed. Open it to begin.',
      zone: 'This part of the tavern is closed to guests.',
    },
    start: 'Start the shift',
    stop: 'End the shift',
    stopConfirm: 'End it?',
    join: 'Join the shift',
    quit: 'Leave the shift',
    toMenu: 'To the menu',
    left: 'to the end of the shift',
    closing: 'closing, no more guests will come',
    served: 'served',
    missed: 'missed',
    guests: 'in the hall',
    earned: 'takings',
    tips: 'tips',
    workers: 'On the shift',
    last: 'The last shift',
    annexTitle: 'A house for adults adjoins the tavern',
    annexAllowed:
      'Guests may make advances to you on a shift. You decide whether to go along.',
    annexBarred:
      'It will not concern you until you turn on "Tavern Advances" in the ERP preferences.',
  },
  house: {
    open: 'Open',
    closed: 'Closed',
    openIt: 'Open the tavern',
    closeIt:
      'Close the tavern: no new guests will come, and those inside will leave',
    closeConfirm: 'Close it?',
    doors: 'Where guests may go',
    doorsHint: 'Guests keep away from a closed part of the tavern.',
    zones: {
      bar: 'Bar',
      tables: 'Tables',
      terrace: 'Terrace',
      rooms: 'Rooms',
    },
    zoneClosed: 'Guests are not let in here now',
    cash: 'Till',
    cashHint: 'Put coins on the ledger to pay them in.',
    take: 'Take',
    takeAll: 'Take it all',
  },
  formatTax: (percent) =>
    `At dawn the town takes ${percent}% of the day's takings as tax. The richer the rooms, the higher it is.`,
  staff: {
    tabPeople: 'People',
    tabHands: 'Hired hands',
    tabApplicants: 'Looking for work',
    ranks: ['', 'staff', 'manager', 'co-owner', 'owner'],
    away: 'not in the game',
    dismissed: 'dismissed',
    wage: 'A shift pays',
    peopleHint:
      'Wages reach the account when a shift ends, as long as the till has money.',
    recruit: 'Offer a job to someone near',
    lookAround: 'Look around',
    recruitNone: 'Nobody is near. Bring the person to the ledger.',
    promote: 'Make a co-owner',
    demote: 'No longer a co-owner',
    dismiss: 'Dismiss',
    recall: 'Take back',
    sure: 'Sure?',
    handsHint:
      'The first day is paid in advance, then every morning. After two days without pay they leave.',
    handsNone:
      'Nobody yet. See who is looking for work or write in one of your own.',
    applicantsHint:
      'New people come every morning. Take as many as you like: only those at work are paid.',
    applicantsNone: 'Nobody is looking for work today.',
    roles: {
      barman: 'Barkeep',
      cook: 'Cook',
      waitress: 'Waitress',
      bard: 'Bard',
      bouncer: 'Bouncer',
    },
    rolesAbout: {
      barman:
        'pours for the guests at the bar and sells to anyone who walks up',
      cook: 'cooks what is ordered and buys the products from the till',
      waitress: 'carries orders, tidies the hall and comes when called',
      bard: "plays in the hall and lifts everybody's mood",
      bouncer: 'shows rowdy guests out and catches thieves',
    },
    grades: ['Novice', 'Skilled', 'Master'],
    tempers: {
      cheerful: 'cheerful',
      calm: 'calm',
      gruff: 'gruff',
      flirty: 'flirty',
    },
    formatTemper: (temper) => temper,
    looks: {
      human: 'Human',
      human_female: 'Human woman',
      half_elf: 'Half-elf',
      half_elf_female: 'Half-elf woman',
      dwarf: 'Dwarf',
      half_orc: 'Half-orc',
      half_orc_female: 'Half-orc woman',
      tiefling_female: 'Tiefling woman',
      beastkin_female: 'Half-beastkin woman',
      rakshari: 'Rakshari',
      elf_female: 'Elf woman',
    },
    states: {
      away: 'off duty',
      rest: 'resting',
      post: 'at the post',
      work: 'busy',
      serve: 'serving',
      clean: 'tidying up',
      cook: 'cooking',
      answer: 'coming over',
      perform: 'playing',
      patrol: 'on the round',
      show_out: 'showing out',
      chase: 'chasing',
    },
    energy: 'Strength',
    take: 'Take on',
    work: 'To work',
    leave: 'Let go home',
    edit: 'Edit',
    create: 'Write in your own',
    post: 'Works at',
    bed: 'Sleeps at',
    route: 'Round',
    usual: 'their own choice',
    chosen: 'a set place',
    here: 'Here',
    reset: 'Let them choose',
    song: 'Plays',
    songAny: 'Anything',
    queue: 'Cooking queue',
    queueNone: 'Empty. Orders of the guests get here by themselves.',
    queueAdd: 'Cook it',
    queuePick: 'A dish to keep ready',
    queueClear: 'Drop everything not started yet',
    queueGuest: 'for a guest',
    name: 'Name',
    look: 'Looks',
    temper: 'Temper',
    grade: 'Skill',
    role: 'Works as',
    about: 'What others see when they look',
    portrait: 'Portrait',
    portraitHint: 'A link to a picture, as for a character',
    save: 'Write down',
    cancel: 'Cancel',
    ownerOnly: 'The owner hires and dismisses.',
  },
  formatWage: (wage) => `${wage} a day`,
  formatShifts: (shifts, paid) =>
    shifts ? `Shifts: ${shifts}, earned ${paid}` : 'No shifts yet',
  formatDebt: (days) =>
    days > 1 ? `Unpaid days: ${days}` : 'Not paid yesterday',
  formatRoute: (points, max) =>
    points ? `points: ${points} of ${max}` : 'stands still',
  formatCustomer: (name) => `for ${name}`,
  commissions: {
    town: 'The town asks',
    townHint:
      'New requests come every morning. Goods from the market will not do: it has to be made here. Part of the reward goes to the till, part to whoever hands it in.',
    townNone: 'No more requests for today.',
    people: 'The neighbours ask',
    peopleHint: 'Anyone can order at the tavern board. They pay in advance.',
    peopleNone: 'Nobody has ordered anything yet.',
    sent: 'Sent off',
    sentHint: 'The town takes a duty on every load.',
    sentNone: 'Nothing has been sent yet.',
    give: 'Hand in',
    giveHint: 'Give what you hold: a dish, a tray or a vessel with the drink',
    ready: 'Ready, waits to be picked up',
  },
  formatReward: (reward) => `+${reward}`,
  formatAmount: (amount, drink) =>
    drink ? `${amount} ligulae` : `${amount} pcs`,
  formatGiven: (given, amount) => `${given} of ${amount}`,
  sale: {
    title: 'Menu',
    order: 'Order',
    cooked: 'The cook will make it',
    none: 'none',
    empty: 'The menu is not written yet.',
  },
  formatSeller: (name, role) => `${name}, ${role.toLowerCase()}`,
  formatSpan: (minutes, seconds) =>
    [minutes && `${minutes} min`, seconds && `${seconds} s`]
      .filter(Boolean)
      .join(' '),
  formatShiftPace: (length, interval, crowd) =>
    `Lasts ${length}. A guest every ${interval}, faster towards the end, up to ${crowd} at once.`,
  formatShiftWait: (wait, urgentWait, chance) =>
    chance >= 100
      ? `Everyone is in a hurry: they wait ${urgentWait} at most.`
      : `They wait up to ${wait}. ${chance}% are in a hurry: ${urgentWait}.`,
  formatShiftRest: (clock) => `A break: ${clock} left`,
  formatShiftMenu: (departments) =>
    `Set the menu first: ${departments.join(' and ').toLowerCase()}.`,
  formatShiftResults: (results) =>
    `Served ${results.served} of ${results.served + results.missed}. Takings ${results.earned}, tips ${results.tips}.`,
  nav: {
    manage: 'The house',
    soon: 'Coming',
    soonTag: 'soon',
    soonHint: 'This part of the ledger is still being written.',
  },
  subtitles: {
    overview: 'What needs doing and what happened today.',
    guests: 'Who is in, what they ordered and how long they will wait.',
    menu: 'What the house serves: guests order only what is on the menu.',
    shifts: 'Pick a role, and the guests will come one after another.',
    staff: 'Who works here and what they are paid.',
    commissions: 'What to cook for the town and for the neighbours.',
    premises: 'The floor map, room levels and what is out of place.',
    prestige: 'Your owner level and what the next one brings.',
    debug: 'Test builds only.',
  },
  roman: ['0', 'I', 'II', 'III', 'IV'],
  dayParts: {
    dawn: 'Dawn',
    day: 'Day',
    dusk: 'Dusk',
    night: 'Night',
  },
  dayNext: {
    dawn: 'dawn',
    day: 'day',
    dusk: 'dusk',
    night: 'night',
  },
  dayHints: {
    dawn: 'A new day starts at dawn: the morning guest comes, and guests can be sent for again.',
    day: '',
    dusk: 'At dusk the NPC lodgers, and tenants who are out of the game, pay for the night.',
    night: '',
  },
  formatDayLeft: (next, clock) => `${next} in ${clock}`,
  kpi: {
    book: 'In the till',
    guests: 'Guests',
    premises: 'Premises',
    intact: 'In order',
    owner: 'Owner level',
    maxed: 'Top level',
    present: 'In the house',
    waiting: 'Waiting for orders',
    morning: 'Morning guest',
    call: 'Send for a guest',
    damaged: 'out of order',
  },
  formatToday: (amount) => `today +${amount}`,
  formatWaiting: (count) =>
    count ? `${count} waiting for orders` : 'no orders',
  formatToNext: (amount) => `${amount} to the next`,
  tasks: {
    title: 'To do',
    quiet: 'Nothing urgent.',
    locked: 'Every way in is locked',
    lockedMorning: 'The morning guest will not get in.',
    lockedLater: 'No new guest can come in.',
    damagedHint:
      'The room is in disorder: it cannot be upgraded and gives nothing.',
    call: 'Send for one',
    open: 'Open',
    closed: 'The tavern is closed',
    closedHint: 'No new guests come.',
    debtHint: 'Another day without pay, and they will leave.',
  },
  formatTaskWait: (guest, dish) => `${guest} is waiting for ${dish}`,
  formatTaskNote: (guest) => `${guest} is taking an order note to the bar`,
  formatTaskMood: (guest, mood) => `${guest}: ${mood.toLowerCase()} mood`,
  formatTaskTrouble: (guest, trouble) => `${guest} ${trouble}`,
  formatTaskDamaged: (room, count) => `${room}: ${count} out of order`,
  formatTaskCalls: (left) => `You can send for ${left} more guests`,
  formatTaskUpgrade: (room, level) => `${room} can go up to level ${level}`,
  formatTaskUpgradeCost: (cost, funds) =>
    `It costs ${cost}; the till and your account hold ${funds}`,
  formatTaskReady: (name) => `Ready to send: ${name}`,
  formatTaskDebt: (name) => `${name}: the wage is not paid`,
  formatLeft: (clock) => `${clock} left`,
  chronicle: {
    title: 'Chronicle',
    empty: 'Nothing has happened yet.',
    more: 'All',
    less: 'Fold',
  },
  formatChronicle: (entry, guest, room) => {
    switch (entry.kind) {
      case 'order_served':
        return entry.tip
          ? `${guest}: ${entry.dish} served, +${entry.paid}, a tip of ${entry.tip}`
          : `${guest}: ${entry.dish} served, +${entry.paid}`;
      case 'order_failed':
        return `${guest}: ${entry.dish} never came`;
      case 'guest_came':
        return `A guest came in: ${guest}`;
      case 'guest_fed_up':
        return `${guest} ran out of patience and left`;
      case 'guest_offended':
        return `${guest} was offended and left`;
      case 'guest_killed':
        return entry.killer
          ? `${guest} was killed; ${entry.killer} is wanted as a murderer`
          : `${guest} was found dead`;
      case 'guest_scared':
        return `${guest} took fright at a sneaker and went off`;
      case 'guest_upset':
        return entry.spilled
          ? `${guest}: a drink was spilled next to the guest`
          : `${guest}: crockery was thrown next to the guest`;
      case 'shift_done':
        return `${guest} shift: ${entry.count} served, ${entry.missed} missed, +${entry.paid}, ${entry.tip} in tips`;
      case 'rent':
        return `Lodgers paid for the night: +${entry.paid}`;
      case 'night':
        return `A night in ${room}: +${entry.paid}`;
      case 'upgrade':
        return `${room} is now level ${entry.level}`;
      case 'repair':
        return `${room} put in order for ${entry.paid}`;
      case 'damage':
        return `${room}: ${entry.count} out of order`;
      case 'brawl':
        return `A brawl broke out: ${entry.count} guests`;
      case 'theft':
        return `${guest} took what was not theirs and ran for the door`;
      case 'theft_stopped':
        return `${guest} was knocked down, and the loot stayed here`;
      case 'opened':
        return `The tavern is open (${entry.who})`;
      case 'closed':
        return `The tavern is closed (${entry.who})`;
      case 'tax':
        return `Town tax, ${entry.count}%: −${entry.paid}`;
      case 'withdrawn':
        return `Taken from the till: −${entry.paid} (${entry.who})`;
      case 'hired':
        return `New on the staff: ${entry.who}`;
      case 'fired':
        return `No longer works here: ${entry.who}`;
      case 'promoted':
        return `A new co-owner: ${entry.who}`;
      case 'demoted':
        return `No longer a co-owner: ${entry.who}`;
      case 'wages':
        return `Wages for the shift: −${entry.paid}`;
      case 'hand_on':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) starts work: −${entry.paid}`;
      case 'hand_off':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) goes off to rest`;
      case 'hand_quit':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) quits: nobody paid`;
      case 'hand_wages':
        return `Wages of the hired hands: −${entry.paid}`;
      case 'sold':
        return `Sold: ${entry.dish}, +${entry.paid}`;
      case 'commission_asked':
        return `${entry.who} orders: ${entry.dish}, paid ${entry.paid} ahead`;
      case 'commission_done':
        return entry.who
          ? `An order is ready (${entry.who}): ${entry.dish}, +${entry.paid}`
          : `Sent off for the town: ${entry.dish}, +${entry.paid}`;
      case 'commission_failed':
        return `Not made in time: ${entry.dish}`;
      case 'forged':
        return 'The pages of the chronicle are mixed up: somebody has been at the book';
      case 'pickpocket':
        return entry.who
          ? `A pickpocket was caught in the hall: ${entry.who}`
          : 'A pickpocket was seen in the hall, but nobody saw the face';
      case 'guest_robbed':
        return `${guest}: robbed, with nothing to pay with`;
      default:
        return entry.kind;
    }
  },
  hall: {
    title: 'In the hall now',
    all: 'All guests',
    none: 'The hall is empty.',
  },
  board: {
    ordersTitle: 'Guest orders',
    ordersNone: 'No orders',
    guestsTitle: 'Guests in the house',
    lodgingTitle: 'NPC lodgers',
    kindsTitle: 'Who comes here',
    kindsHint:
      'Renown comes from your owner level, the best hall and the best room. The higher it is, the richer the guests.',
    kindsNever: 'will not come',
    wish: 'if there is any',
    eating: 'Eating',
    carrying: 'Taking the note to the bar',
    walking: 'Going to the table',
    atBar: 'At the bar',
    urgent: 'Urgent',
    cutlery: 'a fork or a spoon',
  },
  formatPortion: (portion) => `${portion} ligulae or more`,
  formatRenown: (numeral, max) => `Renown of the house: ${numeral} of ${max}`,
  formatLodging: (cap, rooms) =>
    `NPCs take at most half of the guest rooms: ${cap} of ${rooms}. The rest stay for players.`,
  formatLodgingTaken: (taken, cap) => `${taken} of ${cap} taken by NPCs`,
  perks: {
    title: 'What each owner level brings',
    hint: 'The level grows with everything the tavern has earned over all your rounds.',
    now: 'now',
    next: 'next',
    threshold: 'Earned in total',
    rentShare: 'NPC rent for a night',
    eviction: 'A tenant out of the game is put out after',
    evictionNever: 'never',
    orderTier: 'NPC orders',
    orderWait: 'A guest waits for an order at the table',
    barWait: 'A guest waits for a drink at the bar',
    morning: 'A lodger orders in the morning',
    leave: 'Leaves if not served in the morning',
    water: 'Water in the store on joining',
    waterNone: '—',
  },
  formatPercent: (value) => `${value}%`,
  formatHours: (hours) => `${hours} h`,
  formatMinutes: (minutes) => `${minutes} min`,
  formatTiers: (tier) => `tiers 0–${tier}`,
  formatOwnerLevel: (numeral, max) => `Level ${numeral} of ${max}`,
};

export default locale;
