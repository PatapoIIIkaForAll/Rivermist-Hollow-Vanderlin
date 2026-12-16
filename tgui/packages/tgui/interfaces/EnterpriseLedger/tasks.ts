import { getUnsetDepartments } from './menu';
import { pickName } from './names';
import { getMoodLook, type Tone } from './parts';
import { getPurposeLabel } from './purposes';
import type { Data, GuestInfo, GuestOrder, Locale, RoomInfo } from './types';

const URGENT_ORDER = 3 * 60 * 10;
const URGENT_SHARE = 1 / 3;
const MAX_LEVEL = 4;
const UPGRADE_TIPS = 2;

export type TaskItem = {
  id: string;
  tone: Tone;
  icon: string;
  title: string;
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
  damaged: number;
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
  const groups: Record<number, RoomGroup> = {};
  const order: number[] = [];
  for (const room of data.rooms || []) {
    let group = groups[room.group];
    if (!group) {
      group = {
        id: room.group,
        label: room.name,
        level: room.level,
        damaged: 0,
        rooms: [],
      };
      groups[room.group] = group;
      order.push(room.group);
    }
    group.rooms.push(room);
    group.damaged += damaged[room.id] || 0;
    group.level = Math.max(group.level, room.level);
  }
  return order.map((id) => {
    const group = groups[id];
    if (group.rooms.length > 1) {
      group.label = getPurposeLabel(locale, data.name, group.rooms[0].purpose);
    }
    return group;
  });
};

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
    const kind = locale.guestKinds[guest.kind] || guest.name;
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
          kind,
          pickName(locale, order.dish, order.dish_ru) ||
            pickName(locale, order.drink, order.drink_ru),
        ),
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
        title: locale.formatTaskNote(kind),
        page: 'guests',
      });
    }
    if (guest.trouble) {
      tasks.push({
        id: `trouble-${guest.id}`,
        tone: guest.trouble === 'rowdy' ? 'warn' : 'bad',
        icon: 'hand-fist',
        title: locale.formatTaskTrouble(
          kind,
          locale.troubleTasks[guest.trouble],
        ),
        detail: locale.troubleHints[guest.trouble],
        page: 'guests',
      });
    } else if (guest.mood < 0) {
      const look = getMoodLook(locale, guest);
      tasks.push({
        id: `mood-${guest.id}`,
        tone: look.tone,
        icon: look.icon,
        title: locale.formatTaskMood(kind, look.name),
        detail: look.cause,
        page: 'guests',
      });
    }
  }

  const groups = getRoomGroups(locale, data);
  for (const group of groups) {
    if (!group.damaged) {
      continue;
    }
    tasks.push({
      id: `damage-${group.id}`,
      tone: 'bad',
      icon: 'house-crack',
      title: locale.formatTaskDamaged(group.label, group.damaged),
      detail: locale.tasks.damagedHint,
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
      detail: locale.tasks.closedHint,
    });
  } else if (guests && !guests.open) {
    tasks.push({
      id: 'locked',
      tone: guests.morning_due ? 'bad' : 'warn',
      icon: 'door-closed',
      title: locale.tasks.locked,
      detail: guests.morning_due
        ? locale.tasks.lockedMorning
        : locale.tasks.lockedLater,
    });
  }

  for (const hand of data.hands || []) {
    if (hand.debt) {
      tasks.push({
        id: `debt-${hand.id}`,
        tone: 'bad',
        icon: 'coins',
        title: locale.formatTaskDebt(hand.name),
        detail: locale.tasks.debtHint,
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
    const tips = groups
      .filter((group) => !group.damaged && group.level < MAX_LEVEL)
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
  const damaged = getRoomGroups(locale, data).filter(
    (group) => group.damaged,
  ).length;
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
