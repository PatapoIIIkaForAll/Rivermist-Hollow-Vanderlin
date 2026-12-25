import type { ReactNode } from 'react';
import { Button, Icon, NoticeBox } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { Chip, Countdown, Marks, TimerMeter } from '../parts';
import type {
  Data,
  Locale,
  PageProps,
  ShiftData,
  ShiftResults,
  ShiftRules,
} from '../types';

const STARS_MAX = 3;
const DECISECONDS_IN_SECOND = 10;
const SECONDS_IN_MINUTE = 60;
const EVERYONE = 100;

const SHIFT_ICONS: Record<string, string> = {
  bar: 'beer-mug-empty',
  waitress: 'bell-concierge',
  cook: 'fire-burner',
};

const Rule = (props: { icon: string; label: string; children: ReactNode }) => (
  <div className="RmhTavern__shiftRule">
    <Icon name={props.icon} />
    <span className="RmhTavern__hint">{props.label}</span>
    <b>{props.children}</b>
  </div>
);

const Stat = (props: {
  label: string;
  value: number;
  bad?: boolean;
  won?: boolean;
}) => (
  <div className="RmhTavern__shiftStat">
    <div
      className={classes([
        'RmhTavern__shiftNumber',
        !!props.bad && 'RmhTavern__shiftNumber--bad',
        !!props.won && 'RmhTavern__shiftNumber--won',
      ])}
    >
      {props.value}
    </div>
    <div className="RmhTavern__hint">{props.label}</div>
  </div>
);

const Results = (props: { locale: Locale; results: ShiftResults }) => {
  const { locale, results } = props;
  return (
    <div className="RmhTavern__shiftResults">
      <div className="RmhTavern__overline">{locale.shifts.last}</div>
      <div>
        <Marks value={results.stars} max={STARS_MAX} />
        {!!results.record && (
          <Chip tone="gold" icon="trophy">
            {locale.shifts.record}
          </Chip>
        )}
      </div>
      <div>{locale.formatShiftResults(results)}</div>
    </div>
  );
};

const ShiftOffer = (props: {
  locale: Locale;
  shift: ShiftData;
  rules: ShiftRules;
  onNavigate: (pageId: string) => void;
}) => {
  const { locale, shift, rules, onNavigate } = props;
  const { act } = useBackend<Data>();
  const { block, results } = shift;
  const span = (deciseconds: number) => {
    const seconds = Math.round(deciseconds / DECISECONDS_IN_SECOND);
    return locale.formatSpan(
      Math.floor(seconds / SECONDS_IN_MINUTE),
      seconds % SECONDS_IN_MINUTE,
    );
  };
  const departments = rules.departments.map(
    (department) => locale.menu.departments[department],
  );
  return (
    <>
      <div className="RmhTavern__shiftRules">
        <Rule icon="clock" label={locale.shiftRules.length}>
          {span(rules.length)}
        </Rule>
        <Rule icon="users" label={locale.shiftRules.crowd}>
          {rules.crowd}
        </Rule>
        {rules.urgent_chance < EVERYONE && (
          <Rule icon="hourglass-half" label={locale.shiftRules.wait}>
            {span(rules.wait)}
          </Rule>
        )}
        <Rule icon="bolt" label={locale.shiftRules.urgent}>
          {span(rules.urgent_wait)}
        </Rule>
        {!!shift.best && (
          <Rule icon="trophy" label={locale.shiftRules.best}>
            {shift.best}
          </Rule>
        )}
      </div>
      <div className="RmhTavern__shiftFoot">
        {!!block && (
          <div className="RmhTavern__shiftBlock">
            <Icon
              name={block === 'rest' ? 'mug-hot' : 'triangle-exclamation'}
            />
            {block === 'rest' && (
              <Countdown
                left={shift.rest_left}
                format={locale.formatShiftRest}
              />
            )}
            {block === 'menu' && locale.formatShiftMenu(departments)}
            {block !== 'rest' &&
              block !== 'menu' &&
              locale.shifts.blocks[block]}
          </div>
        )}
        {block === 'menu' ? (
          <Button
            fluid
            icon="utensils"
            textAlign="center"
            onClick={() => onNavigate('menu')}
          >
            {locale.shifts.toMenu}
          </Button>
        ) : (
          <Button
            className="RmhTavern__cta"
            fluid
            icon="play"
            textAlign="center"
            disabled={!!block}
            onClick={() => act('shift_start', { shift: shift.id })}
          >
            {locale.shifts.start}
          </Button>
        )}
        {!!results && <Results locale={locale} results={results} />}
      </div>
    </>
  );
};

const ShiftLive = (props: {
  locale: Locale;
  shift: ShiftData;
  rules: ShiftRules;
}) => {
  const { locale, shift, rules } = props;
  const { act, data } = useBackend<Data>();
  const closing = !!shift.closing;
  const mine = !!shift.mine;
  return (
    <>
      <div className="RmhTavern__shiftClock">
        <Countdown left={shift.left} format={(clock) => clock} />
        <span className="RmhTavern__hint">
          {closing ? locale.shifts.closing : locale.shifts.left}
        </span>
      </div>
      {!closing && <TimerMeter left={shift.left} total={rules.length} />}
      <div className="RmhTavern__shiftStats">
        <Stat label={locale.shifts.served} value={shift.served} />
        <Stat
          label={locale.shifts.missed}
          value={shift.missed}
          bad={!!shift.missed}
        />
        <Stat label={locale.shifts.guests} value={shift.guests} />
        <Stat label={locale.shifts.earned} value={shift.earned} />
        {(!!shift.tips || data.features?.includes('mood')) && (
          <Stat label={locale.shifts.tips} value={shift.tips} />
        )}
        {!!shift.best && (
          <Stat
            label={locale.shifts.best}
            value={shift.best}
            won={shift.earned + shift.tips > shift.best}
          />
        )}
      </div>
      <div className="RmhTavern__shiftFoot">
        <div className="RmhTavern__overline">{locale.shifts.workers}</div>
        <div className="RmhTavern__shiftWorkers">
          {shift.workers.map((name) => (
            <Chip key={name} icon="user">
              {name}
            </Chip>
          ))}
        </div>
        {!closing && mine && (
          <Button.Confirm
            fluid
            icon="right-from-bracket"
            textAlign="center"
            confirmContent={
              shift.short ? locale.shifts.quitShort : locale.shifts.quitConfirm
            }
            onClick={() => act('shift_quit', { shift: shift.id })}
          >
            {locale.shifts.quit}
          </Button.Confirm>
        )}
        {!closing && !mine && (
          <Button
            fluid
            icon="hand-holding-hand"
            textAlign="center"
            onClick={() => act('shift_join', { shift: shift.id })}
          >
            {locale.shifts.join}
          </Button>
        )}
        {!closing && (mine || !!data.can_manage) && (
          <Button.Confirm
            fluid
            icon="stop"
            textAlign="center"
            confirmContent={
              shift.short ? locale.shifts.stopShort : locale.shifts.stopConfirm
            }
            onClick={() => act('shift_stop', { shift: shift.id })}
          >
            {locale.shifts.stop}
          </Button.Confirm>
        )}
      </div>
    </>
  );
};

export const ShiftsPage = (props: PageProps) => {
  const { locale, onNavigate } = props;
  const { data } = useBackend<Data>();
  const shifts = data.shifts || [];

  if (!shifts.length) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const annex = data.annex;

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__shiftCards">
        {shifts.map((shift) => {
          const rules = data.shift_rules?.find(
            (entry) => entry.id === shift.id,
          );
          return (
            <article
              key={shift.id}
              className={classes([
                'RmhTavern__shiftCard',
                !!shift.active && 'RmhTavern__shiftCard--active',
              ])}
            >
              <header className="RmhTavern__shiftHead">
                <span className="RmhTavern__sigil">
                  <Icon name={SHIFT_ICONS[shift.id] || 'user'} />
                </span>
                <h2>{locale.shifts.names[shift.id] || shift.id}</h2>
              </header>
              {!!rules &&
                (shift.active ? (
                  <ShiftLive locale={locale} shift={shift} rules={rules} />
                ) : (
                  <ShiftOffer
                    locale={locale}
                    shift={shift}
                    rules={rules}
                    onNavigate={onNavigate}
                  />
                ))}
            </article>
          );
        })}
      </div>
      {!!annex?.docked && (
        <div className="RmhTavern__annex">
          <Icon name="heart" />
          <div>
            <div>{locale.shifts.annexTitle}</div>
            <div className="RmhTavern__hint">
              {annex.allowed
                ? locale.shifts.annexAllowed
                : locale.shifts.annexBarred}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
