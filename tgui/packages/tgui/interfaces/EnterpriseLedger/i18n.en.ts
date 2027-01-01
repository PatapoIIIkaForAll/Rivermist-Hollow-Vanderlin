import guide from './guide.en';
import reviews from './reviews.en';
import type { Locale } from './types';

const levelNames = ['Bare', 'Poor', 'Good', 'Fine', 'Splendid'];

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
  levelNames,
  gradeNames: levelNames,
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
    surveyAgain: 'Survey again',
    resetView: 'Whole floor',
    legend: 'Rooms on this floor',
    planWaiting: 'Drawing the plan',
    legendEmpty: 'There are no rooms on this floor.',
    bookBalance: 'In the till',
    earnedRound: 'Earned this round',
    earnedToday: 'Earned today',
    takeoverDebt: 'Owed for the tavern',
  },
  prestige: {
    title: 'Prestige',
    level: 'Owner level',
    earned: 'Earned in all',
    next: 'Next level at',
    nextNone: 'The highest level is reached',
    house: 'Tavern level',
    gradesTitle: 'Saved upgrades',
    gradeEmpty: 'Not bought yet',
    gradeReady: 'Ready to use',
    gradeSpent: 'Already used this round',
  },
  room: {
    info: 'Info',
    upgrade: 'Upgrade',
    repair: 'Repair',
    about: 'Room',
    purpose: 'Purpose',
    floor: 'Floor',
    parts: 'Made of',
    size: 'Size',
    beds: 'Beds',
    level: 'Furnishing',
    effect: 'What it gives',
    effectNone: 'Nothing',
    seatings: 'Table sets',
    tenant: 'Tenant',
    tenantNone: 'Nobody lives here.',
    tenantName: 'Lives here',
    tenantPatron: 'a lodger of the house',
    tenantStay: 'Is put out in',
    tenantStayForever: 'Never put out',
    tenantRent: 'Pays a night',
    tenantAway: 'Away for',
    tenantHalf: 'over an hour: pays half in the evening',
    tenantKeys: 'Keys handed out',
    tenantMissed: 'Empty nights in a row',
    tenantDebt: 'Owes',
    tenantNeeds: 'Asks for',
    tenantNeedsNone: 'Nothing',
    contents: 'Furnishings',
    effectNow: 'Now',
    effectNext: 'After the upgrade',
    upgradeTitle: 'Upgrade',
    before: 'Before',
    after: 'After',
    upgradeItems: 'What will change',
    upgradeItemsNone: 'The furniture in this room will stay the same.',
    upgradeMaxLevel: 'This room cannot get any better.',
    upgradeBlocked: 'The room is out of order.',
    upgradeFunds: 'Till and account together',
    prestigeGrade: 'Use a saved one',
  },
  guests: {
    title: 'Guests',
    morning: 'Morning guest',
    morningDue: 'Comes at 8 in the morning',
    morningCame: 'Already here',
    morningNext: 'The next one comes tomorrow at 8',
    morningLocked: 'every way in was locked at 8, so the guest left',
    call: 'Send for a guest',
    callStaff: 'Only a manager may send for guests.',
    callNone: 'No more guests can be sent for today.',
    callLocked: 'Every way in is locked: no guest could come in.',
    entranceClosed: 'Every outside door is locked',
    present: 'In the house now',
    presentNone: 'No guests.',
    barStay: 'At the bar',
    barWalk: 'On the way to the bar',
    tableStay: 'At a table',
    tableWalk: 'Looking for a table',
    roomStay: 'Resting in a room',
    roomWalk: 'On the way to a room',
    leaving: 'Leaving',
    idle: 'Looking around',
    regular: 'regular',
  },
  regulars: {
    title: 'Regulars',
    missing: 'not on the menu',
    states: {
      here: 'in the house',
      gone: 'came today',
      due: 'may drop in',
    },
  },
  formatRegulars: (count, max) => `${count} of ${max}`,
  formatVisits: (visits) => `visits: ${visits}`,
  formatTrust: (trust, max) => `Fondness: ${trust} of ${max}`,
  reviews: {
    title: 'Reviews',
    none: 'No reviews yet.',
    lines: reviews,
  },
  formatRating: (rating) => `Rating of the house: ${rating.toFixed(1)} of 5`,
  debug: {
    title: 'Debug',
    note: 'Money and levels are real here: what you earn this round goes into prestige.',
    money: 'Money',
    bank: 'My bank account',
    players: 'Counted from townsfolk',
    debt: 'Owed for the tavern',
    ownerLevel: 'Owner level',
    grant: 'Give the rooms of this owner level',
    sell: 'Sell the tavern as if the innkeeper were long gone',
    rooms: 'Room levels',
    allRooms: 'All rooms',
    patrons: 'Guests (NPC)',
    patronsCount: 'In the house',
    summon: 'Summon',
    clearPatrons: 'Send them all away',
    time: 'Time and sleep',
    newDay: 'Start a new day',
    evening: 'Evening: lodgers pay',
    night: 'Night: pay for the shifts',
    tired: 'Make me tired',
    moodWorse: 'Worsen every mood',
    moodBetter: 'Lift every mood',
    shiftRest: 'Let the shifts run again today',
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
    capacity: 'Holds of each kind',
    empty: 'Nothing has been brought in yet.',
    price: 'Paid',
    funds: 'Till and account together',
  },
  kegs: {
    title: 'Kegs and drink',
    stored: 'Empty kegs kept',
    volume: 'Drink in store',
    custom: 'Other drinks',
    empty: 'There is no drink in the store yet.',
    store: 'Hand in a keg',
    takeEmpty: 'Take an empty keg',
    fill: 'Pour',
    other: 'other',
    water: 'Water',
    funds: 'Till and account together',
    share: 'You pay',
  },
  formatFloor: (number) => `Floor ${number}`,
  formatTiles: (tiles) => `${tiles} tiles`,
  formatRepair: (cost) => `Repair: ${cost}`,
  formatRepairHint: (book, account) =>
    `${book} from the till, or ${account} from your account if the till is short`,
  formatDamaged: (count) => `out of order: ${count}`,
  formatStains: (count) => `blood: ${count}`,
  formatBodies: (count) => `bodies: ${count}`,
  formatGone: (count) => `gone: ${count}`,
  formatMisplaced: (count) => `out of place: ${count}`,
  formatBroken: (count) => `broken: ${count}`,
  formatStay: (hours, minutes) => `${hours} h ${minutes} min`,
  formatUpgrade: (cost) => `Upgrade for ${cost}`,
  formatBuy: (cost) => `Buy out for ${cost}`,
  formatUnits: (amount) => `${amount} ligulae`,
  formatDrinkCost: (cost) => `Buy out for ${cost}`,
  formatShare: (share) => `${share}% of the price`,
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
    snatched: 'the mug was taken away',
    game: 'a good game',
    indecency: 'indecency in plain sight',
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
    ready: 'Fill the free places with what is ready',
    taskTitle: 'The menu has free places',
    markup: 'Markup',
    markupAll: 'Markup for everything',
    markupCheap: 'Guests are pleased',
    markupFair: 'The usual price',
    markupDear: 'Guests grumble',
  },
  formatMarkup: (value) => `${value}%`,
  formatMenuPlaces: (taken, places) => `${taken} of ${places}`,
  formatMenuTier: (tier) => `tier ${tier}`,
  formatTaskMenu: (departments) => departments.join(', '),
  shifts: {
    names: { bar: 'Barkeep', waitress: 'Waitress', cook: 'Cook' },
    blocks: {
      locked: 'Every way in is locked: no guest can come in.',
      seats: 'There is no free seat.',
      closed: 'The tavern is closed. Open it to begin.',
      zone: 'This part of the tavern is closed to guests.',
    },
    start: 'Start the shift',
    stop: 'End the shift',
    stopConfirm: 'End it?',
    stopShort: 'End it unpaid?',
    join: 'Join the shift',
    quit: 'Leave the shift',
    quitConfirm: 'Leave?',
    quitShort: 'Leave unpaid?',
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
    best: 'record',
    record: 'best shift yet',
    annexTitle: 'A house for adults adjoins the tavern',
    annexAllowed: 'Guests may make advances to you during a shift.',
    annexBarred: 'Off for you: Tavern Advances in your ERP preferences.',
  },
  house: {
    open: 'Open',
    closed: 'Closed',
    openIt: 'Open the tavern',
    closeIt: 'Close the tavern',
    closeConfirm: 'Close it?',
    doors: 'Where guests may go',
    zones: {
      bar: 'Bar',
      tables: 'Tables',
      terrace: 'Terrace',
      rooms: 'Rooms',
    },
    zoneClosed: 'Guests are not let in here now',
    cash: 'Till',
    put: 'Put in',
    take: 'Take',
    takeAll: 'Take it all',
  },
  formatTax: (percent) => `Tax at dawn: ${percent}%`,
  formatPlayers: (sum, limit) => `Counted from townsfolk: ${sum} of ${limit}`,
  formatExperience: (percent) =>
    `${percent}% of the takings count as experience`,
  staff: {
    tabPeople: 'People',
    tabHands: 'Hired hands',
    tabApplicants: 'Looking for work',
    ranks: ['', 'staff', 'manager', 'co-owner', 'owner'],
    away: 'not in the game',
    dismissed: 'dismissed',
    wage: 'A shift pays',
    recruit: 'Offer a job to someone near',
    lookAround: 'Look around',
    recruitNone: 'Nobody is near.',
    promote: 'Make a co-owner',
    demote: 'No longer a co-owner',
    dismiss: 'Dismiss',
    recall: 'Take back',
    sure: 'Sure?',
    copyHandbook: "Copy the innkeeper's handbook",
    copiedToday: 'A copy has been made today',
    handsNone: 'Nobody yet.',
    applicantsNone: 'Nobody is looking for work today.',
    roles: {
      barman: 'Barkeep',
      cook: 'Cook',
      waitress: 'Waitress',
      bard: 'Bard',
      bouncer: 'Bouncer',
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
    queueNone: 'Empty',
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
  },
  formatWage: (wage) => `${wage} a day`,
  formatShifts: (shifts, paid, owed) =>
    [
      shifts ? `Shifts counted: ${shifts}` : 'No shifts counted yet',
      paid && `received ${paid}`,
      owed && `${owed} to come`,
    ]
      .filter(Boolean)
      .join(', '),
  formatDebt: (days) =>
    days > 1 ? `Unpaid days: ${days}` : 'Not paid yesterday',
  formatRoute: (points, max) =>
    points ? `points: ${points} of ${max}` : 'stands still',
  formatCustomer: (name) => `for ${name}`,
  commissions: {
    town: 'The town asks',
    townNone: 'No more requests for today.',
    people: 'The neighbours ask',
    peopleNone: 'Nobody has ordered anything yet.',
    sent: 'Sent off',
    sentNone: 'Nothing has been sent yet.',
    give: 'Hand in',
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
  tryst: {
    title: 'Alone together',
    you: 'You',
    leave: 'Leave',
    left: (seconds) => `${seconds} s left`,
    steps: {
      whisper: 'Whisper',
      kiss: 'Kiss',
      caress: 'Caress',
      embrace: 'Embrace',
      tease: 'Tease',
      yield: 'Give in',
    },
  },
  host: {
    title: 'Tavern prestige',
    warning:
      "Risky: every edit is written straight into the player's save and cannot be undone. Each change goes to the host log.",
    players: 'Players of the round',
    search: 'Search',
    refresh: 'Refresh',
    offline: 'Left the game',
    level: 'Owner level',
    earned: 'Earned in all',
    save: 'Save',
    round: 'This round',
    grades: 'Saved upgrades',
  },
  formatSpan: (minutes, seconds) =>
    [minutes && `${minutes} min`, seconds && `${seconds} s`]
      .filter(Boolean)
      .join(' '),
  shiftRules: {
    length: 'Lasts',
    crowd: 'Guests at once',
    wait: 'They wait',
    urgent: 'In a hurry',
    best: 'Record',
  },
  formatShiftRest: (clock) => `${clock} until dawn`,
  formatShiftMenu: (departments) =>
    `Fill the menu first: ${departments.join(' and ').toLowerCase()}.`,
  formatShiftResults: (results) =>
    [
      `Served ${results.served} of ${results.served + results.missed}`,
      `takings ${results.earned}`,
      results.tips ? `tips ${results.tips}` : '',
    ]
      .filter(Boolean)
      .join(', '),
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
    call: 'Send for one',
    open: 'Open',
    closed: 'The tavern is closed',
  },
  formatTaskWait: (guest, dish) => `${guest} is waiting for ${dish}`,
  formatTaskNote: (guest) => `${guest} is taking an order note to the bar`,
  formatTaskMood: (guest, mood) => `${guest}: ${mood.toLowerCase()} mood`,
  formatTaskTrouble: (guest, trouble) => `${guest} ${trouble}`,
  formatTaskCalls: (left) => `You can send for ${left} more guests`,
  formatTaskUpgrade: (room, level) =>
    `${room} can be upgraded: ${levelNames[level].toLowerCase()}`,
  formatTaskUpgradeCost: (cost, funds) =>
    `It costs ${cost}; the till and your account hold ${funds}`,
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
      case 'guest_snatched':
        return `${guest}: an unfinished drink was taken from the guest`;
      case 'guest_scared':
        return `${guest} took fright at a sneaker and went off`;
      case 'guest_upset':
        return entry.spilled
          ? `${guest}: a drink was spilled next to the guest`
          : `${guest}: crockery was thrown next to the guest`;
      case 'shift_done':
        return [
          `${guest} shift: ${entry.count} served`,
          `${entry.missed} missed`,
          `+${entry.paid}`,
          entry.tip ? `${entry.tip} in tips` : '',
        ]
          .filter(Boolean)
          .join(', ');
      case 'rent':
        return `Lodgers paid for the night: +${entry.paid}`;
      case 'night':
        return `A night in ${room}: +${entry.paid}`;
      case 'upgrade':
        return `${room} is now ${levelNames[entry.level || 0].toLowerCase()}`;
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
      case 'deposited':
        return `Put into the till: +${entry.paid} (${entry.who})`;
      case 'hired':
        return `New on the staff: ${entry.who}`;
      case 'fired':
        return `No longer works here: ${entry.who}`;
      case 'promoted':
        return `A new co-owner: ${entry.who}`;
      case 'demoted':
        return `No longer a co-owner: ${entry.who}`;
      case 'tavern_sold':
        return `The tavern is sold${entry.paid ? ` for ${entry.paid}` : ''}${entry.who ? `, its former innkeeper: ${entry.who}` : ''}`;
      case 'tavern_taken':
        return `New innkeeper: ${entry.who}${entry.paid ? `, ${entry.paid} owed for the tavern` : ''}`;
      case 'wages':
        return `Wages for the shifts: −${entry.paid}`;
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
      case 'tipped':
        return `${entry.who} leaves a tip for ${entry.dish}: ${entry.paid}`;
      case 'forged':
        return 'The pages of the chronicle are mixed up: somebody has been at the book';
      case 'pickpocket':
        return entry.who
          ? `A pickpocket was caught in the hall: ${entry.who}`
          : 'A pickpocket was seen in the hall, but nobody saw the face';
      case 'guest_robbed':
        return `${guest}: robbed, with nothing to pay with`;
      case 'hand_harassed':
        return `${entry.who} would not leave ${entry.hand} alone`;
      case 'indecency':
        return `Indecency in public: ${entry.who} and ${entry.hand}`;
      case 'regular_new':
        return `${entry.who} is a regular now`;
      case 'regular_came':
        return `A regular is back: ${entry.who}`;
      case 'regular_gift':
        return `${entry.who} brought the house a sack of products`;
      case 'regular_lost':
        return `${entry.who}, once a regular, will not come again`;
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
  formatLodgingTaken: (taken, cap) => `${taken} of ${cap} taken by NPCs`,
  perks: {
    title: 'What each owner level brings',
    now: 'now',
    next: 'next',
    threshold: 'Earned in total',
    playerLimit: 'Counted from townsfolk',
    playerAny: 'no limit',
    rentShare: 'NPC rent for a night',
    eviction: 'An absent tenant is put out after',
    evictionNever: 'never',
    menuPlaces: 'Places in a menu section',
    whim: 'Ask for what is not on the menu',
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
