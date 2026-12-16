import type { Locale } from './types';

export const pickName = (
  locale: Locale,
  name: string | null | undefined,
  russian: string | null | undefined,
) => (locale.language === 'ru' && russian) || name || '';

export const capitalize = (text: string) =>
  text.charAt(0).toUpperCase() + text.slice(1);
