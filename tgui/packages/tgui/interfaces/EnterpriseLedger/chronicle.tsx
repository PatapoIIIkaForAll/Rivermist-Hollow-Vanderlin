import { Tooltip } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useTranslation } from './ItemName';
import { capitalize } from './names';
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
  deposited: 'good',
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
  tipped: 'gold',
  forged: 'bad',
  pickpocket: 'bad',
  guest_robbed: 'bad',
  guest_snatched: 'warn',
  hand_harassed: 'warn',
  indecency: 'bad',
  regular_new: 'plum',
  regular_came: 'info',
  regular_gift: 'good',
  regular_lost: 'warn',
  tavern_sold: 'gold',
  tavern_taken: 'plum',
};

type ChronicleProps = {
  locale: Locale;
  enterprise: string;
  entries: ChronicleEntry[];
  rooms: RoomInfo[];
};

export const Chronicle = (props: ChronicleProps) => {
  const { locale, enterprise, entries, rooms } = props;
  const translate = useTranslation();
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
        const translation = translate(entry.dish, entry.dish_ru);
        const text = (
          <span className="RmhTavern__eventText">
            {locale.formatChronicle(
              { ...entry, dish: capitalize(entry.dish || '') },
              guest,
              room,
            )}
          </span>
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
            {translation ? (
              <Tooltip content={translation}>{text}</Tooltip>
            ) : (
              text
            )}
          </div>
        );
      })}
    </div>
  );
};
