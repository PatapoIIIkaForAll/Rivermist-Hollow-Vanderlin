import { capitalize } from './names';
import type { MenuData, MenuDepartment, MenuItem } from './types';

export const MENU_DEPARTMENTS: MenuDepartment[] = ['kitchen', 'bar'];

export type PricedItem = MenuItem & {
  label: string;
  markup: number;
  price: number;
};

export const getPricedItems = (
  items: MenuItem[],
  menu: MenuData,
): PricedItem[] =>
  items.map((item) => {
    const markup = menu.markups?.[item.id] ?? menu.markup_fair;
    return {
      ...item,
      label: capitalize(item.name),
      markup,
      price: Math.max(Math.round((item.base * markup) / 100), 1),
    };
  });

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
) => items.filter((item) => menu.listed[department].includes(item.id));

export const getFreePlaces = (
  items: MenuItem[],
  menu: MenuData,
  department: MenuDepartment,
) => Math.max(menu.places - getActiveItems(items, menu, department).length, 0);

export const getUnsetDepartments = (
  items: MenuItem[],
  menu: MenuData | null | undefined,
) =>
  menu
    ? menu.departments.filter(
        (department) => getFreePlaces(items, menu, department) > 0,
      )
    : [];
