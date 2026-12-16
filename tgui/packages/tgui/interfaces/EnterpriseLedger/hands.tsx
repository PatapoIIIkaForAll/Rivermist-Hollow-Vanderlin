import { type ReactNode, useState } from 'react';
import {
  Button,
  Dropdown,
  Icon,
  Input,
  Section,
  TextArea,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { capitalize, pickName } from './names';
import { Chip, Empty, Meter, type Tone } from './parts';
import type {
  CookingInfo,
  Data,
  HandForm,
  HandInfo,
  HandRules,
  Locale,
} from './types';

const MAX_GRADE = 3;
const TIRED = 30;
const LOWEST_MOOD = -2;
const ABOUT_LENGTH = 240;
const NAME_LENGTH = 32;

const ROLE_ICONS: Record<string, string> = {
  barman: 'beer-mug-empty',
  cook: 'fire-burner',
  waitress: 'bell-concierge',
  bard: 'guitar',
  bouncer: 'hand-fist',
};

const STATE_TONES: Record<string, Tone> = {
  away: 'dim',
  rest: 'info',
  post: 'good',
  chase: 'bad',
  show_out: 'warn',
};

const Stars = (props: { grade: number }) => {
  const stars: ReactNode[] = [];
  for (let index = 0; index < MAX_GRADE; index++) {
    stars.push(
      <Icon
        key={index}
        name="star"
        className={classes([
          'RmhTavern__star',
          index < props.grade && 'RmhTavern__star--won',
        ])}
      />,
    );
  }
  return <span className="RmhTavern__stars">{stars}</span>;
};

const Portrait = (props: { hand: HandInfo }) => {
  const { hand } = props;
  if (hand.portrait) {
    return (
      <img
        className="RmhTavern__portrait"
        src={hand.portrait}
        alt={hand.name}
      />
    );
  }
  return (
    <span className="RmhTavern__portrait RmhTavern__portrait--empty">
      <Icon name={ROLE_ICONS[hand.role] || 'user'} />
    </span>
  );
};

const Place = (props: {
  locale: Locale;
  label: string;
  value: string;
  hand: HandInfo;
  place: string;
  canClear: boolean;
  canAdd?: boolean;
}) => {
  const { locale, label, value, hand, place, canClear, canAdd = true } = props;
  const { act } = useBackend<Data>();
  return (
    <div className="RmhTavern__place">
      <span className="RmhTavern__hint">{label}</span>
      <span className="RmhTavern__placeValue">{value}</span>
      <Button
        compact
        icon="location-dot"
        disabled={!canAdd}
        onClick={() => act('hand_place', { id: hand.id, place })}
      >
        {locale.staff.here}
      </Button>
      <Button
        compact
        icon="xmark"
        disabled={!canClear}
        tooltip={locale.staff.reset}
        onClick={() => act('hand_place', { id: hand.id, place, clear: 1 })}
      />
    </div>
  );
};

const getPlaceText = (locale: Locale, chosen: boolean) =>
  chosen ? locale.staff.chosen : locale.staff.usual;

const Cooking = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const text = locale.staff;
  const [picked, setPicked] = useState<number | null>(null);
  const cooking = data.cooking || [];
  const dishes = (data.menu_items || [])
    .filter(
      (item) =>
        item.department === 'kitchen' &&
        item.tier <= (data.menu?.max_tier ?? 0),
    )
    .map((item) => ({
      value: item.id,
      displayText: capitalize(pickName(locale, item.name, item.name_ru)),
    }))
    .sort((a, b) => a.displayText.localeCompare(b.displayText));
  const getWho = (entry: CookingInfo) => {
    if (entry.customer) {
      return locale.formatCustomer(entry.customer);
    }
    return entry.guest ? text.queueGuest : '';
  };
  return (
    <div className="RmhTavern__queue">
      <div className="RmhTavern__hint">{text.queue}</div>
      {!cooking.length && <div>{text.queueNone}</div>}
      {cooking.map((entry, index) => (
        <div key={index} className="RmhTavern__queueRow">
          <Icon name={entry.started ? 'fire' : 'hourglass-half'} />
          <span>{capitalize(pickName(locale, entry.name, entry.name_ru))}</span>
          <span className="RmhTavern__hint">{getWho(entry)}</span>
        </div>
      ))}
      <div className="RmhTavern__queueAdd">
        <Dropdown
          width="100%"
          selected={dishes.find((dish) => dish.value === picked)}
          placeholder={text.queuePick}
          options={dishes}
          onSelected={(value) => setPicked(Number(value))}
        />
        <Button
          icon="plus"
          disabled={picked === null}
          tooltip={text.queueAdd}
          onClick={() => act('cook_add', { id: picked, count: 1 })}
        />
        <Button
          icon="trash"
          disabled={!cooking.length}
          tooltip={text.queueClear}
          onClick={() => act('cook_clear')}
        />
      </div>
    </div>
  );
};

const HandDetails = (props: { locale: Locale; hand: HandInfo }) => {
  const { locale, hand } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  return (
    <div className="RmhTavern__places">
      <Place
        locale={locale}
        label={text.post}
        value={getPlaceText(locale, !!hand.posted)}
        hand={hand}
        place="post"
        canClear={!!hand.posted}
      />
      <Place
        locale={locale}
        label={text.bed}
        value={getPlaceText(locale, !!hand.bedded)}
        hand={hand}
        place="bed"
        canClear={!!hand.bedded}
      />
      {hand.route !== undefined && hand.route_max !== undefined && (
        <Place
          locale={locale}
          label={text.route}
          value={locale.formatRoute(hand.route, hand.route_max)}
          hand={hand}
          place="route"
          canClear={hand.route > 0}
          canAdd={hand.route < hand.route_max}
        />
      )}
      {!!hand.songs && (
        <div className="RmhTavern__place">
          <span className="RmhTavern__hint">{text.song}</span>
          <Dropdown
            width="100%"
            selected={hand.song || text.songAny}
            options={[text.songAny, ...hand.songs]}
            onSelected={(song) => act('hand_song', { id: hand.id, song })}
          />
        </div>
      )}
      {hand.role === 'cook' && <Cooking locale={locale} />}
    </div>
  );
};

const HandCard = (props: {
  locale: Locale;
  hand: HandInfo;
  onEdit: () => void;
}) => {
  const { locale, hand, onEdit } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  const onDuty = !!hand.on_duty;
  return (
    <article
      className={classes([
        'RmhTavern__hand',
        onDuty && 'RmhTavern__hand--busy',
      ])}
    >
      <header className="RmhTavern__handHead">
        <Portrait hand={hand} />
        <div className="RmhTavern__guestText">
          <h2>{hand.name}</h2>
          <div className="RmhTavern__hint">
            {text.roles[hand.role]} ·{' '}
            {text.formatTemper(text.tempers[hand.temper])}
          </div>
          <Stars grade={hand.grade} />
        </div>
        <div className="RmhTavern__handSide">
          <Chip tone={STATE_TONES[hand.state] || 'plum'}>
            {text.states[hand.state] || hand.state}
          </Chip>
          <div className="RmhTavern__handWage">
            {locale.formatWage(hand.wage)}
          </div>
        </div>
      </header>
      {!!hand.about && <div className="RmhTavern__hint">{hand.about}</div>}
      <div className="RmhTavern__energy">
        <span className="RmhTavern__hint">{text.energy}</span>
        <Meter
          value={hand.energy}
          max={100}
          tone={hand.energy < TIRED ? 'bad' : 'good'}
        />
        <span title={locale.moods[hand.mood - LOWEST_MOOD]}>
          {locale.moods[hand.mood - LOWEST_MOOD]}
        </span>
      </div>
      {!!hand.debt && (
        <div className="RmhTavern__shiftBlock">
          <Icon name="triangle-exclamation" />
          {locale.formatDebt(hand.debt)}
        </div>
      )}
      {onDuty && <HandDetails locale={locale} hand={hand} />}
      <footer className="RmhTavern__handActs">
        {onDuty ? (
          <Button
            icon="person-walking-arrow-right"
            onClick={() => act('hand_leave', { id: hand.id })}
          >
            {text.leave}
          </Button>
        ) : (
          <Button
            className="RmhTavern__cta"
            icon="briefcase"
            onClick={() => act('hand_work', { id: hand.id })}
          >
            {text.work}
          </Button>
        )}
        {!onDuty && (
          <Button icon="pen" onClick={onEdit}>
            {text.edit}
          </Button>
        )}
        <Button.Confirm
          icon="user-slash"
          color="bad"
          confirmContent={text.sure}
          tooltip={text.dismiss}
          onClick={() => act('hand_fire', { id: hand.id })}
        />
      </footer>
    </article>
  );
};

const ApplicantRow = (props: { locale: Locale; hand: HandInfo }) => {
  const { locale, hand } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  return (
    <div className="RmhTavern__person">
      <Portrait hand={hand} />
      <div className="RmhTavern__guestText">
        <div className="RmhTavern__guestName">
          {hand.name}
          <span className="RmhTavern__guestStatus">
            {text.roles[hand.role]}
          </span>
          <Stars grade={hand.grade} />
        </div>
        <div className="RmhTavern__guestDoing">
          {text.looks[hand.look]} ·{' '}
          {text.formatTemper(text.tempers[hand.temper])} ·{' '}
          {text.rolesAbout[hand.role]}
        </div>
      </div>
      <div className="RmhTavern__handWage">{locale.formatWage(hand.wage)}</div>
      <Button
        icon="user-plus"
        onClick={() => act('hand_take', { id: hand.id })}
      >
        {text.take}
      </Button>
    </div>
  );
};

const Field = (props: { label: string; children: ReactNode }) => (
  <div className="RmhTavern__field">
    <span className="RmhTavern__hint">{props.label}</span>
    <div>{props.children}</div>
  </div>
);

const Editor = (props: {
  locale: Locale;
  rules: HandRules[];
  hand: HandInfo | null;
  onClose: () => void;
}) => {
  const { locale, rules, hand, onClose } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  const [form, setForm] = useState<HandForm>(() => ({
    role: hand?.role || rules[0].role,
    name: hand?.name || '',
    look: hand?.look || rules[0].looks[0],
    temper: hand?.temper || Object.keys(text.tempers)[0],
    grade: hand?.grade || 1,
    about: hand?.about || '',
    portrait: hand?.portrait || '',
  }));
  const rule = rules.find((entry) => entry.role === form.role) || rules[0];
  const change = (part: Partial<HandForm>) => setForm({ ...form, ...part });
  const save = () => {
    act(hand ? 'hand_edit' : 'hand_create', { ...form, id: hand?.id });
    onClose();
  };
  return (
    <Section title={hand ? text.edit : text.create}>
      <div className="RmhTavern__form">
        {!hand && (
          <Field label={text.role}>
            {rules.map((entry) => (
              <Button
                key={entry.role}
                icon={ROLE_ICONS[entry.role]}
                selected={entry.role === form.role}
                onClick={() =>
                  change({ role: entry.role, look: entry.looks[0] })
                }
              >
                {text.roles[entry.role]}
              </Button>
            ))}
          </Field>
        )}
        {!hand && (
          <Field label={text.grade}>
            {rule.wages.map((wage, index) => (
              <Button
                key={wage}
                selected={form.grade === index + 1}
                onClick={() => change({ grade: index + 1 })}
              >
                {text.grades[index]}, {locale.formatWage(wage)}
              </Button>
            ))}
          </Field>
        )}
        <Field label={text.name}>
          <Input
            width="18em"
            maxLength={NAME_LENGTH}
            value={form.name}
            onChange={(name) => change({ name })}
          />
        </Field>
        <Field label={text.look}>
          {rule.looks.map((look) => (
            <Button
              key={look}
              selected={look === form.look}
              onClick={() => change({ look })}
            >
              {text.looks[look] || look}
            </Button>
          ))}
        </Field>
        <Field label={text.temper}>
          {Object.keys(text.tempers).map((temper) => (
            <Button
              key={temper}
              selected={temper === form.temper}
              onClick={() => change({ temper })}
            >
              {text.tempers[temper]}
            </Button>
          ))}
        </Field>
        <Field label={text.about}>
          <TextArea
            width="100%"
            height="4.5em"
            maxLength={ABOUT_LENGTH}
            value={form.about}
            onChange={(about) => change({ about })}
          />
        </Field>
        <Field label={text.portrait}>
          <Input
            width="100%"
            placeholder={text.portraitHint}
            value={form.portrait}
            onChange={(portrait) => change({ portrait })}
          />
        </Field>
        <div className="RmhTavern__formActs">
          <Button className="RmhTavern__cta" icon="check" onClick={save}>
            {text.save}
          </Button>
          <Button icon="xmark" onClick={onClose}>
            {text.cancel}
          </Button>
        </div>
      </div>
    </Section>
  );
};

export const Hands = (props: {
  locale: Locale;
  hands: HandInfo[];
  rules: HandRules[];
}) => {
  const { locale, hands, rules } = props;
  const text = locale.staff;
  const [editing, setEditing] = useState<number | 'new' | null>(null);
  if (editing !== null && rules.length) {
    return (
      <Editor
        locale={locale}
        rules={rules}
        hand={hands.find((hand) => hand.id === editing) || null}
        onClose={() => setEditing(null)}
      />
    );
  }
  return (
    <>
      <div className="RmhTavern__handsHead">
        <div className="RmhTavern__hint">{text.handsHint}</div>
        <Button
          icon="user-pen"
          data-guide="create"
          disabled={!rules.length}
          onClick={() => setEditing('new')}
        >
          {text.create}
        </Button>
      </div>
      {!hands.length && <Empty icon="user-group">{text.handsNone}</Empty>}
      <div className="RmhTavern__hands">
        {hands.map((hand) => (
          <HandCard
            key={hand.id}
            locale={locale}
            hand={hand}
            onEdit={() => setEditing(hand.id)}
          />
        ))}
      </div>
    </>
  );
};

export const Applicants = (props: { locale: Locale; hands: HandInfo[] }) => {
  const { locale, hands } = props;
  const text = locale.staff;
  return (
    <>
      <div className="RmhTavern__hint">{text.applicantsHint}</div>
      {hands.length ? (
        <Section>
          {hands.map((hand) => (
            <ApplicantRow key={hand.id} locale={locale} hand={hand} />
          ))}
        </Section>
      ) : (
        <Empty icon="user-plus">{text.applicantsNone}</Empty>
      )}
    </>
  );
};
