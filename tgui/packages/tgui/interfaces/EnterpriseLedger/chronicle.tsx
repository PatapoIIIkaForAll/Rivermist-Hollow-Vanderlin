import { classes } from 'tgui-core/react';

import { pickName } from './names';
import { Empty, getGroupLabel, type Tone } from './parts';
import type { ChronicleEntry, ChronicleKind, Locale, RoomInfo } from './types';

const CHRONICLE_TONES: Record<ChronicleKind, Tone> = {
  order_served: 'good',
  order_failed: 'bad',
  guest_came: 'info',
  guest_fed_up: 'warn',
  guest_offended: 'warn',
  guest_killed: 'bad',
  guest_scared: 'warn',
  guest_upset: 'warn',
  shift_done: 'plum',
  brawl: 'bad',
  theft: 'bad',
  theft_stopped: 'good',
  rent: 'gold',
  night: 'gold',
  upgrade: 'plum',
  repair: 'info',
  damage: 'bad',
  opened: 'good',
  closed: 'dim',
  tax: 'warn',
  withdrawn: 'warn',
  hired: 'info',
  fired: 'dim',
  promoted: 'gold',
  demoted: 'dim',
  wages: 'warn',
  hand_on: 'info',
  hand_off: 'dim',
  hand_quit: 'bad',
  hand_wages: 'warn',
  sold: 'good',
  commission_asked: 'info',
  commission_done: 'plum',
  commission_failed: 'bad',
  forged: 'bad',
  pickpocket: 'bad',
  guest_robbed: 'bad',
};

type ChronicleProps = {
  locale: Locale;
  enterprise: string;
  entries: ChronicleEntry[];
  rooms: RoomInfo[];
};

export const Chronicle = (props: ChronicleProps) => {
  const { locale, enterprise, entries, rooms } = props;
  if (!entries.length) {
    return <Empty icon="feather-pointed">{locale.chronicle.empty}</Empty>;
  }
  return (
    <div className="RmhTavern__events">
      {entries.map((entry) => {
        const guest = entry.shift
          ? locale.shifts.names[entry.shift] || entry.shift
          : entry.guest
            ? locale.guestKinds[entry.guest] || entry.guest
            : '';
        const room = getGroupLabel(
          locale,
          enterprise,
          rooms,
          entry.room,
          entry.room_name || '',
          entry.purpose,
          !!entry.grouped,
        );
        return (
          <div
            key={entry.id}
            className={classes([
              'RmhTavern__event',
              !!entry.smudged && 'RmhTavern__event--smudged',
            ])}
          >
            <span className="RmhTavern__eventTime">{entry.time}</span>
            <span
              className={`RmhTavern__eventDot RmhTavern__eventDot--${CHRONICLE_TONES[entry.kind] || 'dim'}`}
            />
            <span className="RmhTavern__eventText">
              {locale.formatChronicle(
                { ...entry, dish: pickName(locale, entry.dish, entry.dish_ru) },
                guest,
                room,
              )}
            </span>
          </div>
        );
      })}
    </div>
  );
};
