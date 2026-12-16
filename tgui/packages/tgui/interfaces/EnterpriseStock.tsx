import { useLocale } from './EnterpriseLedger/locale';
import { EnterpriseStockView } from './EnterpriseLedger/StockView';

export const EnterpriseStock = () => {
  return <EnterpriseStockView locale={useLocale()} />;
};
