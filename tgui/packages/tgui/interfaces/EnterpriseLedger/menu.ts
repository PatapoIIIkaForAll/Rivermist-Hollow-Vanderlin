import type { MenuData, MenuDepartment, MenuItem } from './types';

export const MENU_DEPARTMENTS: MenuDepartment[] = ['kitchen', 'bar'];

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
