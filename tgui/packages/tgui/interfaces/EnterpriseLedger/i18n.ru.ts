import guide from './guide.ru';
import reviews from './reviews.ru';
import type { Locale } from './types';

const gradeNames = ['Нет', 'Бедная', 'Хорошая', 'Дорогая', 'Великолепная'];

const levelNames = gradeNames.map((name, level) =>
  level ? `${name} отделка` : 'Без отделки',
);

const locale: Locale = {
  language: 'ru',
  guide: {
    open: 'Что здесь что',
    back: 'Назад',
    next: 'Дальше',
    done: 'Понятно',
    steps: guide,
  },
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
  levelNames,
  gradeNames,
  guestKinds: {
    traveller: 'Путник',
    labourer: 'Работяга',
    merchant: 'Странствующий торговец',
    sellsword: 'Наёмник',
    minstrel: 'Менестрель',
    noble: 'Знатный гость',
    vagrant: 'Бродяга',
    drunkard: 'Пьяница',
    gambler: 'Игрок',
    cutpurse: 'Тёмная личность',
    townsman: 'Горожанин',
    artisan: 'Ремесленник',
    adventurer: 'Приключенец',
    caravaneer: 'Караванщик',
    guard: 'Стражник после службы',
    seer: 'Гадалка',
    citizen: 'Зажиточный горожанин',
    priest: 'Священник',
    veteran: 'Бывалый приключенец',
    knight: 'Рыцарь',
    guildmaster: 'Глава гильдии',
  },
  labels: {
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
    surveyAgain: 'Осмотреть заново',
    resetView: 'Весь этаж',
    legend: 'Комнаты этажа',
    planWaiting: 'Рисуем план',
    legendEmpty: 'На этом этаже комнат нет.',
    bookBalance: 'В кассе',
    earnedRound: 'Заработано за раунд',
    earnedToday: 'Заработано за день',
    takeoverDebt: 'Долг за таверну',
  },
  prestige: {
    title: 'Престиж',
    level: 'Уровень владельца',
    earned: 'Заработано всего',
    next: 'Следующий уровень при',
    nextNone: 'Достигнут высший уровень',
    house: 'Уровень таверны',
    gradesTitle: 'Сохранённые улучшения',
    gradeEmpty: 'Ещё не куплено',
    gradeReady: 'Можно поставить',
    gradeSpent: 'Уже поставлено в этом раунде',
  },
  room: {
    info: 'Сведения',
    upgrade: 'Улучшить',
    repair: 'Починить',
    about: 'Комната',
    purpose: 'Назначение',
    floor: 'Этаж',
    parts: 'Состоит из',
    size: 'Размер',
    beds: 'Кровати',
    level: 'Отделка',
    effect: 'Что даёт',
    effectNone: 'Ничего',
    seatings: 'Столов со стульями',
    tenant: 'Жилец',
    tenantNone: 'Здесь никто не живёт.',
    tenantName: 'Живёт',
    tenantPatron: 'постоялец заведения',
    tenantStay: 'Выселят через',
    tenantStayForever: 'Не выселяется',
    tenantRent: 'Платит за ночь',
    tenantAway: 'Отсутствует уже',
    tenantHalf: 'больше часа: вечером платит половину',
    tenantKeys: 'Ключей на руках',
    tenantMissed: 'Пустых ночей подряд',
    tenantDebt: 'Долг',
    tenantNeeds: 'Ему нужно',
    tenantNeedsNone: 'Ничего',
    contents: 'Обстановка',
    effectNow: 'Сейчас',
    effectNext: 'После улучшения',
    upgradeTitle: 'Улучшение',
    before: 'Было',
    after: 'Стало',
    upgradeItems: 'Что обновится',
    upgradeItemsNone: 'Обстановка в этой комнате не изменится.',
    upgradeMaxLevel: 'Лучше эту комнату уже не сделать.',
    upgradeBlocked: 'Комната не в порядке.',
    upgradeFunds: 'В кассе и на счёте вместе',
    prestigeGrade: 'Поставить сохранённое',
  },
  guests: {
    title: 'Гости',
    morning: 'Утренний гость',
    morningDue: 'Придёт в 8 утра',
    morningCame: 'Уже пришёл',
    morningNext: 'Следующий придёт завтра в 8 утра',
    morningLocked: 'в 8 все входы были заперты, и гость ушёл',
    call: 'Позвать гостя',
    callStaff: 'Звать гостей может только управляющий.',
    callNone: 'На сегодня гостей больше не позвать.',
    callLocked: 'Все входы заперты: гостю не войти.',
    entranceClosed: 'Все входные двери заперты',
    present: 'Сейчас в заведении',
    presentNone: 'Гостей нет.',
    barStay: 'Сидит у стойки',
    barWalk: 'Идёт к стойке',
    tableStay: 'Сидит за столом',
    tableWalk: 'Ищет стол',
    roomStay: 'Отдыхает в комнате',
    roomWalk: 'Идёт в комнату',
    leaving: 'Уходит',
    idle: 'Осматривается',
    regular: 'постоянный гость',
  },
  regulars: {
    title: 'Постоянные гости',
    missing: 'нет в меню',
    states: {
      here: 'в таверне',
      gone: 'уже был сегодня',
      due: 'ещё может зайти',
    },
  },
  formatRegulars: (count, max) => `${count} из ${max}`,
  formatVisits: (visits) => `посещений: ${visits}`,
  formatTrust: (trust, max) => `Привязанность: ${trust} из ${max}`,
  reviews: {
    title: 'Отзывы',
    none: 'Отзывов пока нет.',
    lines: reviews,
  },
  formatRating: (rating) =>
    `Оценка заведения: ${rating.toFixed(1).replace('.', ',')} из 5`,
  debug: {
    title: 'Дебаг',
    note: 'Деньги и уровни здесь настоящие: заработанное за раунд уйдёт в престиж.',
    money: 'Деньги',
    bank: 'Мой счёт в банке',
    players: 'Засчитано от жителей',
    debt: 'Долг за таверну',
    ownerLevel: 'Уровень владельца',
    grant: 'Выдать комнаты этого уровня владельца',
    sell: 'Продать таверну, будто трактирщика давно нет',
    rooms: 'Уровни комнат',
    allRooms: 'Все комнаты',
    patrons: 'Гости (NPC)',
    patronsCount: 'В заведении',
    summon: 'Призвать',
    clearPatrons: 'Убрать всех',
    time: 'Время и сон',
    newDay: 'Начать новый день',
    evening: 'Вечер: постояльцы платят',
    night: 'Ночь: плата за смены',
    tired: 'Сделать меня уставшим',
    moodWorse: 'Настроение всех хуже',
    moodBetter: 'Настроение всех лучше',
    shiftRest: 'Открыть смены ещё раз за день',
    trouble: 'Неприятности: все гости сразу',
    troubleKinds: {
      drunk: 'Напоить',
      rowdy: 'Сделать буйными',
      thief: 'Сделать ворами',
      brawl: 'Начать потасовку',
    },
    handsTired: 'Работники без сил',
    handsRested: 'Работники полны сил',
  },
  stock: {
    title: 'Место закупки',
    capacity: 'Вмещает каждого вида',
    empty: 'Пока ничего не принесли.',
    price: 'Заплачено',
    funds: 'В кассе и на счёте вместе',
  },
  kegs: {
    title: 'Бочки и напитки',
    stored: 'Пустых бочек на складе',
    volume: 'Напитков в хранилище',
    custom: 'Других напитков',
    empty: 'В хранилище пока нет напитков.',
    store: 'Сдать бочку',
    takeEmpty: 'Взять пустую бочку',
    fill: 'Налить',
    other: 'другой',
    water: 'Вода',
    funds: 'В кассе и на счёте вместе',
    share: 'Вы платите',
  },
  formatFloor: (number) => `Этаж ${number}`,
  formatTiles: (tiles) => `клеток: ${tiles}`,
  formatRepair: (cost) => `Починить: ${cost}`,
  formatRepairHint: (book, account) =>
    `${book} из кассы, а если там не хватит, ${account} со счёта`,
  formatDamaged: (count) => `не в порядке: ${count}`,
  formatStains: (count) => `кровь: ${count}`,
  formatBodies: (count) => `тела: ${count}`,
  formatGone: (count) => `пропало: ${count}`,
  formatMisplaced: (count) => `не на месте: ${count}`,
  formatBroken: (count) => `сломано: ${count}`,
  formatStay: (hours, minutes) => `${hours} ч ${minutes} мин`,
  formatUpgrade: (cost) => `Улучшить за ${cost}`,
  formatBuy: (cost) => `Выкупить за ${cost}`,
  formatUnits: (amount) => `${amount} ед.`,
  formatDrinkCost: (cost) => `Выкупить за ${cost}`,
  formatShare: (share) => `${share}% цены`,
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
    robbed: 'обокрали прямо здесь',
    snatched: 'отобрали кружку',
    game: 'хорошо сыграли',
    indecency: 'непристойность на глазах',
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
    ready: 'Заполнить свободные места готовым',
    taskTitle: 'В меню есть свободные места',
    markup: 'Наценка',
    markupAll: 'Наценка на всё сразу',
    markupCheap: 'Гости довольны',
    markupFair: 'Обычная цена',
    markupDear: 'Гости недовольны',
  },
  formatMarkup: (value) => `${value}%`,
  formatMenuPlaces: (taken, places) => `${taken} из ${places}`,
  formatMenuTier: (tier) => `тир ${tier}`,
  formatTaskMenu: (departments) => departments.join(', '),
  shifts: {
    names: { bar: 'Бармен', waitress: 'Официантка', cook: 'Повар' },
    blocks: {
      locked: 'Все входы заперты: гости не войдут.',
      seats: 'Нет свободных мест.',
      closed: 'Таверна закрыта. Откройте её, и можно начинать.',
      zone: 'Эта часть таверны закрыта для гостей.',
    },
    start: 'Начать смену',
    stop: 'Закончить смену',
    stopConfirm: 'Закончить?',
    stopShort: 'Закончить без платы?',
    join: 'Выйти на смену',
    quit: 'Уйти со смены',
    quitConfirm: 'Уйти?',
    quitShort: 'Уйти без платы?',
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
    best: 'рекорд',
    record: 'лучшая смена',
    annexTitle: 'К таверне примыкает заведение для взрослых',
    annexAllowed: 'Гости могут заигрывать с вами на смене.',
    annexBarred: 'У вас выключено: «Tavern Advances» в настройках ERP.',
  },
  house: {
    open: 'Открыто',
    closed: 'Закрыто',
    openIt: 'Открыть таверну',
    closeIt: 'Закрыть таверну',
    closeConfirm: 'Закрыть?',
    doors: 'Куда пускать гостей',
    zones: {
      bar: 'Стойка',
      tables: 'Столы',
      terrace: 'Терраса',
      rooms: 'Комнаты',
    },
    zoneClosed: 'Сейчас гостей сюда не пускают',
    cash: 'Касса',
    put: 'Положить',
    take: 'Взять',
    takeAll: 'Взять всё',
  },
  formatTax: (percent) => `Налог на рассвете: ${percent}%`,
  formatPlayers: (sum, limit) => `Засчитано от жителей: ${sum} из ${limit}`,
  formatExperience: (percent) => `В опыт идёт ${percent}% заработка`,
  staff: {
    tabPeople: 'Люди',
    tabHands: 'Наёмные работники',
    tabApplicants: 'Ищут работу',
    ranks: ['', 'сотрудник', 'управляющий', 'совладелец', 'владелец'],
    away: 'не в игре',
    dismissed: 'уволен',
    wage: 'За смену',
    recruit: 'Предложить работу тому, кто рядом',
    lookAround: 'Осмотреться',
    recruitNone: 'Рядом никого.',
    promote: 'Сделать совладельцем',
    demote: 'Больше не совладелец',
    dismiss: 'Уволить',
    recall: 'Взять обратно',
    sure: 'Точно?',
    copyHandbook: 'Сделать копию книги трактирщика',
    copiedToday: 'Сегодня копию уже сделали',
    handsNone: 'Пока никого.',
    applicantsNone: 'Сегодня работу никто не ищет.',
    roles: {
      barman: 'Бармен',
      cook: 'Повар',
      waitress: 'Официантка',
      bard: 'Бард',
      bouncer: 'Вышибала',
    },
    grades: ['Новичок', 'Опытный', 'Мастер'],
    tempers: {
      cheerful: 'весёлый',
      calm: 'спокойный',
      gruff: 'ворчливый',
      flirty: 'игривый',
    },
    formatTemper: (temper) => `${temper} нрав`,
    looks: {
      human: 'Человек',
      human_female: 'Человек, женщина',
      half_elf: 'Полуэльф',
      half_elf_female: 'Полуэльфийка',
      dwarf: 'Дварф',
      half_orc: 'Полуорк',
      half_orc_female: 'Полуорчиха',
      tiefling_female: 'Тифлинг, женщина',
      beastkin_female: 'Полузверь, женщина',
      rakshari: 'Ракшари',
      elf_female: 'Эльфийка',
    },
    states: {
      away: 'не на работе',
      rest: 'отдыхает',
      post: 'на месте',
      work: 'занят',
      serve: 'подаёт заказ',
      clean: 'прибирает',
      cook: 'готовит',
      answer: 'идёт на зов',
      perform: 'играет',
      patrol: 'обходит зал',
      show_out: 'выпроваживает',
      chase: 'гонится',
    },
    energy: 'Силы',
    take: 'Взять',
    work: 'На работу',
    leave: 'Отпустить',
    edit: 'Изменить',
    create: 'Вписать своего',
    post: 'Где работает',
    bed: 'Где спит',
    route: 'Обход',
    usual: 'сам выбирает',
    chosen: 'место указано',
    here: 'Здесь',
    reset: 'Пусть выбирает сам',
    song: 'Играет',
    songAny: 'Что захочет',
    queue: 'Очередь повара',
    queueNone: 'Пусто',
    queueAdd: 'Приготовить',
    queuePick: 'Блюдо на запас',
    queueClear: 'Убрать всё, что ещё не начато',
    queueGuest: 'для гостя',
    name: 'Имя',
    look: 'Облик',
    temper: 'Нрав',
    grade: 'Мастерство',
    role: 'Кем работает',
    about: 'Что видно при осмотре',
    portrait: 'Портрет',
    portraitHint: 'Ссылка на картинку, как у персонажа',
    save: 'Записать',
    cancel: 'Отмена',
  },
  formatWage: (wage) => `${wage} в день`,
  formatShifts: (shifts, paid, owed) =>
    [
      shifts ? `Засчитано смен: ${shifts}` : 'Засчитанных смен пока нет',
      paid && `получено ${paid}`,
      owed && `к выплате ${owed}`,
    ]
      .filter(Boolean)
      .join(', '),
  formatDebt: (days) =>
    days > 1 ? `Не заплачено за дней: ${days}` : 'Вчера не заплатили',
  formatRoute: (points, max) =>
    points ? `точек: ${points} из ${max}` : 'стоит на месте',
  formatCustomer: (name) => `для ${name}`,
  commissions: {
    town: 'Просит город',
    townNone: 'На сегодня просьб больше нет.',
    people: 'Просят соседи',
    peopleNone: 'Пока никто ничего не заказал.',
    sent: 'Отправлено',
    sentNone: 'Ещё ничего не отправляли.',
    give: 'Сдать',
    ready: 'Готово, ждёт хозяина',
  },
  formatReward: (reward) => `+${reward}`,
  formatAmount: (amount, drink) => (drink ? `${amount} ед.` : `${amount} шт.`),
  formatGiven: (given, amount) => `${given} из ${amount}`,
  sale: {
    title: 'Меню',
    order: 'Заказать',
    cooked: 'Повар приготовит',
    none: 'нет',
    empty: 'Меню ещё не составили.',
  },
  formatSeller: (name, role) => `${name}, ${role.toLowerCase()}`,
  tryst: {
    title: 'Наедине',
    you: 'Вы',
    leave: 'Уйти',
    left: (seconds) => `Осталось ${seconds} с`,
    steps: {
      whisper: 'Шептать',
      kiss: 'Целовать',
      caress: 'Ласкать',
      embrace: 'Обнимать',
      tease: 'Дразнить',
      yield: 'Отдаться',
    },
  },
  host: {
    title: 'Престиж таверны',
    warning:
      'Опасно: каждая правка сразу пишется в сохранение игрока и не отменяется. Все правки уходят в лог хостов.',
    players: 'Игроки раунда',
    search: 'Поиск',
    refresh: 'Обновить',
    offline: 'Вышел из игры',
    level: 'Уровень владельца',
    earned: 'Заработано всего',
    save: 'Сохранить',
    round: 'За этот раунд',
    grades: 'Сохранённые улучшения',
  },
  formatSpan: (minutes, seconds) =>
    [minutes && `${minutes} мин`, seconds && `${seconds} с`]
      .filter(Boolean)
      .join(' '),
  shiftRules: {
    length: 'Длится',
    crowd: 'Гостей сразу',
    wait: 'Ждут',
    urgent: 'Спешащие ждут',
    best: 'Рекорд',
  },
  formatShiftRest: (clock) => `До рассвета ${clock}`,
  formatShiftMenu: (departments) =>
    `Сначала заполните меню: ${departments.join(' и ').toLowerCase()}.`,
  formatShiftResults: (results) =>
    [
      `Подано ${results.served} из ${results.served + results.missed}`,
      `выручка ${results.earned}`,
      results.tips ? `чаевые ${results.tips}` : '',
    ]
      .filter(Boolean)
      .join(', '),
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
  formatDayLeft: (next, clock) => `${next} через ${clock}`,
  kpi: {
    book: 'В кассе',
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
    quiet: 'Срочных дел нет.',
    locked: 'Все входные двери заперты',
    call: 'Позвать',
    open: 'Открыть',
    closed: 'Таверна закрыта',
  },
  formatTaskWait: (guest, dish) => `${guest} ждёт: ${dish}`,
  formatTaskNote: (guest) => `${guest} несёт записку к стойке`,
  formatTaskMood: (guest, mood) => `${guest}: ${mood.toLowerCase()} настроение`,
  formatTaskTrouble: (guest, trouble) => `${guest} ${trouble}`,
  formatTaskCalls: (left) => `Можно позвать гостей: ещё ${left}`,
  formatTaskUpgrade: (room, level) =>
    `«${room}» можно улучшить: ${levelNames[level].toLowerCase()}`,
  formatTaskUpgradeCost: (cost, funds) =>
    `Стоит ${cost}, в кассе и на счёте ${funds}`,
  formatTaskDebt: (name) => `${name}: жалованье не заплачено`,
  formatLeft: (clock) => `осталось ${clock}`,
  chronicle: {
    title: 'Летопись',
    empty: 'Пока ничего не случилось.',
    more: 'Вся',
    less: 'Свернуть',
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
      case 'guest_snatched':
        return `${guest}: у гостя отобрали недопитое`;
      case 'guest_scared':
        return `${guest}: гостя спугнул крадущийся, гость ушёл`;
      case 'guest_upset':
        return entry.spilled
          ? `${guest}: рядом с гостем разлили напиток`
          : `${guest}: рядом с гостем швырнули посуду`;
      case 'shift_done':
        return [
          `Смена «${guest}»: подано ${entry.count}`,
          `упущено ${entry.missed}`,
          `+${entry.paid}`,
          entry.tip ? `чаевые ${entry.tip}` : '',
        ]
          .filter(Boolean)
          .join(', ');
      case 'rent':
        return `Постояльцы заплатили за ночь: +${entry.paid}`;
      case 'night':
        return `Ночлег в «${room}»: +${entry.paid}`;
      case 'upgrade':
        return `«${room}»: ${levelNames[entry.level || 0].toLowerCase()}`;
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
      case 'opened':
        return `Таверна открыта (${entry.who})`;
      case 'closed':
        return `Таверна закрыта (${entry.who})`;
      case 'tax':
        return `Налог городу, ${entry.count}%: −${entry.paid}`;
      case 'withdrawn':
        return `Взято из кассы: −${entry.paid} (${entry.who})`;
      case 'deposited':
        return `Положено в кассу: +${entry.paid} (${entry.who})`;
      case 'hired':
        return `В таверне новый работник: ${entry.who}`;
      case 'fired':
        return `Больше не работает в таверне: ${entry.who}`;
      case 'promoted':
        return `Новый совладелец: ${entry.who}`;
      case 'demoted':
        return `Уже не совладелец: ${entry.who}`;
      case 'tavern_sold':
        return `Таверна продана${entry.paid ? ` за ${entry.paid}` : ''}${entry.who ? `, прежний трактирщик: ${entry.who}` : ''}`;
      case 'tavern_taken':
        return `Новый трактирщик: ${entry.who}${entry.paid ? `, долг за таверну ${entry.paid}` : ''}`;
      case 'wages':
        return `Жалованье за смены: −${entry.paid}`;
      case 'hand_on':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) выходит на работу: −${entry.paid}`;
      case 'hand_off':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) уходит отдыхать`;
      case 'hand_quit':
        return `${entry.who} (${locale.staff.roles[entry.role || '']}) бросает работу: денег не платят`;
      case 'hand_wages':
        return `Жалованье наёмным: −${entry.paid}`;
      case 'sold':
        return `Продано: ${entry.dish}, +${entry.paid}`;
      case 'commission_asked':
        return `${entry.who} заказывает: ${entry.dish}, задаток ${entry.paid}`;
      case 'commission_done':
        return entry.who
          ? `Заказ готов (${entry.who}): ${entry.dish}, +${entry.paid}`
          : `Отправлено городу: ${entry.dish}, +${entry.paid}`;
      case 'commission_failed':
        return `Не успели приготовить: ${entry.dish}`;
      case 'tipped':
        return `${entry.who} даёт чаевые за заказ «${entry.dish}»: ${entry.paid}`;
      case 'forged':
        return 'Страницы летописи перепутаны: кто-то копался в книге';
      case 'pickpocket':
        return entry.who
          ? `В зале поймали карманника: ${entry.who}`
          : 'В зале видели карманника, но не разглядели';
      case 'guest_robbed':
        return `${guest}: гостя обокрали, платить нечем`;
      case 'hand_harassed':
        return `${entry.hand}: ${entry.who} не даёт проходу`;
      case 'indecency':
        return `Непристойность на людях: ${entry.who} и ${entry.hand}`;
      case 'regular_new':
        return `${entry.who}: теперь постоянный гость`;
      case 'regular_came':
        return `Снова пришёл постоянный гость: ${entry.who}`;
      case 'regular_gift':
        return `${entry.who}: мешок продуктов в подарок таверне`;
      case 'regular_lost':
        return `${entry.who}: этот постоянный гость больше не придёт`;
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
  formatLodgingTaken: (taken, cap) => `занято NPC: ${taken} из ${cap}`,
  perks: {
    title: 'Что даёт уровень владельца',
    now: 'сейчас',
    next: 'далее',
    threshold: 'Нужно заработать всего',
    playerLimit: 'Засчитывают от жителей',
    playerAny: 'без предела',
    rentShare: 'Плата NPC за ночь',
    eviction: 'Отсутствующего жильца выселяют через',
    evictionNever: 'никогда',
    menuPlaces: 'Мест в разделе меню',
    whim: 'Просят то, чего нет в меню',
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
