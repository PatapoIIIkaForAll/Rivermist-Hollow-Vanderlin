import { getUnsetDepartments } from './menu';
import { capitalize } from './names';
import { getMoodLook, type Tone } from './parts';
import { getPurposeLabel } from './purposes';
import type { Data, GuestInfo, GuestOrder, Locale, RoomInfo } from './types';

const URGENT_ORDER = 3 * 60 * 10;
const URGENT_SHARE = 1 / 3;
const GOLD_LEVEL = 4;
const NAMED_PURPOSE = 'guest_room';
const UPGRADE_TIPS = 2;

export type TaskItem = {
  id: string;
  tone: Tone;
  icon: string;
  title: string;
  name?: string | null;
  translated?: string | null;
  detail?: string;
  left?: number | null;
  page?: string;
  room?: number;
  roomPage?: 'info' | 'upgrade';
  call?: boolean;
};

export type RoomGroup = {
  id: number;
  label: string;
  level: number;
  beds: number;
  damaged: number;
  stains: number;
  bodies: number;
  rooms: RoomInfo[];
};

const TONE_RANK: Record<Tone, number> = {
  bad: 0,
  warn: 1,
  good: 2,
  gold: 2,
  info: 3,
  plum: 3,
  dim: 4,
};

export const getRoomGroups = (locale: Locale, data: Data) => {
  const damaged = data.damaged || {};
  const soiled = data.soiled || {};
  const groups: Record<number, RoomGroup> = {};
  const order: number[] = [];
  for (const room of data.rooms || []) {
    let group = groups[room.group];
    if (!group) {
      group = {
        id: room.group,
        label: room.name,
        level: room.level,
        beds: 0,
        damaged: 0,
        stains: 0,
        bodies: 0,
        rooms: [],
      };
      groups[room.group] = group;
      order.push(room.group);
    }
    group.rooms.push(room);
    const [stains, bodies] = soiled[room.id] || [0, 0];
    group.beds += room.beds;
    group.damaged += damaged[room.id] || 0;
    group.stains += stains;
    group.bodies += bodies;
    group.level = Math.max(group.level, room.level);
  }
  return order.map((id) => {
    const group = groups[id];
    const [{ purpose }] = group.rooms;
    if (group.rooms.length > 1 || (purpose && purpose !== NAMED_PURPOSE)) {
      group.label = getPurposeLabel(locale, data.name, purpose);
    }
    return group;
  });
};

export const isSpoiled = (group: RoomGroup) =>
  !!(group.damaged || group.stains || group.bodies);

export const isWaiting = (guest: GuestInfo) =>
  guest.goal !== 'leave' &&
  !!guest.order &&
  (guest.order.state === 'wait' || guest.order.state === 'note');

export const isUrgent = (order: GuestOrder) =>
  !!order.urgent ||
  (order.time_left !== null &&
    order.time_left <
      Math.min(URGENT_ORDER, (order.wait ?? Infinity) * URGENT_SHARE));

export const getTasks = (locale: Locale, data: Data) => {
  const tasks: TaskItem[] = [];
  const guests = data.guests;
  const owner = !!data.prestige;

  for (const guest of guests?.present || []) {
    const order = guest.order;
    if (guest.goal === 'leave' && !guest.trouble) {
      continue;
    }
    if (order?.state === 'wait') {
      tasks.push({
        id: `wait-${guest.id}`,
        tone: isUrgent(order) ? 'bad' : 'warn',
        icon: order.dish ? 'utensils' : 'beer-mug-empty',
        title: locale.formatTaskWait(
          guest.name,
          capitalize(order.dish || order.drink || ''),
        ),
        name: order.dish || order.drink,
        translated: order.dish ? order.dish_ru : order.drink_ru,
        detail:
          guest.goal === 'bar' ? locale.board.atBar : guest.place || undefined,
        left: order.time_left,
        page: 'guests',
      });
    } else if (order?.state === 'note') {
      tasks.push({
        id: `note-${guest.id}`,
        tone: 'info',
        icon: 'scroll',
        title: locale.formatTaskNote(guest.name),
        page: 'guests',
      });
    }
    if (guest.trouble) {
      tasks.push({
        id: `trouble-${guest.id}`,
        tone: guest.trouble === 'rowdy' ? 'warn' : 'bad',
        icon: 'hand-fist',
        title: locale.formatTaskTrouble(
          guest.name,
          locale.troubleTasks[guest.trouble],
        ),
        detail: guest.place || undefined,
        page: 'guests',
      });
    } else if (guest.mood !== null && guest.mood < 0) {
      const look = getMoodLook(locale, guest);
      tasks.push({
        id: `mood-${guest.id}`,
        tone: look.tone,
        icon: look.icon,
        title: locale.formatTaskMood(guest.name, look.name),
        detail: look.cause,
        page: 'guests',
      });
    }
  }

  const groups = getRoomGroups(locale, data);
  for (const group of groups) {
    if (!isSpoiled(group)) {
      continue;
    }
    tasks.push({
      id: `damage-${group.id}`,
      tone: 'bad',
      icon: group.damaged ? 'house-crack' : 'droplet',
      title: group.label,
      detail: [
        group.damaged && locale.formatDamaged(group.damaged),
        group.stains && locale.formatStains(group.stains),
        group.bodies && locale.formatBodies(group.bodies),
      ]
        .filter(Boolean)
        .join(', '),
      room: owner ? group.id : undefined,
      roomPage: 'info',
    });
  }

  if (data.house && !data.house.open) {
    tasks.push({
      id: 'closed',
      tone: 'info',
      icon: 'door-closed',
      title: locale.tasks.closed,
    });
  } else if (guests && !guests.open) {
    tasks.push({
      id: 'locked',
      tone: guests.morning_due ? 'bad' : 'warn',
      icon: 'door-closed',
      title: locale.tasks.locked,
    });
  }

  for (const hand of data.hands || []) {
    if (hand.debt) {
      tasks.push({
        id: `debt-${hand.id}`,
        tone: 'bad',
        icon: 'coins',
        title: locale.formatTaskDebt(hand.name),
        page: 'staff',
      });
    }
  }

  const unset = getUnsetDepartments(data.menu_items || [], data.menu);
  if (unset.length) {
    tasks.push({
      id: 'menu',
      tone: 'info',
      icon: 'utensils',
      title: locale.menu.taskTitle,
      detail: locale.formatTaskMenu(
        unset.map((department) => locale.menu.departments[department]),
      ),
      page: 'menu',
    });
  }

  if (
    guests?.can_call &&
    guests.open &&
    data.house?.open &&
    guests.calls_left > 0
  ) {
    tasks.push({
      id: 'calls',
      tone: 'good',
      icon: 'bell',
      title: locale.formatTaskCalls(guests.calls_left),
      call: true,
    });
  }

  const funds = data.funds;
  if (owner && funds !== null && funds !== undefined) {
    const costs = data.upgrade_costs || [];
    const top = data.features?.includes('gold') ? GOLD_LEVEL : GOLD_LEVEL - 1;
    const tips = groups
      .filter((group) => !isSpoiled(group) && group.level < top)
      .map((group) => ({ group, cost: costs[group.level] || 0 }))
      .filter((tip) => tip.cost > 0 && tip.cost <= funds)
      .sort((a, b) => a.cost - b.cost)
      .slice(0, UPGRADE_TIPS);
    for (const tip of tips) {
      tasks.push({
        id: `upgrade-${tip.group.id}`,
        tone: 'gold',
        icon: 'arrow-up',
        title: locale.formatTaskUpgrade(tip.group.label, tip.group.level + 1),
        detail: locale.formatTaskUpgradeCost(tip.cost, funds),
        room: tip.group.id,
        roomPage: 'upgrade',
      });
    }
  }

  return tasks.sort((a, b) => {
    const rank = TONE_RANK[a.tone] - TONE_RANK[b.tone];
    if (rank) {
      return rank;
    }
    return (a.left ?? Infinity) - (b.left ?? Infinity);
  });
};

export const getBadges = (locale: Locale, data: Data) => {
  const tasks = getTasks(locale, data);
  const urgent = tasks.filter((task) => task.tone === 'bad').length;
  const pressing = tasks.filter(
    (task) => task.tone === 'bad' || task.tone === 'warn',
  ).length;
  const waiting = (data.guests?.present || []).filter(isWaiting).length;
  const damaged = getRoomGroups(locale, data).filter(isSpoiled).length;
  return {
    overview: { count: pressing, tone: (urgent ? 'bad' : 'warn') as Tone },
    guests: { count: waiting, tone: 'warn' as Tone },
    premises: { count: damaged, tone: 'bad' as Tone },
    shifts: {
      count: (data.shifts || []).filter((shift) => shift.active).length,
      tone: 'good' as Tone,
    },
    commissions: {
      count: (data.commissions || []).filter((entry) => !entry.ready).length,
      tone: 'info' as Tone,
    },
  };
};
