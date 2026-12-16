import { useLocale } from './locale';
import { EnterpriseLedgerView } from './View';

export const EnterpriseLedger = () => {
  return <EnterpriseLedgerView locale={useLocale()} />;
};
