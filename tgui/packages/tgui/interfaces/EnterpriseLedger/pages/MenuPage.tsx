import { useState } from 'react';
import { Button, DmIcon, Icon, Input, NoticeBox } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { getActiveItems, MENU_DEPARTMENTS } from '../menu';
import { Empty } from '../parts';
import type {
  Data,
  Locale,
  MenuData,
  MenuDepartment,
  MenuItem,
  PageProps,
} from '../types';
import { useIconRefs } from '../useIconRefs';

const ICON_SIZE = '32px';
const DEFAULT_DRINK_COLOR = '#b8863b';

const DEPARTMENT_ICONS: Record<MenuDepartment, string> = {
  kitchen: 'drumstick-bite',
  bar: 'beer-mug-empty',
};

type Toggle = (id: number, listed: boolean) => void;

const byPriceUp = (a: MenuItem, b: MenuItem) =>
  a.price - b.price || a.name.localeCompare(b.name);

const byPriceDown = (a: MenuItem, b: MenuItem) =>
  b.price - a.price || a.name.localeCompare(b.name);

const ItemIcon = (props: { item: MenuItem }) => {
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

const CardLine = (props: {
  locale: Locale;
  item: MenuItem;
  asleep: boolean;
  onToggle: Toggle;
}) => {
  const { locale, item, asleep, onToggle } = props;
  return (
    <div
      className={classes([
        'RmhTavern__dish',
        asleep && 'RmhTavern__dish--asleep',
      ])}
      title={asleep ? locale.menu.asleep : undefined}
    >
      <span className="RmhTavern__dishName">{item.name}</span>
      <span className="RmhTavern__dishDots" />
      <span className="RmhTavern__dishPrice">{item.price}</span>
      <Button
        className="RmhTavern__dishRemove"
        color="transparent"
        icon="xmark"
        tooltip={locale.menu.remove}
        onClick={() => onToggle(item.id, false)}
      />
    </div>
  );
};

const CardSection = (props: {
  locale: Locale;
  department: MenuDepartment;
  items: MenuItem[];
  menu: MenuData;
  onToggle: Toggle;
  onClear: (department: MenuDepartment) => void;
}) => {
  const { locale, department, items, menu, onToggle, onClear } = props;
  const listed = items
    .filter((item) => menu.listed[department].includes(item.id))
    .sort(byPriceUp);
  const missing = menu.minimum - getActiveItems(items, menu, department).length;
  return (
    <section className="RmhTavern__course">
      <div className="RmhTavern__courseHead">
        <h2>{locale.menu.departments[department]}</h2>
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
      </div>
      {listed.map((item) => (
        <CardLine
          key={item.id}
          locale={locale}
          item={item}
          asleep={item.tier > menu.max_tier}
          onToggle={onToggle}
        />
      ))}
      <div className="RmhTavern__courseNote">
        {missing > 0 ? locale.formatMenuMissing(missing) : locale.menu.followed}
      </div>
    </section>
  );
};

const CatalogueRow = (props: {
  item: MenuItem;
  listed: boolean;
  onToggle: Toggle;
}) => {
  const { item, listed, onToggle } = props;
  return (
    <Button
      className={classes([
        'RmhTavern__offer',
        listed && 'RmhTavern__offer--listed',
      ])}
      color="transparent"
      onClick={() => onToggle(item.id, !listed)}
    >
      <ItemIcon item={item} />
      <span className="RmhTavern__offerName">{item.name}</span>
      <span className="RmhTavern__offerPrice">{item.price}</span>
      <Icon className="RmhTavern__offerMark" name={listed ? 'check' : 'plus'} />
    </Button>
  );
};

const CatalogueTier = (props: {
  locale: Locale;
  department: MenuDepartment;
  tier: number;
  items: MenuItem[];
  menu: MenuData;
  onToggle: Toggle;
}) => {
  const { locale, department, tier, items, menu, onToggle } = props;
  const locked = tier > menu.max_tier;
  return (
    <div className="RmhTavern__tierBlock">
      <div className="RmhTavern__tierHead">
        {locked && <Icon name="lock" />}
        <span className="RmhTavern__tierName">
          {locale.menu.tiers[department][tier]}
        </span>
        <span className="RmhTavern__hint">
          {locked
            ? locale.formatMenuLocked(
                items.length,
                locale.roman[tier] || `${tier}`,
              )
            : locale.formatMenuTier(tier)}
        </span>
      </div>
      {!locked && (
        <div className="RmhTavern__offers">
          {items.map((item) => (
            <CatalogueRow
              key={item.id}
              item={item}
              listed={menu.listed[department].includes(item.id)}
              onToggle={onToggle}
            />
          ))}
        </div>
      )}
    </div>
  );
};

export const MenuPage = (props: PageProps) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const [department, setDepartment] = useState<MenuDepartment>('kitchen');
  const [search, setSearch] = useState('');
  useIconRefs();
  const menu = data.menu;
  const items = data.menu_items || [];

  if (!menu) {
    return <NoticeBox>{locale.labels.sectionInProgress}</NoticeBox>;
  }

  const onToggle: Toggle = (id, listed) => act('menu_set', { id, listed });
  const onClear = (cleared: MenuDepartment) =>
    act('menu_clear', { department: cleared });
  const wanted = search.trim().toLowerCase();
  const offered = items.filter(
    (item) =>
      item.department === department &&
      (!wanted || item.name.toLowerCase().includes(wanted)),
  );
  const tiers = [...new Set(offered.map((item) => item.tier))].sort((a, b) =>
    a > menu.max_tier || b > menu.max_tier ? a - b : b - a,
  );

  return (
    <div className="RmhTavern__menu">
      <aside className="RmhTavern__menuCard">
        <div className="RmhTavern__menuTitle">{locale.menu.cardTitle}</div>
        {MENU_DEPARTMENTS.map((id) => (
          <CardSection
            key={id}
            locale={locale}
            department={id}
            items={items}
            menu={menu}
            onToggle={onToggle}
            onClear={onClear}
          />
        ))}
      </aside>
      <div className="RmhTavern__catalogue">
        <div className="RmhTavern__catalogueTools">
          {MENU_DEPARTMENTS.map((id) => (
            <Button
              key={id}
              icon={DEPARTMENT_ICONS[id]}
              selected={id === department}
              onClick={() => setDepartment(id)}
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
        <div className="RmhTavern__hint">
          {department === 'bar'
            ? locale.formatMenuBarHint(menu.portion)
            : locale.menu.kitchenHint}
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
              onToggle={onToggle}
            />
          ))}
        </div>
      </div>
    </div>
  );
};
