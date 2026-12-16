import type { ReactNode } from 'react';
import { Button, Icon, NoticeBox } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { Chip, Countdown, TimerMeter } from '../parts';
import type {
  Data,
  Locale,
  PageProps,
  ShiftData,
  ShiftResults,
  ShiftRules,
} from '../types';

const MAX_STARS = 3;
const DECISECONDS_IN_SECOND = 10;
const SECONDS_IN_MINUTE = 60;

const SHIFT_ICONS: Record<string, string> = {
  bar: 'beer-mug-empty',
  waitress: 'bell-concierge',
  cook: 'fire-burner',
};

const Rule = (props: { icon: string; children: ReactNode }) => (
  <li>
    <Icon name={props.icon} />
    <span>{props.children}</span>
  </li>
);

const Stat = (props: { label: string; value: number; bad?: boolean }) => (
  <div className="RmhTavern__shiftStat">
    <div
      className={classes([
        'RmhTavern__shiftNumber',
        !!props.bad && 'RmhTavern__shiftNumber--bad',
      ])}
    >
      {props.value}
    </div>
    <div className="RmhTavern__hint">{props.label}</div>
  </div>
);

const Results = (props: { locale: Locale; results: ShiftResults }) => {
  const { locale, results } = props;
  const stars: ReactNode[] = [];
  for (let index = 0; index < MAX_STARS; index++) {
    stars.push(
      <Icon
        key={index}
        name="star"
        className={classes([
          'RmhTavern__star',
          index < results.stars && 'RmhTavern__star--won',
        ])}
      />,
    );
  }
  return (
    <div className="RmhTavern__shiftResults">
      <div className="RmhTavern__overline">{locale.shifts.last}</div>
      <div>{stars}</div>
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
      <ul className="RmhTavern__shiftRules">
        <Rule icon="clock">
          {locale.formatShiftPace(
            span(rules.length),
            span(rules.interval),
            rules.crowd,
          )}
        </Rule>
        <Rule icon="hourglass-half">
          {locale.formatShiftWait(
            span(rules.wait),
            span(rules.urgent_wait),
            rules.urgent_chance,
          )}
        </Rule>
        {locale.shifts.extras[shift.id]?.map((line) => (
          <Rule key={line} icon="circle-info">
            {line}
          </Rule>
        ))}
      </ul>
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
        <Stat label={locale.shifts.tips} value={shift.tips} />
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
        {!closing && (
          <Button
            fluid
            icon={mine ? 'right-from-bracket' : 'hand-holding-hand'}
            textAlign="center"
            onClick={() =>
              act(mine ? 'shift_quit' : 'shift_join', { shift: shift.id })
            }
          >
            {mine ? locale.shifts.quit : locale.shifts.join}
          </Button>
        )}
        {!closing && (mine || !!data.can_manage) && (
          <Button.Confirm
            fluid
            icon="stop"
            textAlign="center"
            confirmContent={locale.shifts.stopConfirm}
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
                <div>
                  <h2>{locale.shifts.names[shift.id] || shift.id}</h2>
                  <div className="RmhTavern__hint">
                    {locale.shifts.about[shift.id]}
                  </div>
                </div>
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
