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
  known?: (perk: LevelPerk) => boolean;
};

const getPerkRows = (locale: Locale): PerkRow[] => [
  {
    id: 'threshold',
    label: locale.perks.threshold,
    value: (perk) => (perk.threshold ? perk.threshold : '—'),
  },
  {
    id: 'players',
    label: locale.perks.playerLimit,
    value: (perk) => perk.player_limit ?? locale.perks.playerAny,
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
    id: 'places',
    label: locale.perks.menuPlaces,
    value: (perk) => perk.menu_places,
  },
  {
    id: 'whim',
    label: locale.perks.whim,
    value: (perk) => locale.formatPercent(perk.whim_chance),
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
    known: (perk) => !!perk.morning_chance,
  },
  {
    id: 'leave',
    label: locale.perks.leave,
    value: (perk) => locale.formatPercent(perk.leave_chance),
    known: (perk) => !!perk.morning_chance,
  },
  {
    id: 'water',
    label: locale.perks.water,
    known: (perk) => !!perk.water,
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
  const rows = getPerkRows(locale).filter(
    (row) => !row.known || perks.some(row.known),
  );
  const cellClass = (perkLevel: number) =>
    classes([perkLevel === level && 'RmhTavern__perkNow']);
  return (
    <table className="RmhTavern__perks">
      <thead>
        <tr>
          <th />
          {perks.map((perk) => (
            <th key={perk.id} className={cellClass(perk.id)}>
              {locale.roman[perk.id] || perk.id}
              {perk.id === level && (
                <span className="RmhTavern__perkMark">{locale.perks.now}</span>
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
              <td key={perk.id} className={cellClass(perk.id)}>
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
  const limit = data.house?.players_limit;
  const debt = data.house?.debt || 0;
  const inherited = [
    prestige.house > prestige.level &&
      `${locale.prestige.house}: ${locale.roman[prestige.house] || prestige.house}`,
    !!debt && `${locale.labels.takeoverDebt}: −${debt}`,
    prestige.share < 100 && locale.formatExperience(prestige.share),
  ].filter(Boolean);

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
            {locale.labels.earnedRound}: {data.earned_round}
            {!!limit &&
              ` · ${locale.formatPlayers(data.house?.players || 0, limit)}`}
          </div>
          {!!inherited.length && (
            <div className="RmhTavern__hint" data-guide="debt">
              {inherited.join(' · ')}
            </div>
          )}
        </div>
      </div>
      {!!perks.length && (
        <Section title={locale.perks.title} data-guide="perks">
          <PerksTable locale={locale} perks={perks} level={prestige.house} />
        </Section>
      )}
      {!!prestige.grades.length && (
        <Section title={locale.prestige.gradesTitle} data-guide="grades">
          {prestige.grades.map((grade) => {
            const state = getGradeState(locale, grade);
            return (
              <div key={grade.id} className="RmhTavern__line">
                <span className="RmhTavern__lineText">
                  {locale.roman[grade.id] || grade.id} ·{' '}
                  {locale.levelNames[grade.id]}
                </span>
                <Chip tone={state.tone}>{state.text}</Chip>
              </div>
            );
          })}
        </Section>
      )}
    </div>
  );
};
