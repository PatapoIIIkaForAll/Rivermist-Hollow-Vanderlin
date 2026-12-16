import { useLocale } from './EnterpriseLedger/locale';
import { EnterpriseRoomView } from './EnterpriseLedger/RoomView';

export const EnterpriseRoom = () => {
  return <EnterpriseRoomView locale={useLocale()} />;
};
