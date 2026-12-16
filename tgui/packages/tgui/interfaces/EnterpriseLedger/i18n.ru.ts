import type { Locale } from './types';

const locale: Locale = {
  language: 'ru',
  windowTitle: 'Книга предприятия',
  enterpriseNames: {
    enterprise: 'Предприятие',
    tavern: 'Таверна',
  },
  pages: {
    overview: 'Сводка',
    guests: 'Гости и заказы',
    premises: 'Помещения',
    prestige: 'Развитие',
    menu: 'Меню',
    shifts: 'Смены',
    staff: 'Персонал',
    commissions: 'Поручения',
    debug: 'Дебаг',
  },
  purposes: {
    storage: 'Склад',
    drink_storage: 'Склад напитков',
    guest_room: 'Жилая комната',
    service_hall: 'Комната обслуживания',
    staff_quarters: 'Жилая комната персонала',
    kitchen: 'Кухня',
    horny_room: 'Horny Room',
    terrace: 'Терраса',
  },
  enterprisePurposes: {
    tavern: {
      service_hall: 'Зал для встреч',
    },
  },
  purposeUnknown: 'Комната',
  levelNames: ['Без отделки', 'Дерево', 'Железо и бронза', 'Серебро', 'Золото'],
  guestKinds: {
    traveller: 'Путник',
    labourer: 'Работяга',
    merchant: 'Странствующий торговец',
    sellsword: 'Наёмник',
    minstrel: 'Менестрель',
    noble: 'Знатный гость',
    vagrant: 'Бродяга',
  },
  labels: {
    yourRole: 'Ваша роль',
    roleManager: 'Управляющий',
    roleStaff: 'Сотрудник',
    roleOutsider: 'Посторонний',
    shift: 'Смена',
    shiftInactive: 'Не начата',
    shiftOpen: 'К сменам',
    sectionInProgress: 'Этот раздел книги пока пуст.',
    premises: 'Помещения',
    premisesMissing: 'Не найдены: книга стоит вне помещений.',
    basement: 'Подвал',
    guestRooms: 'Жилые комнаты',
    guestRoomsNone: 'Не найдены',
    surveyAgain: 'Осмотреть заново',
    resetView: 'Вернуть как было',
    legend: 'Комнаты этажа',
    legendHint:
      'Щёлкните комнату на плане или в списке. План можно тянуть мышью и приближать колесом.',
    legendEmpty: 'На этом этаже комнат нет.',
    roomFinished: 'Лучше уже некуда',
    bookBalance: 'В книге',
    bookHint:
      'Положите монеты на книгу, чтобы внести их. Забрать их нельзя: они идут на улучшения, починку и закупку.',
    earnedRound: 'Заработано за раунд',
    earnedToday: 'Заработано за день',
  },
  prestige: {
    title: 'Престиж',
    level: 'Уровень владельца',
    earned: 'Заработано всего',
    next: 'Следующий уровень при',
    nextNone: 'Достигнут высший уровень',
    roundNote: 'Принятое книгой за этот раунд прибавится в конце раунда.',
    gradesTitle: 'Prestige Ledger Upgrades',
    gradesHint:
      'Первое оплаченное улучшение комнаты каждого уровня сохраняется на вашем аккаунте, по одному на уровень. В следующих раундах кнопка Prestige Grade в комнате тратит его бесплатно.',
    gradeLocked: 'Откроется с этим уровнем владельца',
    gradeEmpty: 'Пока не сохранено',
    gradeReady: 'Сохранено, можно применить',
    gradeSpent: 'Сохранено, применено в этом раунде',
  },
  room: {
    info: 'Сведения',
    upgrade: 'Улучшить',
    about: 'Комната',
    purpose: 'Назначение',
    floor: 'Этаж',
    parts: 'Состоит из',
    size: 'Размер',
    beds: 'Кровати',
    level: 'Уровень',
    effect: 'Эффект',
    effectNone: 'Пока не задан',
    rent: 'Ночь стоит',
    rentNone: 'Бесплатно',
    seatings: 'Гарнитуры стол–стулья',
    tenant: 'Жилец',
    tenantNone: 'Здесь никто не живёт.',
    tenantName: 'Живёт',
    tenantPatron: 'постоялец заведения',
    tenantStay: 'Выселят через',
    tenantStayForever: 'Не выселяется',
    tenantRent: 'Платит за ночь',
    tenantAway: 'Не в игре уже',
    tenantHalf: 'больше часа: вечером платит половину',
    tenantNeeds: 'Ему нужно',
    tenantNeedsNone: 'Ничего',
    contents: 'Содержимое',
    contentsNone: 'В комнате пусто.',
    effectNow: 'Сейчас',
    effectNext: 'После улучшения',
    upgradeItems: 'Предметы, которые перейдут на новый уровень',
    upgradeItemsNone: 'Со следующим уровнем в этой комнате ничего не меняется.',
    upgradeMaxLevel: 'Комната уже высшего уровня.',
    upgradeBlocked:
      'Верните вещи на место или почините комнату: пока в ней чего-то нет на месте или что-то сломано, улучшить её нельзя.',
    upgradeNotForSale:
      'Первый уровень не продаётся: он приходит с первым уровнем владельца.',
    upgradeFunds: 'В книге и на счёте вместе',
    prestigeGrade: 'Prestige Grade',
    prestigeGradeHint:
      'Тратит улучшение этого уровня, сохранённое на вашем аккаунте.',
  },
  guests: {
    title: 'Гости',
    hint: 'Каждое утро, в 8 часов, один гость приходит сам. Управляющий может за день позвать ещё двоих: гость приходит к ближайшей незапертой входной двери.',
    morning: 'Утренний гость',
    morningDue: 'Придёт в 8 утра',
    morningNext: 'Следующий придёт завтра в 8 утра',
    morningLocked: 'в 8 все входы были заперты, и гость ушёл',
    calls: 'Можно позвать сегодня',
    call: 'Позвать гостя',
    callStaff: 'Звать гостей может только управляющий.',
    callNone: 'На сегодня гостей больше не позвать.',
    callLocked: 'Все входы заперты: гостю не войти.',
    entrance: 'Вход',
    entranceOpen: 'Открыт',
    entranceClosed: 'Все входные двери заперты',
    present: 'Сейчас в заведении',
    presentNone: 'Гостей нет.',
    who: 'Гость',
    doing: 'Занятие',
    barStay: 'Сидит у стойки',
    barWalk: 'Идёт к стойке',
    tableStay: 'Сидит за столом',
    tableWalk: 'Ищет стол',
    roomStay: 'Отдыхает в комнате',
    roomWalk: 'Идёт в комнату',
    leaving: 'Уходит',
    idle: 'Осматривается',
  },
  debug: {
    title: 'Дебаг',
    note: 'Эта страница есть только в сборке с TAVERN_TEST. Всё выставленное здесь настоящее для раунда, а заработок раунда сохраняется на аккаунт как обычно.',
    money: 'Деньги',
    bank: 'Мой счёт в банке',
    ownerLevel: 'Уровень владельца',
    grant: 'Выдать комнаты этого уровня владельца',
    rooms: 'Уровни комнат',
    allRooms: 'Все комнаты',
    patrons: 'Гости (НПС)',
    patronsCount: 'В заведении',
    summon: 'Призвать',
    clearPatrons: 'Убрать всех',
    time: 'Время и сон',
    newDay: 'Начать новый день',
    evening: 'Вечер: постояльцы платят',
    tired: 'Сделать меня уставшим',
    moodWorse: 'Настроение всех хуже',
    moodBetter: 'Настроение всех лучше',
    shiftRest: 'Сбросить перерыв смен',
    trouble: 'Неприятности: все гости сразу',
    troubleKinds: {
      drunk: 'Напоить',
      rowdy: 'Сделать буйными',
      thief: 'Сделать ворами',
      brawl: 'Начать потасовку',
    },
  },
  stock: {
    title: 'Место закупки',
    hint: 'Поднесите еду к месту закупки, чтобы продать её: платят сразу. Управляющие выкупают её ниже.',
    capacity: 'Вмещает каждого вида',
    empty: 'Пока ничего не принесли.',
    price: 'Заплачено',
    buy: 'Выкупить',
    funds: 'В книге и на счёте вместе',
  },
  kegs: {
    title: 'Бочки и напитки',
    hint: 'Слейте в пост бутылку или кружку или сдайте бочку (подтащите её и нажмите «Сдать бочку» или перетащите мышью на пост): за алкоголь платит город, вода бесплатна, а то, что уже принадлежит заведению, не принимается. Пустая бочка уходит на склад, если там есть место. Напитки выкупает только персонал, за 90% цены; воду берёт кто угодно. Наливают в бочку, которую вы тащите, а если её нет — в бочку со склада.',
    stored: 'Пустых бочек на складе',
    volume: 'Напитков в хранилище',
    custom: 'Других напитков',
    noKegs: 'хранят с первого уровня',
    empty: 'В хранилище пока нет напитков.',
    store: 'Сдать бочку',
    takeEmpty: 'Взять пустую бочку',
    fill: 'Налить',
    other: 'другой',
    water: 'Вода',
    funds: 'В книге и на счёте вместе',
    share: 'Вы платите',
  },
  formatPremises: (floors, basements, tiles) =>
    `Этажей: ${floors}, подвальных уровней: ${basements}, клеток: ${tiles}`,
  formatFloor: (number) => `Этаж ${number}`,
  formatTiles: (tiles) => `клеток: ${tiles}`,
  formatBeds: (beds) => `кроватей: ${beds}`,
  formatRepair: (cost) => `Починить: ${cost}`,
  formatRepairHint: (book, account) =>
    `${book} из книги; если в ней меньше — ${account} со счёта`,
  formatDamaged: (count) => `не в порядке: ${count}`,
  formatGone: (count) => `пропало: ${count}`,
  formatMisplaced: (count) => `не на месте: ${count}`,
  formatBroken: (count) => `сломано: ${count}`,
  formatLevel: (level, maxLevel) => `${level} из ${maxLevel}`,
  formatLevelUp: (level, nextLevel) => `Уровень ${level} → ${nextLevel}`,
  formatStay: (hours, minutes) => `${hours} ч ${minutes} мин`,
  formatUpgrade: (cost) => `Улучшить за ${cost}`,
  formatRent: (rent) => `${rent} за ночь`,
  formatBuy: (cost) => `Выкупить за ${cost}`,
  formatCapacity: (cap) => `по ${cap} каждого вида`,
  formatUnits: (amount) => `${amount} ед.`,
  formatDrinkCost: (cost) => `Выкупить за ${cost}`,
  formatShare: (share) => `${share}% цены`,
  formatMorningCame: (kind) => `Гость уже пришёл: ${kind}`,
  formatCalls: (left, max) => `ещё ${left} из ${max}`,
  moods: ['Агрессивное', 'Паршивое', 'Нейтральное', 'Хорошее', 'Отличное'],
  moodCauses: {
    seat: 'не нашлось места',
    table: 'за этим столом ел кто-то другой',
    place_good: 'понравилось заведение',
    place_bad: 'слишком бедная обстановка',
    order_good: 'понравился заказ',
    order_bad: 'заказ разочаровал',
    late: 'заказ не принесли',
    thrown: 'рядом швырнули посуду',
    spilled: 'рядом разлили напиток',
    music: 'играет музыка',
    dear: 'дерут втридорога',
    cheap: 'приятные цены',
    rowdy: 'рядом кто-то буянит',
    hurt: 'с гостем обошлись грубо',
    company: 'приятная компания',
    refused: 'получил отказ',
  },
  statuses: ['чернь', 'простолюдины', 'уважаемый люд', 'благородные'],
  formatMood: (mood, cause) =>
    cause ? `Настроение: ${mood}, ${cause}` : `Настроение: ${mood}`,
  drunkSteps: ['', 'навеселе', 'пьян'],
  troubles: { rowdy: 'буянит', brawl: 'дерётся', flight: 'вор' },
  troubleTasks: {
    rowdy: 'буянит',
    brawl: 'в потасовке',
    flight: 'убегает с добычей',
  },
  troubleHints: {
    rowdy: 'Выставить его можно через осмотр или силой.',
    brawl: 'Побитого гостя выносят, остальные скоро уйдут.',
    flight: 'Сбейте его с ног, и он всё выронит.',
  },
  orders: {
    walk: 'Идёт за свой стол',
    note: 'Несёт записку с заказом к стойке',
    wait: 'Ждёт заказ',
    meal: 'Ест',
    morning: 'утренний заказ',
    debugMorning: 'Утро: постояльцы заказывают',
    barWait: 'Ждёт у стойки',
    barMeal: 'Пьёт у стойки',
  },
  formatOrderLeft: (minutes) => `ещё ${minutes} мин`,
  menu: {
    cardTitle: 'Меню',
    departments: { kitchen: 'Кухня', bar: 'Стойка' },
    tiers: {
      kitchen: [
        'Скудная еда',
        'Бедная еда',
        'Обычная еда',
        'Хорошая еда',
        'Роскошная еда',
      ],
      bar: [
        'Простые напитки',
        'Приятные напитки',
        'Хорошие напитки',
        'Отменные напитки',
        'Редкие напитки',
      ],
    },
    search: 'Найти по названию',
    nothing: 'Ничего похожего нет.',
    remove: 'Убрать из меню',
    clear: 'Убрать всё',
    clearConfirm: 'Убрать всё?',
    followed: 'Гости заказывают только отсюда.',
    asleep: 'Для вашего уровня владельца такое пока не просят.',
    kitchenHint:
      'Цена блюда: продукты по сегодняшнему рынку, умноженные на полтора, и ваша наценка.',
    taskTitle: 'Меню не составлено',
    markup: 'Наценка',
    markupAll: 'Наценка на всё сразу',
    markupCheap: 'Дешевле обычного: гости довольны',
    markupFair: 'Обычная цена',
    markupDear: 'Слишком дорого: гости недовольны',
  },
  formatMarkup: (value) => `${value}%`,
  formatMenuMissing: (missing) =>
    `Гости просят что угодно. Добавьте ещё ${missing}, и они будут заказывать отсюда.`,
  formatMenuLocked: (count, numeral) =>
    `${count} в списке, с уровня владельца ${numeral}`,
  formatMenuTier: (tier) => `тир ${tier}`,
  formatMenuBarHint: (portion) =>
    `Цена порции, ${portion} ед.: сколько напиток стоит на рынке сегодня, умноженное на полтора, и ваша наценка.`,
  formatTaskMenu: (departments) =>
    `${departments.join(' и ')}: пока гости просят что угодно.`,
  shifts: {
    names: { bar: 'Бармен', waitress: 'Официантка', cook: 'Повар' },
    about: {
      bar: 'Гости садятся к стойке и просят налить.',
      waitress: 'Гости садятся за столы и ждут, пока им принесут.',
      cook: 'К стойке идут голодные, и всем нужна еда.',
    },
    extras: {
      bar: [
        'Довольный гость может попросить ещё.',
        'Бывают пьяные, буйные и воры.',
      ],
      waitress: [
        'К блюду нужна вилка или ложка на столе.',
        'Довольный гость может закапризничать и заказать ещё.',
        'Пьяный может подставить подножку или схватить за рукав.',
      ],
      cook: [
        'Иногда просят блюдо, которого нет в меню.',
        'Едят мгновенно и не обижаются, если еду бросить.',
        'Бывают пьяные, буйные и воры.',
      ],
    },
    blocks: {
      locked: 'Все входы заперты: гости не войдут.',
      seats: 'Нет свободных мест.',
    },
    start: 'Начать смену',
    stop: 'Закончить смену',
    stopConfirm: 'Закончить?',
    join: 'Выйти на смену',
    quit: 'Уйти со смены',
    toMenu: 'К меню',
    left: 'до конца смены',
    closing: 'закрываемся, новых гостей не будет',
    served: 'подано',
    missed: 'упущено',
    guests: 'в зале',
    earned: 'выручка',
    tips: 'чаевые',
    workers: 'На смене',
    last: 'Прошлая смена',
    annexTitle: 'К таверне примыкает заведение для взрослых',
    annexAllowed:
      'Гости могут заигрывать с вами на смене. Соглашаться или нет, решаете вы.',
    annexBarred:
      'Вас это не коснётся, пока вы не включите «Tavern Advances» в настройках ERP.',
  },
  formatSpan: (minutes, seconds) =>
    [minutes && `${minutes} мин`, seconds && `${seconds} с`]
      .filter(Boolean)
      .join(' '),
  formatShiftPace: (length, interval, crowd) =>
    `Длится ${length}. Гость раз в ${interval} и чаще к концу, до ${crowd} сразу.`,
  formatShiftWait: (wait, urgentWait, chance) =>
    chance >= 100
      ? `Спешат все: ждут не дольше ${urgentWait}.`
      : `Ждут до ${wait}. Спешат ${chance}%: ждут ${urgentWait}.`,
  formatShiftRest: (clock) => `Перерыв: ещё ${clock}`,
  formatShiftMenu: (departments) =>
    `Сначала составьте меню: ${departments.join(' и ').toLowerCase()}.`,
  formatShiftResults: (results) =>
    `Подано ${results.served} из ${results.served + results.missed}. Выручка ${results.earned}, чаевые ${results.tips}.`,
  nav: {
    manage: 'Управление',
    soon: 'Скоро',
    soonTag: 'скоро',
    soonHint: 'Этот раздел ещё в работе.',
  },
  subtitles: {
    overview: 'Что требует внимания и что случилось за день.',
    guests: 'Кто в зале, что заказано и сколько ещё ждут.',
    menu: 'Что подают: гости заказывают только то, что в меню.',
    shifts: 'Выберите роль, и гости пойдут один за другим.',
    premises: 'Карта этажей, уровни комнат и что не на месте.',
    prestige: 'Уровень владельца и что даёт следующий.',
    debug: 'Только в тестовой сборке.',
  },
  roman: ['0', 'I', 'II', 'III', 'IV'],
  dayParts: {
    dawn: 'Рассвет',
    day: 'День',
    dusk: 'Закат',
    night: 'Ночь',
  },
  dayNext: {
    dawn: 'рассвет',
    day: 'день',
    dusk: 'закат',
    night: 'ночь',
  },
  dayHints: {
    dawn: 'На рассвете начинается новый день: приходит утренний гость, и снова можно звать гостей.',
    day: '',
    dusk: 'На закате постояльцы-NPC и жильцы, которых нет в игре, платят за ночь.',
    night: '',
  },
  formatDayLeft: (next, clock) => `${next} через ${clock}`,
  kpi: {
    book: 'В книге',
    guests: 'Гости',
    premises: 'Помещения',
    intact: 'В порядке',
    owner: 'Уровень владельца',
    maxed: 'Высший уровень',
    present: 'В заведении',
    waiting: 'Ждут заказ',
    morning: 'Утренний гость',
    call: 'Позвать гостя',
    damaged: 'не в порядке',
  },
  formatToday: (amount) => `сегодня +${amount}`,
  formatWaiting: (count) => (count ? `ждут заказ: ${count}` : 'заказов нет'),
  formatToNext: (amount) => `до следующего ${amount}`,
  tasks: {
    title: 'Дела',
    quiet: 'Всё спокойно: срочных дел нет.',
    locked: 'Все входные двери заперты',
    lockedMorning: 'Утренний гость не сможет войти.',
    lockedLater: 'Новые гости не войдут.',
    damagedHint: 'Пока вещи не на месте, нет ни улучшений, ни баффов.',
    call: 'Позвать',
    open: 'Открыть',
  },
  formatTaskWait: (guest, dish) => `${guest} ждёт: ${dish}`,
  formatTaskNote: (guest) => `${guest} несёт записку к стойке`,
  formatTaskMood: (guest, mood) => `${guest}: ${mood.toLowerCase()} настроение`,
  formatTaskTrouble: (guest, trouble) => `${guest} ${trouble}`,
  formatTaskDamaged: (room, count) => `${room}: не в порядке ${count}`,
  formatTaskCalls: (left) => `Можно позвать гостей: ещё ${left}`,
  formatTaskUpgrade: (room, level) =>
    `«${room}» можно поднять до уровня ${level}`,
  formatTaskUpgradeCost: (cost, funds) =>
    `Стоит ${cost}, в книге и на счёте ${funds}`,
  formatLeft: (clock) => `осталось ${clock}`,
  chronicle: {
    title: 'Летопись',
    empty: 'Пока ничего не случилось.',
  },
  formatChronicle: (entry, guest, room) => {
    switch (entry.kind) {
      case 'order_served':
        return entry.tip
          ? `${guest}: подан заказ «${entry.dish}», +${entry.paid}, чаевые ${entry.tip}`
          : `${guest}: подан заказ «${entry.dish}», +${entry.paid}`;
      case 'order_failed':
        return `${guest}: заказ «${entry.dish}» так и не подали`;
      case 'guest_came':
        return `Пришёл гость: ${guest}`;
      case 'guest_fed_up':
        return `${guest}: терпение лопнуло, гость ушёл`;
      case 'guest_offended':
        return `${guest}: гостя обидели, гость ушёл`;
      case 'guest_killed':
        return entry.killer
          ? `${guest}: гостя убили, ${entry.killer} в розыске как убийца`
          : `${guest}: гостя нашли мёртвым`;
      case 'guest_scared':
        return `${guest}: гостя спугнул крадущийся, гость ушёл`;
      case 'guest_upset':
        return entry.spilled
          ? `${guest}: рядом с гостем разлили напиток`
          : `${guest}: рядом с гостем швырнули посуду`;
      case 'shift_done':
        return `Смена «${guest}»: подано ${entry.count}, упущено ${entry.missed}, +${entry.paid}, чаевые ${entry.tip}`;
      case 'rent':
        return `Постояльцы заплатили за ночь: +${entry.paid}`;
      case 'night':
        return `Ночлег в «${room}»: +${entry.paid}`;
      case 'upgrade':
        return `«${room}»: новый уровень ${entry.level}`;
      case 'repair':
        return `«${room}»: починка за ${entry.paid}`;
      case 'damage':
        return `«${room}»: не в порядке ${entry.count}`;
      case 'brawl':
        return `Потасовка, сцепилось гостей: ${entry.count}`;
      case 'theft':
        return `${guest}: гость стащил чужое и бежит к выходу`;
      case 'theft_stopped':
        return `${guest}: вора сбили с ног, добыча осталась в таверне`;
      default:
        return entry.kind;
    }
  },
  hall: {
    title: 'Сейчас в зале',
    all: 'Все гости',
    none: 'В зале пусто.',
  },
  board: {
    ordersTitle: 'Заказы гостей',
    ordersNone: 'Заказов нет',
    guestsTitle: 'Гости в заведении',
    lodgingTitle: 'Постояльцы NPC',
    kindsTitle: 'Кто к нам ходит',
    kindsHint:
      'Среднее из уровня владельца, лучшего зала и лучшей комнаты. Чем слава выше, тем чаще приходят гости побогаче.',
    kindsNever: 'не придёт',
    wish: 'по желанию',
    eating: 'Ест',
    carrying: 'Несёт записку к стойке',
    walking: 'Идёт за свой стол',
    atBar: 'У стойки',
    urgent: 'Срочно',
    cutlery: 'вилка или ложка',
  },
  formatPortion: (portion) => `от ${portion} ед.`,
  formatRenown: (numeral, max) => `Слава заведения: ${numeral} из ${max}`,
  formatLodging: (cap, rooms) =>
    `NPC занимают не больше половины жилых комнат: ${cap} из ${rooms}. Остальные остаются игрокам.`,
  formatLodgingTaken: (taken, cap) => `занято NPC: ${taken} из ${cap}`,
  perks: {
    title: 'Что даёт уровень владельца',
    hint: 'Столбец «сейчас» — ваш уровень. Он растёт от всего, что заработано за все раунды.',
    now: 'сейчас',
    next: 'далее',
    threshold: 'Нужно заработать всего',
    rentShare: 'Плата NPC за ночь',
    eviction: 'Жилец вне игры выселяется через',
    evictionNever: 'никогда',
    orderTier: 'Заказы NPC',
    orderWait: 'Гость ждёт заказ за столом',
    barWait: 'Гость ждёт напиток у стойки',
    morning: 'Постоялец заказывает утром',
    leave: 'Уходит, если утром не обслужили',
    water: 'Вода на складе при входе',
    waterNone: '—',
  },
  formatPercent: (value) => `${value}%`,
  formatHours: (hours) => `${hours} ч`,
  formatMinutes: (minutes) => `${minutes} мин`,
  formatTiers: (tier) => `тиры 0–${tier}`,
  formatOwnerLevel: (numeral, max) => `Уровень ${numeral} из ${max}`,
};

export default locale;
