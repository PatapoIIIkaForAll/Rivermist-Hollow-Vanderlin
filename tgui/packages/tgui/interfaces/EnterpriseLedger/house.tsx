import { useState } from 'react';
import { Button, NumberInput, Section } from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { Data, Locale } from './types';

const CASH_STEP = 10;

export const OpenToggle = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const house = data.house;
  const text = locale.house;
  if (!house) {
    return null;
  }
  const toggle = (open: boolean) => act('set_open', { open: open ? 1 : 0 });
  if (!house.open) {
    return (
      <Button
        className="RmhTavern__openToggle"
        icon="door-closed"
        color="bad"
        disabled={!data.can_manage}
        tooltip={data.can_manage ? text.openIt : undefined}
        tooltipPosition="bottom"
        onClick={() => toggle(true)}
      >
        {text.closed}
      </Button>
    );
  }
  return (
    <Button.Confirm
      className="RmhTavern__openToggle"
      icon={data.guests?.open ? 'door-open' : 'lock'}
      color={data.guests?.open ? 'good' : 'average'}
      disabled={!data.can_manage}
      confirmContent={text.closeConfirm}
      tooltip={data.can_manage ? text.closeIt : undefined}
      tooltipPosition="bottom"
      onClick={() => toggle(false)}
    >
      {data.guests?.open ? text.open : locale.guests.entranceClosed}
    </Button.Confirm>
  );
};

export const Zones = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const text = locale.house;
  const zones = data.house?.zones || [];
  return (
    <Section title={text.doors} data-guide="zones">
      <div className="RmhTavern__hint">{text.doorsHint}</div>
      <div className="RmhTavern__zones">
        {zones.map((zone) => (
          <Button
            key={zone.id}
            icon={zone.open ? 'check' : 'ban'}
            selected={!!zone.open}
            disabled={!data.can_manage}
            tooltip={zone.open ? undefined : text.zoneClosed}
            onClick={() =>
              act('set_zone', { zone: zone.id, open: zone.open ? 0 : 1 })
            }
          >
            {text.zones[zone.id] || zone.id}
          </Button>
        ))}
      </div>
    </Section>
  );
};

export const Cash = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const [amount, setAmount] = useState(100);
  const text = locale.house;
  const house = data.house;
  const most = data.book_balance;
  const taken = Math.min(amount, most);
  return (
    <Section title={text.cash} data-guide="cash">
      <div className="RmhTavern__cash">
        <div className="RmhTavern__cashValue">{most}</div>
        {!!house?.can_withdraw && (
          <>
            <NumberInput
              width="6em"
              minValue={0}
              maxValue={most}
              step={CASH_STEP}
              value={taken}
              onChange={setAmount}
            />
            <Button
              icon="hand-holding-dollar"
              disabled={!taken}
              onClick={() => act('withdraw', { amount: taken })}
            >
              {text.take}
            </Button>
            <Button.Confirm
              icon="sack-dollar"
              disabled={!most}
              onClick={() => act('withdraw', { amount: most })}
            >
              {text.takeAll}
            </Button.Confirm>
          </>
        )}
      </div>
      <div className="RmhTavern__hint">{text.cashHint}</div>
      {!!house && (
        <div className="RmhTavern__hint">{locale.formatTax(house.tax)}</div>
      )}
    </Section>
  );
};
