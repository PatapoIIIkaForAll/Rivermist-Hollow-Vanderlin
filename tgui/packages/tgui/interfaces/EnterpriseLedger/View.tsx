import '../../styles/interfaces/RmhTavern.scss';

import { type ComponentType, useRef, useState } from 'react';
import { Button, Icon, Tooltip } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { Guide } from './Guide';
import { OpenToggle } from './house';
import { CommissionsPage } from './pages/CommissionsPage';
import { DebugPage } from './pages/DebugPage';
import { GuestsPage } from './pages/GuestsPage';
import { MenuPage } from './pages/MenuPage';
import { OverviewPage } from './pages/OverviewPage';
import { PremisesPage } from './pages/PremisesPage';
import { PrestigePage } from './pages/PrestigePage';
import { ShiftsPage } from './pages/ShiftsPage';
import { StaffPage } from './pages/StaffPage';
import { Countdown, type Tone } from './parts';
import { getBadges } from './tasks';
import type { Data, DayData, DayPart, Locale, PageProps } from './types';

type PageDef = {
  icon: string;
  component: ComponentType<PageProps>;
};

const PAGES: Record<string, PageDef> = {
  overview: { icon: 'scroll', component: OverviewPage },
  guests: { icon: 'users', component: GuestsPage },
  menu: { icon: 'utensils', component: MenuPage },
  shifts: { icon: 'bell-concierge', component: ShiftsPage },
  staff: { icon: 'user-group', component: StaffPage },
  commissions: { icon: 'envelope-open-text', component: CommissionsPage },
  premises: { icon: 'map', component: PremisesPage },
  prestige: { icon: 'crown', component: PrestigePage },
  debug: { icon: 'bug', component: DebugPage },
};

const DAY_ICONS: Record<DayPart, string> = {
  dawn: 'cloud-sun',
  day: 'sun',
  dusk: 'cloud-moon',
  night: 'moon',
};

const FIXED_PAGES = ['premises', 'menu'];

type Badge = { count: number; tone: Tone };

type NavItemProps = {
  icon: string;
  label: string;
  active?: boolean;
  badge?: Badge;
  soon?: string;
  tooltip?: string;
  onClick?: () => void;
};

const NavItem = (props: NavItemProps) => {
  const { icon, label, active, badge, soon, tooltip, onClick } = props;
  return (
    <Button
      className={classes([
        'RmhTavern__navItem',
        active && 'RmhTavern__navItem--active',
        !!soon && 'RmhTavern__navItem--soon',
      ])}
      color="transparent"
      disabled={!!soon}
      tooltip={tooltip}
      tooltipPosition="right"
      onClick={onClick}
    >
      <Icon name={icon} />
      <span className="RmhTavern__navText">{label}</span>
      {soon ? (
        <span className="RmhTavern__soonTag">{soon}</span>
      ) : (
        !!badge?.count && (
          <span className={`RmhTavern__badge RmhTavern__badge--${badge.tone}`}>
            {badge.count}
          </span>
        )
      )}
    </Button>
  );
};

const getRoleLabel = (locale: Locale, data: Data) => {
  if (data.can_manage) {
    return locale.labels.roleManager;
  }
  if (data.is_staff) {
    return locale.labels.roleStaff;
  }
  return locale.labels.roleOutsider;
};

type SidebarProps = {
  locale: Locale;
  pages: string[];
  pageId: string;
  onSelect: (pageId: string) => void;
};

const Sidebar = (props: SidebarProps) => {
  const { locale, pages, pageId, onSelect } = props;
  const { data } = useBackend<Data>();
  const badges: Record<string, Badge> = getBadges(locale, data);
  const soon = data.soon_pages || [];
  const enterpriseName = locale.enterpriseNames[data.name] || data.name;
  const working = (data.shifts || [])
    .filter((shift) => shift.active)
    .map((shift) => locale.shifts.names[shift.id] || shift.id);

  return (
    <nav className="RmhTavern__side">
      <div className="RmhTavern__brand">
        <span className="RmhTavern__sigil">
          <Icon name="beer-mug-empty" />
        </span>
        <div>
          <div className="RmhTavern__brandName">{enterpriseName}</div>
          <div className="RmhTavern__brandSub">{locale.windowTitle}</div>
        </div>
      </div>
      <div className="RmhTavern__navLabel">{locale.nav.manage}</div>
      {pages.map((id) => (
        <NavItem
          key={id}
          icon={(PAGES[id] || PAGES.overview).icon}
          label={locale.pages[id] || id}
          active={id === pageId}
          badge={badges[id]}
          onClick={() => onSelect(id)}
        />
      ))}
      {!!soon.length && (
        <>
          <div className="RmhTavern__navLabel">{locale.nav.soon}</div>
          {soon.map((id) => (
            <NavItem
              key={id}
              icon="hourglass-half"
              label={locale.pages[id] || id}
              soon={locale.nav.soonTag}
              tooltip={locale.nav.soonHint}
            />
          ))}
        </>
      )}
      <div className="RmhTavern__sideFooter">
        <div className="RmhTavern__purse">
          <span className="RmhTavern__purseLabel">
            {locale.labels.bookBalance}
          </span>
          <span className="RmhTavern__purseValue">{data.book_balance}</span>
        </div>
        <div className="RmhTavern__purse">
          <span className="RmhTavern__purseLabel">
            {locale.labels.earnedToday}
          </span>
          <span className="RmhTavern__purseValue">{data.earned_today}</span>
        </div>
        <div className="RmhTavern__shift">
          <div>
            <div className="RmhTavern__purseLabel">
              {getRoleLabel(locale, data)}
            </div>
            <div>
              {locale.labels.shift}:{' '}
              {working.join(', ') || locale.labels.shiftInactive}
            </div>
          </div>
          {pages.includes('shifts') && (
            <Button
              compact
              icon="bell-concierge"
              tooltip={locale.labels.shiftOpen}
              onClick={() => onSelect('shifts')}
            />
          )}
        </div>
      </div>
    </nav>
  );
};

const DayChip = (props: { locale: Locale; day: DayData }) => {
  const { locale, day } = props;
  const hint = locale.dayHints[day.next];
  const chip = (
    <div className="RmhTavern__day">
      <Icon name={DAY_ICONS[day.part] || 'sun'} />
      <div>
        <div className="RmhTavern__dayPart">{locale.dayParts[day.part]}</div>
        <div className="RmhTavern__dayNext">
          <Countdown
            left={day.left}
            format={(clock) =>
              locale.formatDayLeft(locale.dayNext[day.next], clock)
            }
          />
        </div>
      </div>
    </div>
  );
  return hint ? (
    <Tooltip content={hint} position="bottom-end">
      {chip}
    </Tooltip>
  ) : (
    chip
  );
};

const Header = (props: {
  locale: Locale;
  pageId: string;
  onGuide: () => void;
}) => {
  const { locale, pageId, onGuide } = props;
  const { data } = useBackend<Data>();
  const enterpriseName = locale.enterpriseNames[data.name] || data.name;

  return (
    <header className="RmhTavern__header">
      <div>
        <div className="RmhTavern__overline">{enterpriseName}</div>
        <h1 className="RmhTavern__title">{locale.pages[pageId] || pageId}</h1>
        {!!locale.subtitles[pageId] && (
          <div className="RmhTavern__subtitle">{locale.subtitles[pageId]}</div>
        )}
      </div>
      <div className="RmhTavern__headerSide">
        <OpenToggle locale={locale} />
        {!!data.day && <DayChip locale={locale} day={data.day} />}
        {!!locale.guide.steps[pageId] && (
          <Button
            className="RmhTavern__guideOpen"
            icon="question"
            tooltip={locale.guide.open}
            tooltipPosition="bottom-end"
            onClick={onGuide}
          />
        )}
      </div>
    </header>
  );
};

export const EnterpriseLedgerView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { data } = useBackend<Data>();
  const pages = data.pages || [];
  const [selectedId, setSelectedId] = useState(pages[0]);
  const [guided, setGuided] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);
  const pageId = pages.includes(selectedId) ? selectedId : pages[0];
  const Page = (PAGES[pageId] || PAGES.overview).component;
  const enterpriseName = locale.enterpriseNames[data.name] || data.name;
  const steps = locale.guide.steps[pageId];
  const openPage = (id: string) => {
    setGuided(false);
    setSelectedId(id);
  };

  return (
    <Window
      title={`${locale.windowTitle}: ${enterpriseName}`}
      width={1120}
      height={740}
      theme="rmh-tavern"
    >
      <Window.Content>
        <div className="RmhTavern" ref={rootRef}>
          <Sidebar
            locale={locale}
            pages={pages}
            pageId={pageId}
            onSelect={openPage}
          />
          <div className="RmhTavern__main">
            <Header
              locale={locale}
              pageId={pageId}
              onGuide={() => setGuided(true)}
            />
            <div
              className={classes([
                'RmhTavern__page',
                FIXED_PAGES.includes(pageId) && 'RmhTavern__page--fixed',
              ])}
            >
              <Page
                locale={locale}
                pageId={pageId}
                guided={guided}
                onNavigate={openPage}
              />
            </div>
          </div>
          {guided && !!steps && (
            <Guide
              key={pageId}
              locale={locale}
              steps={steps}
              rootRef={rootRef}
              onClose={() => setGuided(false)}
            />
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
