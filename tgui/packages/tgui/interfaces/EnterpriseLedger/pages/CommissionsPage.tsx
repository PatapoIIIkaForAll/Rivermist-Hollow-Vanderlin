import type { ReactNode } from 'react';
import { Button, Icon, Section } from 'tgui-core/components';

import { useBackend } from '../../../backend';
import { ItemName } from '../ItemName';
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
          <ItemName name={commission.name} translated={commission.name_ru} />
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
        {locale.language === 'ru'
          ? commission.customer_ru
          : commission.customer}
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
  empty: ReactNode;
  commissions: CommissionInfo[];
}) => {
  const { locale, mark, title, empty, commissions } = props;
  return (
    <Section title={title} data-guide={mark}>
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
        empty={text.townNone}
        commissions={commissions.filter((entry) => !!entry.town)}
      />
      <CommissionList
        locale={locale}
        mark="people"
        title={text.people}
        empty={text.peopleNone}
        commissions={commissions.filter((entry) => !entry.town)}
      />
      <Section title={text.sent} data-guide="sent">
        {exports.length ? (
          exports.map((entry) => (
            <div key={entry.id} className="RmhTavern__event">
              <span className="RmhTavern__eventTime">{entry.time}</span>
              <span className="RmhTavern__eventDot RmhTavern__eventDot--plum" />
              <span className="RmhTavern__eventText">
                <ItemName name={entry.name} translated={entry.name_ru} />,{' '}
                {locale.formatAmount(entry.amount, !!entry.drink)} ·{' '}
                {locale.language === 'ru' ? entry.customer_ru : entry.customer}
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
