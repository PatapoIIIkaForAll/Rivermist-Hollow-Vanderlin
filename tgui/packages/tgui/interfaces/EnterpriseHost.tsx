import { EnterpriseHostView } from './EnterpriseLedger/HostView';
import { useLocale } from './EnterpriseLedger/locale';

export const EnterpriseHost = () => {
  return <EnterpriseHostView locale={useLocale()} />;
};
