import { capitalize, pickName } from './names';
import type { Locale, MenuData, MenuDepartment, MenuItem } from './types';

export const MENU_DEPARTMENTS: MenuDepartment[] = ['kitchen', 'bar'];

export type PricedItem = MenuItem & { label: string; markup: number };

export const getPricedItems = (
  locale: Locale,
  items: MenuItem[],
  menu: MenuData,
): PricedItem[] =>
  items.map((item, index) => ({
    ...item,
    label: capitalize(pickName(locale, item.name, item.name_ru)),
    price: menu.prices[index] ?? item.price,
    markup: menu.markups[item.id] ?? menu.markup_fair,
  }));

export type MarkupMood = 'cheap' | 'fair' | 'dear';

export const getMarkupMood = (menu: MenuData, markup: number): MarkupMood => {
  if (markup > menu.markup_dear) {
    return 'dear';
  }
  return markup < menu.markup_fair ? 'cheap' : 'fair';
};

export const getActiveItems = (
  items: MenuItem[],
  menu: MenuData,
  department: MenuDepartment,
) =>
  items.filter(
    (item) =>
      item.tier <= menu.max_tier && menu.listed[department].includes(item.id),
  );

export const getUnsetDepartments = (
  items: MenuItem[],
  menu: MenuData | null | undefined,
) =>
  menu
    ? MENU_DEPARTMENTS.filter(
        (department) =>
          getActiveItems(items, menu, department).length < menu.minimum,
      )
    : [];
