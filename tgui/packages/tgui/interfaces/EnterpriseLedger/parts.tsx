import { type ReactNode, useEffect, useMemo, useState } from 'react';
import { Box, Dropdown, Icon, RestrictedInput } from 'tgui-core/components';
import { clamp } from 'tgui-core/math';
import { classes } from 'tgui-core/react';

import { capitalize } from './names';
import { getPurposeLabel } from './purposes';
import type { GuestInfo, Locale, RoomInfo } from './types';

export type Tone = 'good' | 'warn' | 'bad' | 'info' | 'gold' | 'plum' | 'dim';

const DECISECONDS_IN_SECOND = 10;
const TICK = 1000;
const MAX_TIER = 4;
const LONG_VALUE = 12;

export const formatClock = (deciseconds: number) => {
  const total = Math.max(Math.ceil(deciseconds / DECISECONDS_IN_SECOND), 0);
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const seconds = total % 60;
  const pad = (value: number) => `${value}`.padStart(2, '0');
  return hours
    ? `${hours}:${pad(minutes)}:${pad(seconds)}`
    : `${minutes}:${pad(seconds)}`;
};

export const useRemaining = (left: number | null | undefined) => {
  const origin = useMemo(() => ({ left, at: Date.now() }), [left]);
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    if (left === null || left === undefined) {
      return;
    }
    const timer = setInterval(() => setNow(Date.now()), TICK);
    return () => clearInterval(timer);
  }, [left]);

  if (origin.left === null || origin.left === undefined) {
    return null;
  }
  const passed = Math.max(now - origin.at, 0) / (TICK / DECISECONDS_IN_SECOND);
  return Math.max(origin.left - passed, 0);
};

export const Countdown = (props: {
  left: number | null | undefined;
  format: (clock: string) => string;
}) => {
  const remaining = useRemaining(props.left);
  if (remaining === null) {
    return null;
  }
  return <>{props.format(formatClock(remaining))}</>;
};

export const Kpi = (props: {
  icon: string;
  label: ReactNode;
  value: ReactNode;
  sub?: ReactNode;
  tone?: Tone;
  children?: ReactNode;
}) => {
  const { icon, label, value, sub, tone, children } = props;
  return (
    <div
      className={classes(['RmhTavern__kpi', tone && `RmhTavern__kpi--${tone}`])}
    >
      <Icon name={icon} className="RmhTavern__kpiIcon" />
      <div className="RmhTavern__overline">{label}</div>
      <div
        className={classes([
          'RmhTavern__kpiValue',
          typeof value === 'string' &&
            value.length > LONG_VALUE &&
            'RmhTavern__kpiValue--long',
        ])}
      >
        {value}
      </div>
      {!!sub && <div className="RmhTavern__kpiSub">{sub}</div>}
      {children}
    </div>
  );
};

export const Chip = (props: {
  tone?: Tone;
  icon?: string;
  children: ReactNode;
}) => (
  <Box
    as="span"
    className={classes([
      'RmhTavern__chip',
      props.tone && `RmhTavern__chip--${props.tone}`,
    ])}
  >
    {!!props.icon && <Icon name={props.icon} mr={0.4} />}
    {props.children}
  </Box>
);

export const Tier = (props: { level: number; children: ReactNode }) => (
  <Box
    as="span"
    className={`RmhTavern__tier RmhTavern__tier--${Math.min(Math.max(props.level, 0), MAX_TIER)}`}
  >
    {props.children}
  </Box>
);

export const Meter = (props: { value: number; max: number; tone?: Tone }) => {
  const { value, max, tone } = props;
  const ratio = max > 0 ? Math.min(Math.max(value / max, 0), 1) : 0;
  return (
    <div
      className={classes([
        'RmhTavern__meter',
        tone && `RmhTavern__meter--${tone}`,
      ])}
    >
      <div
        className="RmhTavern__meterFill"
        style={{ width: `${ratio * 100}%` }}
      />
    </div>
  );
};

export const AmountInput = (props: {
  value: number;
  min?: number;
  max: number;
  width: string;
  onChange?: (value: number) => void;
  onDone?: (value: number) => void;
}) => {
  const { value, min = 0, max, width, onChange, onDone } = props;
  const [visit, setVisit] = useState(0);
  const fit = (typed: number) => clamp(Math.round(typed), min, max);
  return (
    <RestrictedInput
      key={visit}
      width={width}
      minValue={min}
      maxValue={max}
      value={value}
      onClick={(event) => event.currentTarget.select()}
      onChange={(typed) => onChange?.(fit(typed))}
      onBlur={(typed) => {
        onDone?.(fit(typed));
        setVisit(visit + 1);
      }}
    />
  );
};

export const DishPicker = (props: {
  dishes: { id: number; name: string }[];
  picked: number | null;
  placeholder: string;
  width: string;
  onPicked: (id: number) => void;
}) => {
  const { dishes, picked, placeholder, width, onPicked } = props;
  const options = dishes
    .map((dish) => ({
      value: `${dish.id}`,
      displayText: capitalize(dish.name),
    }))
    .sort((a, b) => a.displayText.localeCompare(b.displayText));
  const chosen = options.find((option) => option.value === `${picked}`);
  return (
    <Dropdown
      width={width}
      selected={chosen?.value}
      displayText={chosen?.displayText}
      placeholder={placeholder}
      options={options}
      onSelected={(value) => onPicked(Number(value))}
    />
  );
};

export const TimerMeter = (props: {
  left: number | null;
  total: number | null;
}) => {
  const remaining = useRemaining(props.left);
  if (remaining === null || !props.total) {
    return null;
  }
  const ratio = remaining / props.total;
  const tone: Tone = ratio < 0.25 ? 'bad' : ratio < 0.5 ? 'warn' : 'good';
  return <Meter value={remaining} max={props.total} tone={tone} />;
};

const MOOD_LOOKS: { icon: string; tone: Tone }[] = [
  { icon: 'face-angry', tone: 'bad' },
  { icon: 'face-frown', tone: 'warn' },
  { icon: 'face-meh', tone: 'dim' },
  { icon: 'face-smile', tone: 'good' },
  { icon: 'face-grin-stars', tone: 'gold' },
];

const LOWEST_MOOD = -2;

export const getMoodLook = (locale: Locale, guest: GuestInfo) => {
  const index = (guest.mood ?? 0) - LOWEST_MOOD;
  const name = locale.moods[index] || '';
  return {
    ...(MOOD_LOOKS[index] || MOOD_LOOKS[-LOWEST_MOOD]),
    name,
    cause: guest.cause ? locale.moodCauses[guest.cause] : undefined,
  };
};

export const Mood = (props: {
  locale: Locale;
  guest: GuestInfo;
  compact?: boolean;
}) => {
  const { locale, guest, compact } = props;
  if (guest.mood === null) {
    return null;
  }
  const look = getMoodLook(locale, guest);
  return (
    <span
      className={`RmhTavern__mood RmhTavern__mood--${look.tone}`}
      title={locale.formatMood(look.name.toLowerCase(), look.cause)}
    >
      <Icon name={look.icon} />
      {!compact && look.name}
    </span>
  );
};

export const Marks = (props: {
  icon?: string;
  value: number;
  max: number;
  title?: string;
}) => (
  <span className="RmhTavern__stars" title={props.title}>
    {Array.from({ length: props.max }, (_, index) => index + 1).map((mark) => (
      <Icon
        key={mark}
        name={props.icon || 'star'}
        className={classes([
          'RmhTavern__star',
          mark <= props.value && 'RmhTavern__star--won',
        ])}
      />
    ))}
  </span>
);

export const Empty = (props: { icon: string; children: ReactNode }) => (
  <div className="RmhTavern__empty">
    <Icon name={props.icon} />
    {props.children}
  </div>
);

export const Avatar = (props: { name: string }) => (
  <span className="RmhTavern__avatar">
    {(props.name || '?').charAt(0).toUpperCase()}
  </span>
);

export const Task = (props: {
  tone: Tone;
  icon: string;
  title: ReactNode;
  detail?: ReactNode;
  action?: ReactNode;
}) => (
  <div className={`RmhTavern__task RmhTavern__task--${props.tone}`}>
    <span className="RmhTavern__taskIcon">
      <Icon name={props.icon} />
    </span>
    <div className="RmhTavern__taskText">
      <div className="RmhTavern__taskTitle">{props.title}</div>
      {!!props.detail && (
        <div className="RmhTavern__taskDetail">{props.detail}</div>
      )}
    </div>
    {props.action}
  </div>
);

export const getGroupLabel = (
  locale: Locale,
  enterprise: string,
  rooms: RoomInfo[],
  groupId: number | undefined,
  fallbackName: string,
  purpose: string | null | undefined,
  grouped: boolean,
) => {
  if (grouped) {
    return getPurposeLabel(locale, enterprise, purpose || null);
  }
  const room = rooms.find((entry) => entry.id === groupId);
  return room?.name || fallbackName;
};
