import { useEffect, useState } from 'react';

const UNITS: [string, number][] = [
  ['d', 86400],
  ['h', 3600],
  ['min', 60],
];

/** Seconds as "1 d 3 h", "12 min" or, for the last ten minutes, "4:05". */
export const formatSeconds = (seconds: number) => {
  const total = Math.max(0, Math.round(seconds));
  if (total < 600) {
    return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, '0')}`;
  }
  let rest = total;
  const parts: string[] = [];
  for (const [unit, size] of UNITS) {
    const amount = Math.floor(rest / size);
    rest -= amount * size;
    if (amount) {
      parts.push(`${amount} ${unit}`);
    }
  }
  return parts.slice(0, 2).join(' ');
};

/** Minutes as "1 d 3 h" or "12 min". */
export const formatMinutes = (minutes: number) =>
  minutes < 10 ? `${minutes} min` : formatSeconds(minutes * 60);

/** Counts down by itself between updates from the server. */
export const Countdown = (props: { left: number }) => {
  const { left } = props;
  const [endsAt, setEndsAt] = useState(() => Date.now() + left * 1000);
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    setEndsAt(Date.now() + left * 1000);
    setNow(Date.now());
  }, [left]);

  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);

  return <>{formatSeconds((endsAt - now) / 1000)}</>;
};
