import type { ReactNode } from 'react';
import { Button, Icon, NoticeBox, Section } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { Zones } from '../house';
import { ItemName } from '../ItemName';
import {
  Avatar,
  Chip,
  Countdown,
  Empty,
  Kpi,
  Meter,
  Mood,
  TimerMeter,
} from '../parts';
import { Regulars, Reviews } from '../regulars';
import { isUrgent, isWaiting } from '../tasks';
import type {
  Data,
  GuestInfo,
  GuestKindWeight,
  GuestsData,
  Locale,
  LodgingData,
  PageProps,
} from '../types';

export const getGuestKind = (locale: Locale, guest: GuestInfo) =>
  locale.guestKinds[guest.kind] || guest.name;

const getOrderDoing = (locale: Locale, guest: GuestInfo): ReactNode => {
  const text = locale.orders;
  const order = guest.order;
  const staying = guest.stage === 'stay';
  if (!order) {
    return staying ? locale.guests.tableStay : locale.guests.tableWalk;
  }
  const morning = order.morning ? `, ${text.morning}` : '';
  if (order.state === 'note') {
    return text.note + morning;
  }
  if (order.state === 'meal') {
    return text.meal + morning;
  }
  if (!staying || order.time_left === null) {
    return (staying ? text.wait : text.walk) + morning;
  }
  return (
    <>
      {text.wait}
      {morning} ·{' '}
      <Countdown left={order.time_left} format={locale.formatLeft} />
    </>
  );
};

const getBarDoing = (locale: Locale, guest: GuestInfo): ReactNode => {
  const order = guest.order;
  if (!order) {
    return locale.guests.barStay;
  }
  if (order.state === 'meal') {
    return locale.orders.barMeal;
  }
  return (
    <>
      {locale.orders.barWait} ·{' '}
      <Countdown left={order.time_left} format={locale.formatLeft} />
    </>
  );
};

export const getDoing = (locale: Locale, guest: GuestInfo): ReactNode => {
  const text = locale.guests;
  const staying = guest.stage === 'stay';
  switch (guest.goal) {
    case 'leave':
      return text.leaving;
    case 'bar':
      return staying ? getBarDoing(locale, guest) : text.barWalk;
    case 'table':
      return staying ? text.tableStay : text.tableWalk;
    case 'order':
      return getOrderDoing(locale, guest);
    case 'room':
      return staying ? text.roomStay : text.roomWalk;
    default:
      return text.idle;
  }
};

export const GuestRow = (props: { locale: Locale; guest: GuestInfo }) => {
  const { locale, guest } = props;
  const place = guest.goal !== 'leave' && guest.place;

  return (
    <div className="RmhTavern__guest">
      <Avatar name={guest.name} />
      <div className="RmhTavern__guestText">
        <div className="RmhTavern__guestName">
          {guest.name}
          <span className="RmhTavern__guestStatus">
            {getGuestKind(locale, guest)}
          </span>
          {!!guest.regular && <Chip tone="gold">{locale.guests.regular}</Chip>}
          {!!guest.drunk && (
            <Chip tone="warn" icon="wine-bottle">
              {locale.drunkSteps[guest.drunk]}
            </Chip>
          )}
          {!!guest.trouble && (
            <Chip tone="bad" icon="hand-fist">
              {locale.troubles[guest.trouble]}
            </Chip>
          )}
        </div>
        <div className="RmhTavern__guestDoing">
          {getDoing(locale, guest)}
          {!!place && <> · {place}</>}
        </div>
      </div>
      <div className="RmhTavern__guestSide">
        <Mood locale={locale} guest={guest} />
      </div>
    </div>
  );
};

const getStateText = (locale: Locale, guest: GuestInfo) => {
  const order = guest.order;
  if (!order) {
    return '';
  }
  if (order.state === 'note') {
    return locale.board.carrying;
  }
  if (order.state === 'meal') {
    return order.dish ? locale.board.eating : locale.orders.barMeal;
  }
  return guest.stage === 'stay' ? locale.orders.wait : locale.board.walking;
};

const OrderCard = (props: { locale: Locale; guest: GuestInfo }) => {
  const { locale, guest } = props;
  const order = guest.order;
  if (!order) {
    return null;
  }
  const waiting = order.state === 'wait' && guest.stage === 'stay';
  const urgent = waiting && isUrgent(order);
  const place = guest.goal === 'bar' ? locale.board.atBar : guest.place;
  const amount = [
    locale.formatPortion(order.portion),
    order.wish ? locale.board.wish : '',
  ]
    .filter(Boolean)
    .join(' · ');

  return (
    <div
      className={classes([
        'RmhTavern__order',
        urgent && 'RmhTavern__order--urgent',
      ])}
    >
      <div className="RmhTavern__orderHead">
        <span className="RmhTavern__orderWho">
          <Mood locale={locale} guest={guest} compact />
          {guest.name}
        </span>
        <span className="RmhTavern__orderTags">
          {!!order.urgent && <Chip tone="bad">{locale.board.urgent}</Chip>}
          {!!place && <Chip tone="dim">{place}</Chip>}
        </span>
      </div>
      {!!order.dish && (
        <div className="RmhTavern__orderLine">
          <Icon name="drumstick-bite" />
          <span>
            <ItemName name={order.dish} translated={order.dish_ru} />
          </span>
        </div>
      )}
      {!!order.drink && (
        <div className="RmhTavern__orderLine">
          <Icon name="wine-glass" />
          <span>
            <ItemName name={order.drink} translated={order.drink_ru} /> ·{' '}
            {amount}
          </span>
        </div>
      )}
      {!!order.cutlery && (
        <div className="RmhTavern__orderLine">
          <Icon name="utensils" />
          <span>{locale.board.cutlery}</span>
        </div>
      )}
      <div className="RmhTavern__orderFoot">
        <span>{getStateText(locale, guest)}</span>
        {waiting && (
          <Countdown left={order.time_left} format={locale.formatLeft} />
        )}
      </div>
      {waiting && <TimerMeter left={order.time_left} total={order.wait} />}
    </div>
  );
};

const getCallBlock = (locale: Locale, guests: GuestsData) => {
  if (!guests.can_call) {
    return locale.guests.callStaff;
  }
  if (guests.calls_left <= 0) {
    return locale.guests.callNone;
  }
  if (!guests.open) {
    return locale.guests.callLocked;
  }
  return null;
};

const getMorning = (locale: Locale, guests: GuestsData) => {
  if (guests.morning_kind) {
    const kind = locale.guestKinds[guests.morning_kind] || guests.morning_kind;
    return {
      value: kind,
      sub: guests.morning_locked
        ? locale.guests.morningLocked
        : locale.guests.morningCame,
      tone: guests.morning_locked ? ('bad' as const) : ('good' as const),
    };
  }
  return {
    value: locale.dayParts.dawn,
    sub: guests.morning_due
      ? locale.guests.morningDue
      : locale.guests.morningNext,
    tone: undefined,
  };
};

const CallTile = (props: { locale: Locale; guests: GuestsData }) => {
  const { locale, guests } = props;
  const { act } = useBackend<Data>();
  const block = getCallBlock(locale, guests);
  return (
    <div className="RmhTavern__kpi RmhTavern__kpi--action">
      <div>
        <div className="RmhTavern__overline">{locale.kpi.call}</div>
        <div className="RmhTavern__kpiSub">
          {locale.formatCalls(guests.calls_left, guests.calls_max)}
        </div>
      </div>
      <Button
        className="RmhTavern__cta"
        fluid
        icon="bell"
        textAlign="center"
        disabled={!!block}
        tooltip={block}
        onClick={() => act('call_guest')}
      >
        {locale.guests.call}
      </Button>
    </div>
  );
};

const Lodging = (props: { locale: Locale; lodging: LodgingData }) => {
  const { locale, lodging } = props;
  const slots = Array.from({ length: lodging.rooms }, (_, room) => room + 1);
  return (
    <>
      <div className="RmhTavern__slots">
        {slots.map((slot) => (
          <span
            key={slot}
            className={classes([
              'RmhTavern__slot',
              slot <= lodging.cap && 'RmhTavern__slot--open',
              slot <= Math.min(lodging.cap, lodging.taken) &&
                'RmhTavern__slot--taken',
            ])}
          />
        ))}
      </div>
      <div>{locale.formatLodgingTaken(lodging.taken, lodging.cap)}</div>
    </>
  );
};

const Kinds = (props: { locale: Locale; guests: GuestsData }) => {
  const { locale, guests } = props;
  const kinds = [...guests.kinds].sort((a, b) => b.weight - a.weight);
  const heaviest = Math.max(1, ...kinds.map((entry) => entry.weight));
  const total = kinds.reduce((sum, entry) => sum + entry.weight, 0);
  const statuses = [...new Set(kinds.map((entry) => entry.status))].sort(
    (a, b) => a - b,
  );
  const numeral = (level: number) => locale.roman[level] || `${level}`;
  const getShare = (entry: GuestKindWeight) =>
    locale.formatPercent(Math.round((entry.weight * 100) / total));
  return (
    <>
      <div className="RmhTavern__renown">
        {locale.formatRenown(
          numeral(guests.renown),
          numeral(guests.renown_max),
        )}
        <Meter value={guests.renown} max={guests.renown_max} tone="gold" />
      </div>
      {statuses.map((status) => (
        <div key={status} className="RmhTavern__kindGroup">
          <div className="RmhTavern__overline">{locale.statuses[status]}</div>
          {kinds
            .filter((entry) => entry.status === status)
            .map((entry) => (
              <div key={entry.id} className="RmhTavern__kind">
                <span>{locale.guestKinds[entry.id] || entry.id}</span>
                <Meter value={entry.weight} max={heaviest} />
                <span className="RmhTavern__kindWeight">{getShare(entry)}</span>
              </div>
            ))}
        </div>
      ))}
    </>
  );
};

export const GuestsPage = (props: PageProps) => {
  const { locale } = props;
  const { data } = useBackend<Data>();
  const guests = data.guests;

  if (!guests) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const present = guests.present || [];
  const orders = present
    .filter((guest) => !!guest.order)
    .sort(
      (a, b) =>
        (a.order?.time_left ?? Infinity) - (b.order?.time_left ?? Infinity),
    );
  const waiting = present.filter(isWaiting);
  const nearest = waiting
    .map((guest) => guest.order?.time_left)
    .filter((left): left is number => left !== null && left !== undefined)
    .sort((a, b) => a - b)[0];
  const morning = getMorning(locale, guests);

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__kpis">
        <Kpi
          icon="users"
          label={locale.kpi.present}
          value={present.length}
          sub={
            guests.lodging
              ? locale.formatLodgingTaken(
                  guests.lodging.taken,
                  guests.lodging.cap,
                )
              : undefined
          }
        />
        <Kpi
          icon="utensils"
          label={locale.kpi.waiting}
          value={waiting.length}
          tone={waiting.length ? 'warn' : undefined}
          sub={
            nearest !== undefined ? (
              <Countdown left={nearest} format={locale.formatLeft} />
            ) : (
              locale.board.ordersNone
            )
          }
        />
        <Kpi
          icon="sun"
          label={locale.kpi.morning}
          value={morning.value}
          sub={morning.sub}
          tone={morning.tone}
        />
        <CallTile locale={locale} guests={guests} />
      </div>
      <div className="RmhTavern__cols">
        <Section title={locale.board.ordersTitle} data-guide="orders">
          {orders.length ? (
            <div className="RmhTavern__orders">
              {orders.map((guest) => (
                <OrderCard key={guest.id} locale={locale} guest={guest} />
              ))}
            </div>
          ) : (
            <Empty icon="utensils">{locale.board.ordersNone}</Empty>
          )}
        </Section>
        <Section title={locale.board.guestsTitle} data-guide="present">
          {present.length ? (
            present.map((guest) => (
              <GuestRow key={guest.id} locale={locale} guest={guest} />
            ))
          ) : (
            <Empty icon="chair">{locale.guests.presentNone}</Empty>
          )}
        </Section>
      </div>
      {(!!guests.regulars?.length || !!guests.reviews) && (
        <div className="RmhTavern__cols">
          {!!guests.regulars?.length && (
            <Section
              title={locale.regulars.title}
              data-guide="regulars"
              buttons={
                <span className="RmhTavern__hint">
                  {locale.formatRegulars(
                    guests.regulars.length,
                    guests.regulars_max,
                  )}
                </span>
              }
            >
              <Regulars locale={locale} regulars={guests.regulars} />
            </Section>
          )}
          {!!guests.reviews && (
            <Section title={locale.reviews.title} data-guide="reviews">
              <Reviews locale={locale} reviews={guests.reviews} />
            </Section>
          )}
        </div>
      )}
      <Zones locale={locale} />
      <div className="RmhTavern__cols">
        {!!guests.lodging && (
          <Section title={locale.board.lodgingTitle} data-guide="lodging">
            <Lodging locale={locale} lodging={guests.lodging} />
          </Section>
        )}
        {!!guests.kinds?.length && (
          <Section title={locale.board.kindsTitle} data-guide="kinds">
            <Kinds locale={locale} guests={guests} />
          </Section>
        )}
      </div>
    </div>
  );
};
