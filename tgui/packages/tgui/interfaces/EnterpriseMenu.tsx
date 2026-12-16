import locale from './EnterpriseLedger/i18n.en';
import { EnterpriseSaleView } from './EnterpriseLedger/SaleView';

export const EnterpriseMenu = () => {
  return <EnterpriseSaleView locale={locale} />;
};
