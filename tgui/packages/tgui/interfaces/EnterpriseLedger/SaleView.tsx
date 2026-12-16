import '../../styles/interfaces/RmhTavern.scss';

import { Button } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { MENU_DEPARTMENTS } from './menu';
import { capitalize, pickName } from './names';
import { Empty } from './parts';
import type { Locale, SaleData, SaleItem } from './types';

const SaleLine = (props: { locale: Locale; item: SaleItem }) => {
  const { locale, item } = props;
  const { act } = useBackend<SaleData>();
  const text = locale.sale;
  return (
    <div className="RmhTavern__dish">
      <span className="RmhTavern__dishName">
        {capitalize(pickName(locale, item.name, item.name_ru))}
      </span>
      <span className="RmhTavern__dishDots" />
      <span>{item.price}</span>
      <Button
        className="RmhTavern__saleOrder"
        disabled={!item.supply}
        tooltip={item.supply === 'cooked' ? text.cooked : undefined}
        onClick={() => act('order', { id: item.id })}
      >
        {item.supply ? text.order : text.none}
      </Button>
    </div>
  );
};

export const EnterpriseSaleView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { data } = useBackend<SaleData>();
  const items = data.items || [];
  const enterpriseName = locale.enterpriseNames[data.enterprise];
  return (
    <Window
      title={`${locale.sale.title}: ${enterpriseName || data.enterprise}`}
      width={420}
      height={560}
      theme="rmh-tavern"
    >
      <Window.Content>
        <div className="RmhTavern RmhTavern--window">
          <aside className="RmhTavern__menuCard RmhTavern__menuCard--alone">
            <div className="RmhTavern__menuTitle">{locale.sale.title}</div>
            <div className="RmhTavern__saleSeller">
              {locale.formatSeller(
                data.seller,
                locale.staff.roles[data.role] || data.role,
              )}
            </div>
            {!items.length && (
              <Empty icon="feather-pointed">{locale.sale.empty}</Empty>
            )}
            {MENU_DEPARTMENTS.map((department) => {
              const offered = items
                .filter((item) => item.department === department)
                .sort((a, b) => a.price - b.price);
              if (!offered.length) {
                return null;
              }
              return (
                <section key={department} className="RmhTavern__course">
                  <div className="RmhTavern__courseHead">
                    <h2>{locale.menu.departments[department]}</h2>
                  </div>
                  {offered.map((item) => (
                    <SaleLine key={item.id} locale={locale} item={item} />
                  ))}
                </section>
              );
            })}
          </aside>
        </div>
      </Window.Content>
    </Window>
  );
};
