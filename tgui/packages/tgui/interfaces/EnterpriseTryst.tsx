import { useLocale } from './EnterpriseLedger/locale';
import { EnterpriseTrystView } from './EnterpriseLedger/TrystView';

export const EnterpriseTryst = () => {
  return <EnterpriseTrystView locale={useLocale()} />;
};
