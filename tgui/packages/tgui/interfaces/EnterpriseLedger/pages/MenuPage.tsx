import { useState } from 'react';
import {
  Button,
  DmIcon,
  Icon,
  Input,
  NoticeBox,
  Slider,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { ItemName, useTranslation } from '../ItemName';
import {
  getFreePlaces,
  getMarkupMood,
  getPricedItems,
  type PricedItem,
} from '../menu';
import { Empty } from '../parts';
import type {
  Data,
  Locale,
  MenuData,
  MenuDepartment,
  PageProps,
} from '../types';
import { useIconRefs } from '../useIconRefs';

const ICON_SIZE = '32px';
const DEFAULT_DRINK_COLOR = '#b8863b';
const MARKUP_STEP_PIXELS = 22;

const DEPARTMENT_ICONS: Record<MenuDepartment, string> = {
  kitchen: 'drumstick-bite',
  bar: 'beer-mug-empty',
};

type Toggle = (id: number, listed: boolean) => void;
type SetMarkup = (target: number | MenuDepartment, value: number) => void;

const byPriceUp = (a: PricedItem, b: PricedItem) =>
  a.price - b.price || a.label.localeCompare(b.label);

const byPriceDown = (a: PricedItem, b: PricedItem) =>
  b.price - a.price || a.label.localeCompare(b.label);

const ItemIcon = (props: { item: PricedItem }) => {
  const { item } = props;
  if (item.department === 'bar') {
    return (
      <span className="RmhTavern__icon32">
        <span
          className="RmhTavern__glass"
          style={{ color: item.color || DEFAULT_DRINK_COLOR }}
        />
      </span>
    );
  }
  const fallback = <Icon name="utensils" color="label" />;
  return (
    <span className="RmhTavern__icon32">
      {item.icon ? (
        <DmIcon
          icon={item.icon}
          icon_state={item.icon_state || ''}
          width={ICON_SIZE}
          height={ICON_SIZE}
          fallback={fallback}
        />
      ) : (
        fallback
      )}
    </span>
  );
};

const MarkupSlider = (props: {
  locale: Locale;
  menu: MenuData;
  value: number;
  onChange: (value: number) => void;
}) => {
  const { locale, menu, value, onChange } = props;
  const mood = getMarkupMood(menu, value);
  const notes = {
    cheap: locale.menu.markupCheap,
    fair: locale.menu.markupFair,
    dear: locale.menu.markupDear,
  };
  return (
    <div className={`RmhTavern__markup RmhTavern__markup--${mood}`}>
      <Slider
        minValue={menu.markup_min}
        maxValue={menu.markup_max}
        step={menu.markup_step}
        stepPixelSize={MARKUP_STEP_PIXELS}
        value={value}
        format={locale.formatMarkup}
        onChange={(_, next) => onChange(next)}
      />
      <div className="RmhTavern__markupNote">{notes[mood]}</div>
    </div>
  );
};

const CardLine = (props: {
  locale: Locale;
  item: PricedItem;
  menu: MenuData;
  canPrice: boolean;
  open: boolean;
  onOpen: () => void;
  onToggle: Toggle;
  onMarkup: SetMarkup;
}) => {
  const { locale, item, menu, canPrice, open, onOpen, onToggle, onMarkup } =
    props;
  const mood = getMarkupMood(menu, item.markup);
  return (
    <>
      <div className="RmhTavern__dish">
        <span className="RmhTavern__dishName">
          <ItemName name={item.name} translated={item.name_ru} />
        </span>
        <span className="RmhTavern__dishDots" />
        {canPrice ? (
          <Button
            className={`RmhTavern__dishPrice RmhTavern__dishPrice--${mood}`}
            color="transparent"
            tooltip={`${locale.menu.markup}: ${locale.formatMarkup(item.markup)}`}
            onClick={onOpen}
          >
            {item.price}
          </Button>
        ) : (
          <span>{item.price}</span>
        )}
        <Button
          className="RmhTavern__dishRemove"
          color="transparent"
          icon="xmark"
          tooltip={locale.menu.remove}
          onClick={() => onToggle(item.id, false)}
        />
      </div>
      {open && canPrice && (
        <MarkupSlider
          locale={locale}
          menu={menu}
          value={item.markup}
          onChange={(value) => onMarkup(item.id, value)}
        />
      )}
    </>
  );
};

const CardSection = (props: {
  locale: Locale;
  department: MenuDepartment;
  items: PricedItem[];
  menu: MenuData;
  canPrice: boolean;
  onToggle: Toggle;
  onMarkup: SetMarkup;
  onClear: (department: MenuDepartment) => void;
  onReady: (department: MenuDepartment) => void;
}) => {
  const {
    locale,
    department,
    items,
    menu,
    canPrice,
    onToggle,
    onMarkup,
    onClear,
    onReady,
  } = props;
  const [opened, setOpened] = useState<number | MenuDepartment | null>(null);
  const listed = items
    .filter((item) => menu.listed[department].includes(item.id))
    .sort(byPriceUp);
  const free = getFreePlaces(items, menu, department);
  const freeLines = Array.from(
    { length: free },
    (_, line) => menu.places - free + line + 1,
  );
  const [first] = listed;
  const shared =
    first && listed.every((item) => item.markup === first.markup)
      ? first.markup
      : menu.markup_fair;
  const toggleOpened = (target: number | MenuDepartment) =>
    setOpened(opened === target ? null : target);

  return (
    <section className="RmhTavern__course">
      <div className="RmhTavern__courseHead">
        <h2>{locale.menu.departments[department]}</h2>
        <span className="RmhTavern__coursePlaces" data-guide="places">
          {locale.formatMenuPlaces(menu.places - free, menu.places)}
        </span>
        <span>
          <Button
            className="RmhTavern__dishRemove"
            color="transparent"
            icon="clipboard-check"
            tooltip={locale.menu.ready}
            disabled={!free}
            data-guide="ready"
            onClick={() => onReady(department)}
          />
          {!!listed.length && canPrice && (
            <Button
              className="RmhTavern__dishRemove"
              color="transparent"
              icon="percent"
              tooltip={locale.menu.markupAll}
              data-guide="markup"
              onClick={() => toggleOpened(department)}
            />
          )}
          {!!listed.length && (
            <Button.Confirm
              className="RmhTavern__dishRemove"
              color="transparent"
              icon="trash"
              tooltip={locale.menu.clear}
              confirmContent={locale.menu.clearConfirm}
              onClick={() => onClear(department)}
            />
          )}
        </span>
      </div>
      {opened === department && canPrice && (
        <MarkupSlider
          locale={locale}
          menu={menu}
          value={shared}
          onChange={(value) => onMarkup(department, value)}
        />
      )}
      {listed.map((item) => (
        <CardLine
          key={item.id}
          locale={locale}
          item={item}
          menu={menu}
          canPrice={canPrice}
          open={opened === item.id}
          onOpen={() => toggleOpened(item.id)}
          onToggle={onToggle}
          onMarkup={onMarkup}
        />
      ))}
      {freeLines.map((place) => (
        <div key={place} className="RmhTavern__dish RmhTavern__dish--free">
          <span className="RmhTavern__dishDots" />
        </div>
      ))}
    </section>
  );
};

const CatalogueRow = (props: {
  item: PricedItem;
  listed: boolean;
  full: boolean;
  onToggle: Toggle;
}) => {
  const { item, listed, full, onToggle } = props;
  const translate = useTranslation();
  return (
    <Button
      className={classes([
        'RmhTavern__offer',
        listed && 'RmhTavern__offer--listed',
      ])}
      color="transparent"
      tooltip={translate(item.name, item.name_ru)}
      disabled={full && !listed}
      onClick={() => onToggle(item.id, !listed)}
    >
      <ItemIcon item={item} />
      <span className="RmhTavern__offerName">{item.label}</span>
      <span className="RmhTavern__offerPrice">{item.price}</span>
      <Icon className="RmhTavern__offerMark" name={listed ? 'check' : 'plus'} />
    </Button>
  );
};

const CatalogueTier = (props: {
  locale: Locale;
  department: MenuDepartment;
  tier: number;
  items: PricedItem[];
  menu: MenuData;
  full: boolean;
  onToggle: Toggle;
}) => {
  const { locale, department, tier, items, menu, full, onToggle } = props;
  return (
    <div className="RmhTavern__tierBlock">
      <div className="RmhTavern__tierHead">
        <span className="RmhTavern__tierName">
          {locale.menu.tiers[department][tier]}
        </span>
        <span className="RmhTavern__hint">{locale.formatMenuTier(tier)}</span>
      </div>
      <div className="RmhTavern__offers">
        {items.map((item) => (
          <CatalogueRow
            key={item.id}
            item={item}
            listed={menu.listed[department].includes(item.id)}
            full={full}
            onToggle={onToggle}
          />
        ))}
      </div>
    </div>
  );
};

export const MenuPage = (props: PageProps) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const [chosen, setChosen] = useState<MenuDepartment>('kitchen');
  const [search, setSearch] = useState('');
  useIconRefs();
  const menu = data.menu;

  if (!menu) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const departments = menu.departments;
  const department = departments.includes(chosen) ? chosen : departments[0];
  const items = getPricedItems(data.menu_items || [], menu);
  const onToggle: Toggle = (id, listed) => act('menu_set', { id, listed });
  const onMarkup: SetMarkup = (target, value) =>
    act(
      'menu_markup',
      typeof target === 'number'
        ? { id: target, value }
        : { department: target, value },
    );
  const onClear = (cleared: MenuDepartment) =>
    act('menu_clear', { department: cleared });
  const onReady = (filled: MenuDepartment) =>
    act('menu_ready', { department: filled });
  const full = !getFreePlaces(items, menu, department);
  const wanted = search.trim().toLowerCase();
  const offered = items.filter(
    (item) =>
      item.department === department &&
      (!wanted ||
        item.name.toLowerCase().includes(wanted) ||
        !!item.name_ru?.toLowerCase().includes(wanted)),
  );
  const tiers = [...new Set(offered.map((item) => item.tier))].sort(
    (a, b) => b - a,
  );

  return (
    <div className="RmhTavern__menu">
      <aside className="RmhTavern__menuCard">
        <div className="RmhTavern__menuTitle">{locale.menu.cardTitle}</div>
        {departments.map((id) => (
          <CardSection
            key={id}
            locale={locale}
            department={id}
            items={items}
            menu={menu}
            canPrice={!!data.can_manage && !!menu.markups}
            onToggle={onToggle}
            onMarkup={onMarkup}
            onClear={onClear}
            onReady={onReady}
          />
        ))}
      </aside>
      <div className="RmhTavern__catalogue">
        <div className="RmhTavern__catalogueTools">
          {departments.length > 1 &&
            departments.map((id) => (
              <Button
                key={id}
                icon={DEPARTMENT_ICONS[id]}
                selected={id === department}
                onClick={() => setChosen(id)}
              >
                {locale.menu.departments[id]}
              </Button>
            ))}
          <Input
            className="RmhTavern__catalogueSearch"
            placeholder={locale.menu.search}
            value={search}
            onChange={setSearch}
          />
        </div>
        <div className="RmhTavern__catalogueList">
          {!tiers.length && (
            <Empty icon="magnifying-glass">{locale.menu.nothing}</Empty>
          )}
          {tiers.map((tier) => (
            <CatalogueTier
              key={tier}
              locale={locale}
              department={department}
              tier={tier}
              items={offered
                .filter((item) => item.tier === tier)
                .sort(byPriceDown)}
              menu={menu}
              full={full}
              onToggle={onToggle}
            />
          ))}
        </div>
      </div>
    </div>
  );
};
