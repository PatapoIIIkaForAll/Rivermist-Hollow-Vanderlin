import type { ReactNode } from 'react';
import { Button, Icon, Section } from 'tgui-core/components';

import { useBackend } from '../../../backend';
import { capitalize, pickName } from '../names';
import { Chip, Countdown, Empty, Meter } from '../parts';
import type { CommissionInfo, Data, Locale, PageProps } from '../types';

const CommissionCard = (props: {
  locale: Locale;
  commission: CommissionInfo;
}) => {
  const { locale, commission } = props;
  const { act, data } = useBackend<Data>();
  const text = locale.commissions;
  const drink = !!commission.drink;
  const department = drink ? 'bar' : 'kitchen';
  return (
    <article className="RmhTavern__commission">
      <header className="RmhTavern__orderHead">
        <span className="RmhTavern__commissionName">
          <Icon name={drink ? 'wine-bottle' : 'drumstick-bite'} />
          {capitalize(pickName(locale, commission.name, commission.name_ru))}
        </span>
        <span className="RmhTavern__commissionPay">
          {locale.formatReward(commission.reward)}
        </span>
      </header>
      <div className="RmhTavern__orderTags">
        <Chip tone="info">{locale.formatAmount(commission.amount, drink)}</Chip>
        <Chip tone="dim">{locale.menu.tiers[department][commission.tier]}</Chip>
      </div>
      <div className="RmhTavern__hint">
        {pickName(locale, commission.customer, commission.customer_ru)}
      </div>
      <div className="RmhTavern__energy">
        <Meter value={commission.given} max={commission.amount} tone="gold" />
        <span>{locale.formatGiven(commission.given, commission.amount)}</span>
      </div>
      <div className="RmhTavern__orderFoot">
        {commission.ready ? (
          <span>{text.ready}</span>
        ) : (
          <Countdown left={commission.left} format={locale.formatLeft} />
        )}
        {!commission.ready && !!data.is_staff && (
          <Button
            icon="hand-holding"
            tooltip={text.giveHint}
            onClick={() => act('commission_give', { id: commission.id })}
          >
            {text.give}
          </Button>
        )}
      </div>
    </article>
  );
};

const CommissionList = (props: {
  locale: Locale;
  mark: string;
  title: string;
  hint: string;
  empty: ReactNode;
  commissions: CommissionInfo[];
}) => {
  const { locale, mark, title, hint, empty, commissions } = props;
  return (
    <Section title={title} data-guide={mark}>
      <div className="RmhTavern__hint">{hint}</div>
      {commissions.length ? (
        <div className="RmhTavern__orders">
          {commissions.map((commission) => (
            <CommissionCard
              key={commission.id}
              locale={locale}
              commission={commission}
            />
          ))}
        </div>
      ) : (
        <Empty icon="envelope-open">{empty}</Empty>
      )}
    </Section>
  );
};

export const CommissionsPage = (props: PageProps) => {
  const { locale } = props;
  const { data } = useBackend<Data>();
  const text = locale.commissions;
  const commissions = data.commissions || [];
  const exports = data.exports || [];
  return (
    <div className="RmhTavern__stack">
      <CommissionList
        locale={locale}
        mark="town"
        title={text.town}
        hint={text.townHint}
        empty={text.townNone}
        commissions={commissions.filter((entry) => !!entry.town)}
      />
      <CommissionList
        locale={locale}
        mark="people"
        title={text.people}
        hint={text.peopleHint}
        empty={text.peopleNone}
        commissions={commissions.filter((entry) => !entry.town)}
      />
      <Section title={text.sent} data-guide="sent">
        <div className="RmhTavern__hint">{text.sentHint}</div>
        {exports.length ? (
          exports.map((entry) => (
            <div key={entry.id} className="RmhTavern__event">
              <span className="RmhTavern__eventTime">{entry.time}</span>
              <span className="RmhTavern__eventDot RmhTavern__eventDot--plum" />
              <span className="RmhTavern__eventText">
                {capitalize(pickName(locale, entry.name, entry.name_ru))},{' '}
                {locale.formatAmount(entry.amount, !!entry.drink)} ·{' '}
                {pickName(locale, entry.customer, entry.customer_ru)}
              </span>
            </div>
          ))
        ) : (
          <div className="RmhTavern__hint">{text.sentNone}</div>
        )}
      </Section>
    </div>
  );
};
