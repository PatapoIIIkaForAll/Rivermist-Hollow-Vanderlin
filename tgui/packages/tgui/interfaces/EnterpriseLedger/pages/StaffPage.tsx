import { useState } from 'react';
import { Button, NoticeBox, Section } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { Applicants, Hands } from '../hands';
import { AmountInput, Avatar, Chip } from '../parts';
import type { Data, Locale, PageProps, PersonInfo, StaffData } from '../types';

const RANK_PARTNER = 3;
const RANK_OWNER = 4;

type Tab = 'people' | 'hands' | 'applicants';

const PersonRow = (props: {
  locale: Locale;
  person: PersonInfo;
  staff: StaffData;
}) => {
  const { locale, person, staff } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  const commanded = !!person.commanded;
  const dismissed = !!person.dismissed;
  const partner = person.rank >= RANK_PARTNER;
  return (
    <div
      className={classes([
        'RmhTavern__person',
        dismissed && 'RmhTavern__person--gone',
      ])}
    >
      <Avatar name={person.name} />
      <div className="RmhTavern__guestText">
        <div className="RmhTavern__guestName">
          {person.name}
          {!!person.title && (
            <span className="RmhTavern__guestStatus">{person.title}</span>
          )}
          <Chip
            tone={dismissed ? 'bad' : partner ? 'gold' : 'dim'}
            icon={partner && !dismissed ? 'crown' : undefined}
          >
            {dismissed ? text.dismissed : text.ranks[person.rank]}
          </Chip>
          {!person.here && <Chip tone="dim">{text.away}</Chip>}
        </div>
        <div className="RmhTavern__guestDoing">
          {locale.formatShifts(person.shifts, person.paid, person.owed || 0)}
        </div>
      </div>
      {person.wage !== null && person.rank < RANK_OWNER && (
        <div className="RmhTavern__wage">
          <span className="RmhTavern__hint">{text.wage}</span>
          {commanded ? (
            <AmountInput
              width="4.5em"
              max={staff.wage_max}
              value={person.wage}
              onDone={(wage) => {
                if (wage !== person.wage) {
                  act('wage', { id: person.id, wage });
                }
              }}
            />
          ) : (
            <b>{person.wage}</b>
          )}
        </div>
      )}
      {commanded && (
        <div className="RmhTavern__personActs">
          {staff.rank >= RANK_OWNER && !dismissed && (
            <Button
              icon="crown"
              selected={partner}
              tooltip={partner ? text.demote : text.promote}
              onClick={() =>
                act('partner', { id: person.id, partner: partner ? 0 : 1 })
              }
            />
          )}
          {dismissed ? (
            <Button
              icon="rotate-left"
              onClick={() => act('recall', { id: person.id })}
            >
              {text.recall}
            </Button>
          ) : (
            <Button.Confirm
              icon="user-slash"
              color="bad"
              confirmContent={text.sure}
              tooltip={text.dismiss}
              onClick={() => act('dismiss', { id: person.id })}
            />
          )}
        </div>
      )}
    </div>
  );
};

const People = (props: { locale: Locale; staff: StaffData }) => {
  const { locale, staff } = props;
  const { act } = useBackend<Data>();
  const text = locale.staff;
  const people = [...staff.people].sort(
    (a, b) =>
      Number(a.dismissed) - Number(b.dismissed) ||
      b.rank - a.rank ||
      a.name.localeCompare(b.name),
  );
  return (
    <>
      <Section>
        {people.map((person) => (
          <PersonRow
            key={person.id}
            locale={locale}
            person={person}
            staff={staff}
          />
        ))}
        {staff.handbook !== null && (
          <Button
            icon="book"
            data-guide="handbook"
            disabled={!staff.handbook}
            tooltip={staff.handbook ? undefined : text.copiedToday}
            onClick={() => act('copy_handbook')}
          >
            {text.copyHandbook}
          </Button>
        )}
      </Section>
      {staff.rank >= RANK_PARTNER && (
        <Section
          title={text.recruit}
          data-guide="recruits"
          buttons={
            <Button icon="rotate" onClick={() => act('refresh')}>
              {text.lookAround}
            </Button>
          }
        >
          {staff.recruits.length ? (
            staff.recruits.map((recruit) => (
              <Button
                key={recruit.id}
                icon="handshake"
                onClick={() => act('offer_job', { ref: recruit.id })}
              >
                {recruit.name}
              </Button>
            ))
          ) : (
            <div className="RmhTavern__hint">{text.recruitNone}</div>
          )}
        </Section>
      )}
    </>
  );
};

export const StaffPage = (props: PageProps) => {
  const { locale } = props;
  const { data } = useBackend<Data>();
  const [tab, setTab] = useState<Tab>('people');
  const staff = data.staff;

  if (!staff) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const text = locale.staff;
  const hands = data.hands || [];
  const hired = hands.filter((hand) => !hand.applicant);
  const applicants = hands.filter((hand) => !!hand.applicant);
  const tabs: { id: Tab; label: string; icon: string; count: number }[] = [
    {
      id: 'people',
      label: text.tabPeople,
      icon: 'users',
      count: staff.people.filter((person) => !person.dismissed).length,
    },
    {
      id: 'hands',
      label: text.tabHands,
      icon: 'briefcase',
      count: hired.length,
    },
    {
      id: 'applicants',
      label: text.tabApplicants,
      icon: 'user-plus',
      count: applicants.length,
    },
  ];

  return (
    <div className="RmhTavern__stack">
      {staff.rank >= RANK_PARTNER && (
        <div className="RmhTavern__tabs">
          {tabs.map((entry) => (
            <Button
              key={entry.id}
              icon={entry.icon}
              selected={entry.id === tab}
              onClick={() => setTab(entry.id)}
            >
              {entry.label} · {entry.count}
            </Button>
          ))}
        </div>
      )}
      {tab === 'people' && <People locale={locale} staff={staff} />}
      {tab === 'hands' && (
        <Hands locale={locale} hands={hired} rules={data.hand_rules || []} />
      )}
      {tab === 'applicants' && (
        <Applicants locale={locale} hands={applicants} />
      )}
    </div>
  );
};
