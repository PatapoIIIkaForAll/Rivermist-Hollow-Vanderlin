import type { ReactNode } from 'react';
import { Icon, NoticeBox, Section } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { Chip, Meter, type Tone } from '../parts';
import type {
  Data,
  LevelPerk,
  Locale,
  PageProps,
  PrestigeGrade,
} from '../types';

const DECISECONDS_IN_HOUR = 36000;
const DECISECONDS_IN_MINUTE = 600;

const getGradeState = (
  locale: Locale,
  grade: PrestigeGrade,
): { text: string; tone: Tone } => {
  if (!grade.unlocked) {
    return { text: locale.prestige.gradeLocked, tone: 'dim' };
  }
  if (!grade.saved) {
    return { text: locale.prestige.gradeEmpty, tone: 'warn' };
  }
  if (grade.spent) {
    return { text: locale.prestige.gradeSpent, tone: 'dim' };
  }
  return { text: locale.prestige.gradeReady, tone: 'good' };
};

type PerkRow = {
  id: string;
  label: string;
  value: (perk: LevelPerk) => ReactNode;
};

const getPerkRows = (locale: Locale): PerkRow[] => [
  {
    id: 'threshold',
    label: locale.perks.threshold,
    value: (perk) => (perk.threshold ? perk.threshold : '—'),
  },
  {
    id: 'rent',
    label: locale.perks.rentShare,
    value: (perk) => locale.formatPercent(perk.rent_share),
  },
  {
    id: 'eviction',
    label: locale.perks.eviction,
    value: (perk) =>
      perk.eviction
        ? locale.formatHours(Math.round(perk.eviction / DECISECONDS_IN_HOUR))
        : locale.perks.evictionNever,
  },
  {
    id: 'tier',
    label: locale.perks.orderTier,
    value: (perk) => locale.formatTiers(perk.order_tier),
  },
  {
    id: 'wait',
    label: locale.perks.orderWait,
    value: (perk) =>
      locale.formatMinutes(Math.round(perk.order_wait / DECISECONDS_IN_MINUTE)),
  },
  {
    id: 'bar',
    label: locale.perks.barWait,
    value: (perk) =>
      locale.formatMinutes(Math.round(perk.bar_wait / DECISECONDS_IN_MINUTE)),
  },
  {
    id: 'morning',
    label: locale.perks.morning,
    value: (perk) => locale.formatPercent(perk.morning_chance),
  },
  {
    id: 'leave',
    label: locale.perks.leave,
    value: (perk) => locale.formatPercent(perk.leave_chance),
  },
  {
    id: 'water',
    label: locale.perks.water,
    value: (perk) =>
      perk.water ? <Icon name="check" color="good" /> : locale.perks.waterNone,
  },
];

const PerksTable = (props: {
  locale: Locale;
  perks: LevelPerk[];
  level: number;
}) => {
  const { locale, perks, level } = props;
  const rows = getPerkRows(locale);
  const cellClass = (perkLevel: number) =>
    classes([
      perkLevel === level && 'RmhTavern__perkNow',
      perkLevel === level + 1 && 'RmhTavern__perkNext',
    ]);
  return (
    <table className="RmhTavern__perks">
      <thead>
        <tr>
          <th />
          {perks.map((perk) => (
            <th key={perk.level} className={cellClass(perk.level)}>
              {locale.roman[perk.level] || perk.level}
              {perk.level === level && (
                <span className="RmhTavern__perkMark">{locale.perks.now}</span>
              )}
              {perk.level === level + 1 && (
                <span className="RmhTavern__perkMark">{locale.perks.next}</span>
              )}
            </th>
          ))}
        </tr>
      </thead>
      <tbody>
        {rows.map((row) => (
          <tr key={row.id}>
            <td>{row.label}</td>
            {perks.map((perk) => (
              <td key={perk.level} className={cellClass(perk.level)}>
                {row.value(perk)}
              </td>
            ))}
          </tr>
        ))}
      </tbody>
    </table>
  );
};

export const PrestigePage = (props: PageProps) => {
  const { locale } = props;
  const { data } = useBackend<Data>();
  const prestige = data.prestige;

  if (!prestige) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const numeral = locale.roman[prestige.level] || `${prestige.level}`;
  const maxNumeral =
    locale.roman[prestige.max_level] || `${prestige.max_level}`;
  const perks = data.perks || [];

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__hero" data-guide="level">
        <div className="RmhTavern__numeral">{numeral}</div>
        <div className="RmhTavern__heroText">
          <div className="RmhTavern__overline">{locale.prestige.level}</div>
          <div className="RmhTavern__heroTitle">
            {locale.formatOwnerLevel(numeral, maxNumeral)}
          </div>
          {prestige.next ? (
            <>
              <Meter value={prestige.earned} max={prestige.next} tone="gold" />
              <div className="RmhTavern__kpiSub">
                {locale.prestige.earned}: {prestige.earned} / {prestige.next} ·{' '}
                {locale.formatToNext(
                  Math.max(prestige.next - prestige.earned, 0),
                )}
              </div>
            </>
          ) : (
            <div className="RmhTavern__kpiSub">
              {locale.prestige.earned}: {prestige.earned} ·{' '}
              {locale.prestige.nextNone}
            </div>
          )}
          <div className="RmhTavern__hint" style={{ marginTop: '0.35rem' }}>
            {locale.labels.earnedRound}: {data.earned_round}.{' '}
            {locale.prestige.roundNote}
          </div>
        </div>
      </div>
      {!!perks.length && (
        <Section title={locale.perks.title} data-guide="perks">
          <div className="RmhTavern__hint" style={{ marginBottom: '0.4rem' }}>
            {locale.perks.hint}
          </div>
          <PerksTable locale={locale} perks={perks} level={prestige.level} />
        </Section>
      )}
      <Section title={locale.prestige.gradesTitle} data-guide="grades">
        <div className="RmhTavern__hint" style={{ marginBottom: '0.4rem' }}>
          {locale.prestige.gradesHint}
        </div>
        {prestige.grades.map((grade) => {
          const state = getGradeState(locale, grade);
          return (
            <div key={grade.level} className="RmhTavern__line">
              <span className="RmhTavern__lineText">
                {locale.roman[grade.level] || grade.level} ·{' '}
                {locale.levelNames[grade.level]}
              </span>
              <Chip tone={state.tone}>{state.text}</Chip>
            </div>
          );
        })}
      </Section>
    </div>
  );
};
