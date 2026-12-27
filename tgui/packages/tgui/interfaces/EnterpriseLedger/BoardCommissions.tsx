import { useState } from 'react';
import { Box, Button, TimeDisplay } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { ItemName } from './ItemName';
import { AmountInput, DishPicker } from './parts';
import type { CommissionInfo, MenuDepartment } from './types';

export type CatalogueItem = {
  id: number;
  department: MenuDepartment;
  name: string;
  name_ru: string | null;
  price: number;
};

export type RequestLimits = { count: number; reward: number; portion: number };

const DECISECONDS_IN_MINUTE = 600;

const STRINGS = {
  en: {
    orderTitle: 'Order something',
    what: 'A dish or a drink',
    count: 'How many',
    portions: 'Portions',
    pay: 'I pay in advance',
    order: 'Order',
    own: 'Already ordered',
    list: 'Orders and requests',
    none: 'Nobody has asked for anything yet.',
    units: 'ligulae',
    pieces: 'pcs',
    reward: 'Reward',
    done: 'Done',
    give: 'Hand in',
    take: 'Pick up',
    tip: (most: number) => `A tip, up to ${most}:`,
    cancel: 'Call off',
    ready: 'Ready',
    left: (minutes: number) => `${minutes} min left`,
    of: 'of',
  },
  ru: {
    orderTitle: 'Заказать',
    what: 'Блюдо или напиток',
    count: 'Сколько',
    portions: 'Порций',
    pay: 'Плачу вперёд',
    order: 'Заказать',
    own: 'Уже заказано',
    list: 'Заказы и просьбы',
    none: 'Пока никто ничего не просит.',
    units: 'ед.',
    pieces: 'шт.',
    reward: 'Награда',
    done: 'Сдано',
    give: 'Сдать',
    take: 'Забрать',
    tip: (most: number) => `Чаевые, до ${most}:`,
    cancel: 'Отменить',
    ready: 'Готово',
    left: (minutes: number) => `ещё ${minutes} мин`,
    of: 'из',
  },
};

type Texts = (typeof STRINGS)['en'];

const RequestForm = (props: {
  t: Texts;
  catalogue: CatalogueItem[];
  limits: RequestLimits;
}) => {
  const { t, catalogue, limits } = props;
  const { act } = useBackend();
  const [picked, setPicked] = useState<number | null>(null);
  const [count, setCount] = useState(1);
  const [reward, setReward] = useState(0);
  const item = catalogue.find((entry) => entry.id === picked);
  const least = item ? item.price * count : 0;
  const pay = Math.max(reward, least);
  return (
    <div className="QuestBoard__HistoryRow">
      <div className="QuestBoard__HistoryTitle">{t.orderTitle}</div>
      <div className="QuestBoard__Request">
        <DishPicker
          width="18em"
          dishes={catalogue}
          picked={picked}
          placeholder={t.what}
          onPicked={setPicked}
        />
        <span>{item?.department === 'bar' ? t.portions : t.count}:</span>
        <AmountInput
          width="4em"
          min={1}
          max={limits.count}
          value={count}
          onChange={setCount}
        />
        <span>{t.pay}:</span>
        <AmountInput
          width="5em"
          min={least}
          max={Math.max(limits.reward, least)}
          value={pay}
          onChange={setReward}
        />
        <Button
          icon="feather"
          disabled={!item}
          onClick={() =>
            act('commission_ask', { id: picked, count, reward: pay })
          }
        >
          {t.order}
        </Button>
      </div>
    </div>
  );
};

const PickUp = (props: { t: Texts; commission: CommissionInfo }) => {
  const { t, commission } = props;
  const { act } = useBackend();
  const [asked, setAsked] = useState(0);
  const most = commission.tip_max;
  const tip = Math.min(asked, most);
  return (
    <div className="QuestBoard__Request">
      {!!most && (
        <>
          <span>{t.tip(most)}</span>
          <AmountInput width="4em" max={most} value={tip} onChange={setAsked} />
        </>
      )}
      <Button
        icon="basket-shopping"
        onClick={() => act('commission_take', { id: commission.id, tip })}
      >
        {t.take}
      </Button>
    </div>
  );
};

const CommissionRow = (props: {
  t: Texts;
  russian: boolean;
  commission: CommissionInfo;
  canGive: boolean;
}) => {
  const { t, russian, commission, canGive } = props;
  const { act } = useBackend();
  const unit = commission.drink ? t.units : t.pieces;
  const send = (action: string) => act(action, { id: commission.id });
  return (
    <div className="QuestBoard__HistoryRow">
      <div className="QuestBoard__HistoryTitle">
        <ItemName name={commission.name} translated={commission.name_ru} />,{' '}
        {commission.amount} {unit}
      </div>
      <Box>
        {russian ? commission.customer_ru : commission.customer} · {t.reward}:{' '}
        {commission.reward}
      </Box>
      <Box>
        {t.done}: {commission.given} {t.of} {commission.amount} ·{' '}
        {commission.ready ? (
          t.ready
        ) : (
          <TimeDisplay
            auto="down"
            value={commission.left}
            format={(value) => t.left(Math.ceil(value / DECISECONDS_IN_MINUTE))}
          />
        )}
      </Box>
      <Box mt={0.5}>
        {canGive && !commission.ready && (
          <Button icon="hand-holding" onClick={() => send('commission_give')}>
            {t.give}
          </Button>
        )}
        {!!commission.mine && !!commission.ready && (
          <PickUp t={t} commission={commission} />
        )}
        {!!commission.mine && !commission.ready && !commission.given && (
          <Button icon="xmark" onClick={() => send('commission_cancel')}>
            {t.cancel}
          </Button>
        )}
      </Box>
    </div>
  );
};

export const BoardCommissions = (props: {
  lang: 'en' | 'ru';
  commissions: CommissionInfo[];
  catalogue: CatalogueItem[];
  limits: RequestLimits;
  canGive: BooleanLike;
}) => {
  const { lang, commissions, catalogue, limits, canGive } = props;
  const russian = lang === 'ru';
  const t = STRINGS[russian ? 'ru' : 'en'];
  const ordered = commissions.some((commission) => !!commission.mine);
  return (
    <div className="QuestBoard__HistoryList">
      {ordered ? (
        <div className="QuestBoard__HistoryRow">
          <div className="QuestBoard__HistoryTitle">{t.own}</div>
        </div>
      ) : (
        <RequestForm t={t} catalogue={catalogue} limits={limits} />
      )}
      <div className="QuestBoard__HistoryTitle">{t.list}</div>
      {!commissions.length && <Box className="QuestBoard__Empty">{t.none}</Box>}
      {commissions.map((commission) => (
        <CommissionRow
          key={commission.id}
          t={t}
          russian={russian}
          commission={commission}
          canGive={!!canGive}
        />
      ))}
    </div>
  );
};
