import { useLocale } from './EnterpriseLedger/locale';
import { EnterpriseSaleView } from './EnterpriseLedger/SaleView';

export const EnterpriseMenu = () => {
  return <EnterpriseSaleView locale={useLocale()} />;
};
