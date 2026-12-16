import { useBackend } from '../../backend';
import en from './i18n.en';
import ru from './i18n.ru';

export const useLocale = () => {
  const { data } = useBackend<{ language?: string }>();
  return data.language === 'ru' ? ru : en;
};
