import '../../styles/interfaces/RmhTavern.scss';

import { type ReactNode, useRef, useState } from 'react';
import {
  Box,
  Button,
  DmIcon,
  Icon,
  NumberInput,
  Section,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { Guide } from './Guide';
import { ItemName } from './ItemName';
import { Chip, Meter, Tier } from './parts';
import type { KegData, KegDrink, Locale, StockData, StockEntry } from './types';
import { useIconRefs } from './useIconRefs';

const ICON_SIZE = '32px';

const getDrinkCost = (amount: number, price: number, share: number) =>
  price > 0 ? Math.max(Math.ceil((amount * price * share) / 100 - 0.01), 0) : 0;

const Fact = (props: {
  label: string;
  value: ReactNode;
  meter?: { value: number; max: number };
}) => (
  <div className="RmhTavern__fact">
    <div className="RmhTavern__overline">{props.label}</div>
    <div className="RmhTavern__factValue">{props.value}</div>
    {!!props.meter && (
      <Meter value={props.meter.value} max={props.meter.max} tone="gold" />
    )}
  </div>
);

type KegRowProps = {
  locale: Locale;
  drink: KegDrink;
  canDraw: boolean;
  share: number;
  funds: number;
  kegVolume: number;
  onPour: (id: string, amount: number) => void;
};

const KegRow = (props: KegRowProps) => {
  const { locale, drink, canDraw, share, funds, kegVolume, onPour } = props;
  const limit = Math.max(1, Math.floor(Math.min(drink.amount, kegVolume)));
  const [amount, setAmount] = useState(limit);
  const shown = Math.min(amount, limit);
  const cost = getDrinkCost(shown, drink.price, share);

  return (
    <div className="RmhTavern__line">
      <Icon name="wine-glass" color="label" />
      <span className="RmhTavern__lineText">
        <ItemName name={drink.name} translated={drink.name_ru} />
        {!!drink.custom && (
          <Box inline ml={0.5}>
            <Chip tone="plum">{locale.kegs.other}</Chip>
          </Box>
        )}
      </span>
      <Box color="label">{locale.formatUnits(drink.amount)}</Box>
      {canDraw && (
        <>
          <NumberInput
            value={shown}
            minValue={1}
            maxValue={limit}
            step={1}
            width="4.5em"
            onChange={(value) => setAmount(value)}
          />
          <Button
            className={cost ? undefined : 'RmhTavern__cta'}
            icon={cost ? 'coins' : 'fill-drip'}
            disabled={cost > funds}
            onClick={() => onPour(drink.id, shown)}
          >
            {cost ? locale.formatDrinkCost(cost) : locale.kegs.fill}
          </Button>
        </>
      )}
    </div>
  );
};

type KegSectionProps = {
  locale: Locale;
  kegs: KegData;
};

const KegSection = (props: KegSectionProps) => {
  const { locale, kegs } = props;
  const { act } = useBackend<StockData>();
  const drinks = kegs.drinks || [];
  const staff = !!kegs.staff;
  const pour = (id: string, amount: number) => act('fill_keg', { id, amount });
  const water: KegDrink = {
    id: kegs.water_id,
    name: locale.kegs.water,
    amount: kegs.water,
    custom: 0,
    price: 0,
  };
  const rowProps = {
    locale,
    share: kegs.share,
    funds: kegs.funds,
    kegVolume: kegs.keg_volume,
    onPour: pour,
  };

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__facts">
        <Fact
          label={locale.kegs.stored}
          value={`${kegs.stored} / ${kegs.keg_cap}`}
          meter={{ value: kegs.stored, max: kegs.keg_cap }}
        />
        <Fact
          label={locale.kegs.volume}
          value={`${kegs.volume} / ${kegs.volume_cap}`}
          meter={{ value: kegs.volume, max: kegs.volume_cap }}
        />
        <Fact
          label={locale.kegs.custom}
          value={`${kegs.custom} / ${kegs.custom_cap}`}
          meter={{ value: kegs.custom, max: kegs.custom_cap }}
        />
        <Fact
          label={locale.kegs.water}
          value={`${kegs.water} / ${kegs.water_cap}`}
          meter={{ value: kegs.water, max: kegs.water_cap }}
        />
        {staff && (
          <Fact
            label={locale.kegs.share}
            value={locale.formatShare(kegs.share)}
          />
        )}
        {staff && <Fact label={locale.kegs.funds} value={kegs.funds} />}
      </div>
      <Section
        title={locale.kegs.title}
        data-guide="kegs"
        buttons={
          <>
            <Button icon="arrow-down" onClick={() => act('store_keg')}>
              {locale.kegs.store}
            </Button>
            <Button
              icon="arrow-up"
              disabled={!kegs.stored}
              onClick={() => act('take_keg')}
            >
              {locale.kegs.takeEmpty}
            </Button>
          </>
        }
      >
        {!!kegs.water && (
          <KegRow key={water.id} drink={water} canDraw {...rowProps} />
        )}
        {!drinks.length && <Box color="label">{locale.kegs.empty}</Box>}
        {drinks.map((drink) => (
          <KegRow key={drink.id} drink={drink} canDraw={staff} {...rowProps} />
        ))}
      </Section>
    </div>
  );
};

type StockRowProps = {
  locale: Locale;
  entry: StockEntry;
  cap: number;
  canBuy: boolean;
  funds: number;
  onBuy: (id: string) => void;
};

const StockRow = (props: StockRowProps) => {
  const { locale, entry, cap, canBuy, funds, onBuy } = props;
  const fallback = <Icon name="cube" size={1.3} color="label" />;

  return (
    <div className="RmhTavern__line">
      <span className="RmhTavern__icon32">
        {entry.icon ? (
          <DmIcon
            icon={entry.icon}
            icon_state={entry.icon_state || ''}
            width={ICON_SIZE}
            height={ICON_SIZE}
            fallback={fallback}
          />
        ) : (
          fallback
        )}
      </span>
      <div className="RmhTavern__lineText">
        <div>
          <ItemName name={entry.name} translated={entry.name_ru} />
        </div>
        <Meter value={entry.amount} max={cap} />
      </div>
      <Box color="label" textAlign="right">
        {entry.amount} / {cap}
        <Box fontSize="0.85em">
          {locale.stock.price}: {entry.price}
        </Box>
      </Box>
      {canBuy && (
        <Button
          icon="coins"
          disabled={funds < entry.buyout}
          onClick={() => onBuy(entry.id)}
        >
          {locale.formatBuy(entry.buyout)}
        </Button>
      )}
    </div>
  );
};

const GoodsView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<StockData>();
  const entries = data.entries || [];
  const buy = (id: string) => act('buy', { id });

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__facts">
        <Fact
          label={locale.stock.capacity}
          value={locale.formatCapacity(data.cap)}
        />
        {!!data.can_buy && (
          <Fact label={locale.stock.funds} value={data.funds} />
        )}
      </div>
      <Section title={locale.stock.title} data-guide="goods">
        {!entries.length && <Box color="label">{locale.stock.empty}</Box>}
        {entries.map((entry) => (
          <StockRow
            key={entry.id}
            locale={locale}
            entry={entry}
            cap={data.cap}
            canBuy={!!data.can_buy}
            funds={data.funds}
            onBuy={buy}
          />
        ))}
      </Section>
    </div>
  );
};

export const EnterpriseStockView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { data } = useBackend<StockData>();
  const [guided, setGuided] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);
  useIconRefs();
  const kegs = data.kegs;
  const enterpriseName =
    locale.enterpriseNames[data.enterprise] || data.enterprise;
  const title = kegs ? locale.kegs.title : locale.stock.title;

  return (
    <Window
      title={`${title}: ${enterpriseName}`}
      width={580}
      height={kegs ? 660 : 520}
      theme="rmh-tavern"
    >
      <Window.Content>
        <div className="RmhTavern RmhTavern--window" ref={rootRef}>
          <div className="RmhTavern__windowHead">
            <span className="RmhTavern__sigil">
              <Icon name={kegs ? 'wine-bottle' : 'box'} />
            </span>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div className="RmhTavern__overline">{enterpriseName}</div>
              <div className="RmhTavern__brandName">{title}</div>
            </div>
            <Tier level={data.level}>
              {locale.levelNames[data.level] || data.level}
            </Tier>
            <Button
              className="RmhTavern__guideOpen"
              icon="question"
              tooltip={locale.guide.open}
              tooltipPosition="bottom-end"
              onClick={() => setGuided(true)}
            />
          </div>
          <div className="RmhTavern__windowBody">
            {kegs ? (
              <KegSection locale={locale} kegs={kegs} />
            ) : (
              <GoodsView locale={locale} />
            )}
          </div>
          {guided && (
            <Guide
              locale={locale}
              steps={locale.guide.steps[kegs ? 'kegs' : 'stock']}
              rootRef={rootRef}
              onClose={() => setGuided(false)}
            />
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
