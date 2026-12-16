import guide from './guide.ru';
import type { Locale } from './types';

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
  levelNames: ['Без отделки', 'Дерево', 'Железо и бронза', 'Серебро', 'Золото'],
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
    bookBalance: 'В кассе',
    bookHint: 'Монеты вносят в кассу, положив их на книгу.',
    earnedRound: 'Заработано за раунд',
    earnedToday: 'Заработано за день',
  },
  prestige: {
    title: 'Престиж',
    level: 'Уровень владельца',
    earned: 'Заработано всего',
    next: 'Следующий уровень при',
    nextNone: 'Достигнут высший уровень',
    roundNote: 'Заработок этого раунда засчитают, когда раунд закончится.',
    gradesTitle: 'Сохранённые улучшения',
    gradesHint:
      'Первое купленное улучшение каждого уровня остаётся с вами. В следующем раунде его можно один раз поставить в любую комнату бесплатно.',
    gradeLocked: 'Откроется с этим уровнем владельца',
    gradeEmpty: 'Ещё не куплено',
    gradeReady: 'Можно поставить',
    gradeSpent: 'Уже поставлено в этом раунде',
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
    effectNone: 'Ничего не даёт',
    rent: 'Ночь стоит',
    rentNone: 'Бесплатно',
    seatings: 'Столов со стульями',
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
    upgradeItems: 'Что обновится',
    upgradeItemsNone: 'Обстановка в этой комнате не изменится.',
    upgradeMaxLevel: 'Лучше эту комнату уже не сделать.',
    upgradeBlocked: 'Сначала верните вещи на место или почините комнату.',
    upgradeNotForSale:
      'Первый уровень не купить: он откроется с первым уровнем владельца.',
    upgradeFunds: 'В кассе и на счёте вместе',
    prestigeGrade: 'Поставить сохранённое',
    prestigeGradeHint:
      'Бесплатно: уйдёт улучшение этого уровня, сохранённое раньше.',
  },
  guests: {
    title: 'Гости',
    hint: 'Один гость приходит сам каждое утро в 8. Ещё двоих за день может позвать управляющий.',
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
    note: 'Деньги и уровни здесь настоящие: заработанное за раунд уйдёт в престиж.',
    money: 'Деньги',
    bank: 'Мой счёт в банке',
    ownerLevel: 'Уровень владельца',
    grant: 'Выдать комнаты этого уровня владельца',
    rooms: 'Уровни комнат',
    allRooms: 'Все комнаты',
    patrons: 'Гости (NPC)',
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
    handsTired: 'Работники без сил',
    handsRested: 'Работники полны сил',
  },
  stock: {
    title: 'Место закупки',
    hint: 'Принесите сюда еду, и за неё сразу заплатят. Управляющий может выкупить её для кухни.',
    capacity: 'Вмещает каждого вида',
    empty: 'Пока ничего не принесли.',
    price: 'Заплачено',
    buy: 'Выкупить',
    funds: 'В кассе и на счёте вместе',
  },
  kegs: {
    title: 'Бочки и напитки',
    hint: 'Слейте сюда бутылку или кружку. Бочку подтащите и нажмите «Сдать бочку». За алкоголь платит город, за воду не платят. Персонал выкупает напитки дешевле, а воду берёт кто угодно. Наливают в бочку рядом с вами или в пустую со склада.',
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
    funds: 'В кассе и на счёте вместе',
    share: 'Вы платите',
  },
  formatPremises: (floors, basements, tiles) =>
    `Этажей: ${floors}, подвальных уровней: ${basements}, клеток: ${tiles}`,
  formatFloor: (number) => `Этаж ${number}`,
  formatTiles: (tiles) => `клеток: ${tiles}`,
  formatBeds: (beds) => `кроватей: ${beds}`,
  formatRepair: (cost) => `Починить: ${cost}`,
  formatRepairHint: (book, account) =>
    `${book} из кассы, а если там не хватит, ${account} со счёта`,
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
    robbed: 'обокрали прямо здесь',
    game: 'хорошо сыграли',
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
      closed: 'Таверна закрыта. Откройте её, и можно начинать.',
      zone: 'Эта часть таверны закрыта для гостей.',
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
  house: {
    open: 'Открыто',
    closed: 'Закрыто',
    openIt: 'Открыть таверну',
    closeIt:
      'Закрыть таверну: новые гости не придут, а те, кто есть, разойдутся',
    closeConfirm: 'Закрыть?',
    doors: 'Куда пускать гостей',
    doorsHint: 'Закрытую часть таверны гости обходят стороной.',
    zones: {
      bar: 'Стойка',
      tables: 'Столы',
      terrace: 'Терраса',
      rooms: 'Комнаты',
    },
    zoneClosed: 'Сейчас гостей сюда не пускают',
    cash: 'Касса',
    cashHint: 'Чтобы внести монеты, положите их на книгу.',
    take: 'Взять',
    takeAll: 'Взять всё',
  },
  formatTax: (percent) =>
    `На рассвете город берёт налог: ${percent}% дневной выручки. Чем богаче комнаты, тем он выше.`,
  staff: {
    tabPeople: 'Люди',
    tabHands: 'Наёмные работники',
    tabApplicants: 'Ищут работу',
    ranks: ['', 'сотрудник', 'управляющий', 'совладелец', 'владелец'],
    away: 'не в игре',
    dismissed: 'уволен',
    wage: 'За смену',
    peopleHint:
      'Жалованье приходит на счёт в конце смены, если в кассе есть деньги.',
    recruit: 'Предложить работу тому, кто рядом',
    lookAround: 'Осмотреться',
    recruitNone: 'Рядом никого. Позовите человека к книге.',
    promote: 'Сделать совладельцем',
    demote: 'Больше не совладелец',
    dismiss: 'Уволить',
    recall: 'Взять обратно',
    sure: 'Точно?',
    handsHint:
      'За день платят вперёд, потом каждое утро. Два дня без денег, и работник уйдёт.',
    handsNone: 'Пока никого. Посмотрите, кто ищет работу, или впишите своего.',
    applicantsHint:
      'Каждое утро приходят новые люди. Взять можно сколько угодно, платят только тем, кто вышел на работу.',
    applicantsNone: 'Сегодня работу никто не ищет.',
    roles: {
      barman: 'Бармен',
      cook: 'Повар',
      waitress: 'Официантка',
      bard: 'Бард',
      bouncer: 'Вышибала',
    },
    rolesAbout: {
      barman: 'наливает гостям у стойки и продаёт всем, кто подойдёт',
      cook: 'готовит заказанное, продукты покупает из кассы',
      waitress: 'разносит заказы, прибирает зал, подходит на зов',
      bard: 'играет в зале, и у всех поднимается настроение',
      bouncer: 'выставляет буянов и ловит воров',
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
    queueNone: 'Пусто. Заказы гостей попадают сюда сами.',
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
    ownerOnly: 'Нанимает и увольняет владелец.',
  },
  formatWage: (wage) => `${wage} в день`,
  formatShifts: (shifts, paid) =>
    shifts ? `Смен: ${shifts}, заработано ${paid}` : 'Смен пока не было',
  formatDebt: (days) =>
    days > 1 ? `Не заплачено за дней: ${days}` : 'Вчера не заплатили',
  formatRoute: (points, max) =>
    points ? `точек: ${points} из ${max}` : 'стоит на месте',
  formatCustomer: (name) => `для ${name}`,
  commissions: {
    town: 'Просит город',
    townHint:
      'Каждое утро приходят новые просьбы. Продукты с рынка не подойдут: нужно приготовить самим. Часть награды идёт в кассу, часть тому, кто сдал.',
    townNone: 'На сегодня просьб больше нет.',
    people: 'Просят соседи',
    peopleHint: 'Заказать может любой, у доски таверны. Платят вперёд.',
    peopleNone: 'Пока никто ничего не заказал.',
    sent: 'Отправлено',
    sentHint: 'С каждой отправки город получает пошлину.',
    sentNone: 'Ещё ничего не отправляли.',
    give: 'Сдать',
    giveHint:
      'Отдать то, что у вас в руках: блюдо, поднос или посуду с напитком',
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
    staff: 'Кто здесь работает и сколько ему платят.',
    commissions: 'Что приготовить для города и для соседей.',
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
    lockedMorning: 'Утренний гость не сможет войти.',
    lockedLater: 'Новые гости не войдут.',
    damagedHint:
      'Комната в беспорядке: ни улучшить её, ни получить от неё пользу.',
    call: 'Позвать',
    open: 'Открыть',
    closed: 'Таверна закрыта',
    closedHint: 'Новые гости не приходят.',
    debtHint: 'Ещё день без денег, и работник уйдёт.',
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
    `Стоит ${cost}, в кассе и на счёте ${funds}`,
  formatTaskReady: (name) => `Готово к отправке: ${name}`,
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
      case 'opened':
        return `Таверна открыта (${entry.who})`;
      case 'closed':
        return `Таверна закрыта (${entry.who})`;
      case 'tax':
        return `Налог городу, ${entry.count}%: −${entry.paid}`;
      case 'withdrawn':
        return `Взято из кассы: −${entry.paid} (${entry.who})`;
      case 'hired':
        return `В таверне новый работник: ${entry.who}`;
      case 'fired':
        return `Больше не работает в таверне: ${entry.who}`;
      case 'promoted':
        return `Новый совладелец: ${entry.who}`;
      case 'demoted':
        return `Уже не совладелец: ${entry.who}`;
      case 'wages':
        return `Жалованье за смену: −${entry.paid}`;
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
      case 'forged':
        return 'Страницы летописи перепутаны: кто-то копался в книге';
      case 'pickpocket':
        return entry.who
          ? `В зале поймали карманника: ${entry.who}`
          : 'В зале видели карманника, но не разглядели';
      case 'guest_robbed':
        return `${guest}: гостя обокрали, платить нечем`;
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
      'Слава складывается из уровня владельца, лучшего зала и лучшей комнаты. Чем она выше, тем богаче гости.',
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
    hint: 'Уровень растёт от всего, что таверна заработала за все ваши раунды.',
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
