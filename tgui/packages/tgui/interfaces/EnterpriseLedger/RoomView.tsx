import '../../styles/interfaces/RmhTavern.scss';

import type { ReactNode } from 'react';
import {
  Box,
  Button,
  DmIcon,
  Icon,
  Section,
  TimeDisplay,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { Chip, Tier } from './parts';
import { getPurposeIcon, getPurposeLabel } from './purposes';
import { EffectLines, UpgradeFoot, UpgradePage } from './RoomUpgrade';
import type {
  ContentLine,
  IconInfo,
  Locale,
  RoomData,
  TenantInfo,
} from './types';
import { useIconRefs } from './useIconRefs';

const ICON_SIZE = '32px';
const DECISECONDS_IN_HOUR = 36000;
const DECISECONDS_IN_MINUTE = 600;

type RoomPageProps = {
  locale: Locale;
};

const ItemIcon = (props: { item: IconInfo }) => {
  const { item } = props;
  const fallback = <Icon name="cube" size={1.3} color="label" />;

  return (
    <span className="RmhTavern__icon32">
      {item.icon ? (
        <DmIcon
          icon={item.icon}
          icon_state={item.icon_state || ''}
          width={ICON_SIZE}
          height={ICON_SIZE}
          fallback={fallback}
        />
      ) : (
        fallback
      )}
    </span>
  );
};

const Fact = (props: { label: string; children: ReactNode }) => (
  <div className="RmhTavern__fact">
    <div className="RmhTavern__overline">{props.label}</div>
    <div className="RmhTavern__factValue">{props.children}</div>
  </div>
);

const ContentRow = (props: { locale: Locale; line: ContentLine }) => {
  const { locale, line } = props;

  return (
    <div className="RmhTavern__line">
      <ItemIcon item={line} />
      <span className="RmhTavern__lineText">{line.name}</span>
      {!!line.missing && (
        <Chip tone="bad">{locale.formatGone(line.missing)}</Chip>
      )}
      {!!line.misplaced && (
        <Chip tone="warn">{locale.formatMisplaced(line.misplaced)}</Chip>
      )}
      {!!line.broken && (
        <Chip tone="bad">{locale.formatBroken(line.broken)}</Chip>
      )}
      <Box color="label">×{line.count}</Box>
    </div>
  );
};

const getStay = (locale: Locale, timeLeft: number | null) => {
  if (timeLeft === null || timeLeft === undefined) {
    return locale.room.tenantStayForever;
  }
  const hours = Math.floor(timeLeft / DECISECONDS_IN_HOUR);
  const minutes = Math.floor(
    (timeLeft % DECISECONDS_IN_HOUR) / DECISECONDS_IN_MINUTE,
  );
  return locale.formatStay(hours, minutes);
};

const StayLeft = (props: { locale: Locale; timeLeft: number | null }) => {
  const { locale, timeLeft } = props;
  if (timeLeft === null || timeLeft === undefined) {
    return <>{getStay(locale, null)}</>;
  }
  return (
    <TimeDisplay
      auto="down"
      value={timeLeft}
      format={(value) => getStay(locale, value)}
    />
  );
};

const TenantDetails = (props: { locale: Locale; tenant: TenantInfo }) => {
  const { locale, tenant } = props;
  const needs = tenant.needs || [];
  const isAway =
    typeof tenant.time_left === 'number' || typeof tenant.away === 'number';

  return (
    <div className="RmhTavern__facts">
      <Fact label={locale.room.tenantName}>
        {tenant.name}
        {!!tenant.patron && (
          <Box color="label" fontSize="0.8em">
            {locale.room.tenantPatron}
          </Box>
        )}
      </Fact>
      {(!!tenant.patron || isAway) && (
        <Fact label={locale.room.tenantStay}>
          <StayLeft locale={locale} timeLeft={tenant.time_left} />
        </Fact>
      )}
      {typeof tenant.keys === 'number' && (
        <Fact label={locale.room.tenantKeys}>
          {locale.formatGiven(tenant.keys, tenant.keys_max)}
        </Fact>
      )}
      <Fact label={locale.room.tenantRent}>{tenant.rent}</Fact>
      {tenant.away !== null && tenant.away !== undefined && (
        <Fact label={locale.room.tenantAway}>
          <Box color="average">{getStay(locale, tenant.away)}</Box>
          {!!tenant.half && (
            <Box color="label" fontSize="0.8em">
              {locale.room.tenantHalf}
            </Box>
          )}
        </Fact>
      )}
      {!!tenant.missed && (
        <Fact label={locale.room.tenantMissed}>
          {tenant.missed_max
            ? locale.formatGiven(tenant.missed, tenant.missed_max)
            : tenant.missed}
        </Fact>
      )}
      {!!tenant.debt && (
        <Fact label={locale.room.tenantDebt}>{tenant.debt}</Fact>
      )}
      <Fact label={locale.room.tenantNeeds}>
        {needs.length ? needs.join(', ') : locale.room.tenantNeedsNone}
      </Fact>
    </div>
  );
};

const InfoPage = (props: RoomPageProps) => {
  const { locale } = props;
  const { data } = useBackend<RoomData>();
  const contents = data.contents || [];
  const floors = (data.floors || [])
    .map((floor) =>
      floor ? locale.formatFloor(floor) : locale.labels.basement,
    )
    .join(', ');

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__facts">
        <Fact label={locale.room.purpose}>
          {getPurposeLabel(locale, data.enterprise, data.purpose)}
        </Fact>
        <Fact label={locale.room.level}>
          <Tier level={data.level}>
            {locale.gradeNames[data.level] || data.level}
          </Tier>
        </Fact>
        <Fact label={locale.room.floor}>{floors}</Fact>
        <Fact label={locale.room.size}>{locale.formatTiles(data.tiles)}</Fact>
        {!!data.beds && <Fact label={locale.room.beds}>{data.beds}</Fact>}
        {!!data.seatings && (
          <Fact label={locale.room.seatings}>{data.seatings}</Fact>
        )}
      </div>
      {!!data.grouped && (
        <div className="RmhTavern__hint">
          {locale.room.parts}: {(data.parts || []).join(', ')}
        </div>
      )}
      {!!data.effect && (
        <div className="RmhTavern__effect">
          <div className="RmhTavern__overline">{locale.room.effect}</div>
          <EffectLines locale={locale} lines={data.effect} />
        </div>
      )}
      {(data.kind === 'guest' || !!data.tenant) && (
        <Section title={locale.room.tenant}>
          {data.tenant ? (
            <TenantDetails locale={locale} tenant={data.tenant} />
          ) : (
            <Box color="label">{locale.room.tenantNone}</Box>
          )}
        </Section>
      )}
      {contents.length > 0 && (
        <Section title={locale.room.contents}>
          {contents.map((line) => (
            <ContentRow key={line.id} locale={locale} line={line} />
          ))}
        </Section>
      )}
    </div>
  );
};

const Mess = (props: RoomPageProps) => {
  const { locale } = props;
  const { data } = useBackend<RoomData>();
  if (!data.stains && !data.bodies) {
    return null;
  }
  return (
    <div className="RmhTavern__roomMeta">
      {!!data.stains && (
        <Chip tone="bad" icon="droplet">
          {locale.formatStains(data.stains)}
        </Chip>
      )}
      {!!data.bodies && (
        <Chip tone="bad" icon="skull">
          {locale.formatBodies(data.bodies)}
        </Chip>
      )}
    </div>
  );
};

export const EnterpriseRoomView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<RoomData>();
  useIconRefs();
  const purpose = getPurposeLabel(locale, data.enterprise, data.purpose);
  const upgrading = data.page === 'upgrade';
  const overline = data.grouped ? locale.room.about : purpose;

  return (
    <Window
      title={data.grouped ? purpose : `${data.name} — ${purpose}`}
      width={560}
      height={680}
      theme="rmh-tavern"
    >
      <Window.Content>
        <div className="RmhTavern RmhTavern--window">
          <div className="RmhTavern__windowHead">
            <span className="RmhTavern__sigil">
              <Icon name={getPurposeIcon(data.purpose)} />
            </span>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div className="RmhTavern__overline">
                {upgrading ? locale.room.upgradeTitle : overline}
              </div>
              <div className="RmhTavern__brandName">
                {data.grouped ? purpose : data.name}
              </div>
            </div>
            <Tier level={data.level}>
              {locale.roman[data.level] || data.level}
            </Tier>
            {!!data.repair_cost && (
              <Button
                icon="hammer"
                color="average"
                tooltip={locale.formatRepairHint(
                  data.repair_cost,
                  data.repair_account_cost,
                )}
                onClick={() => act('repair')}
              >
                {locale.formatRepair(data.repair_cost)}
              </Button>
            )}
          </div>
          <div key={data.page} className="RmhTavern__windowBody">
            <Mess locale={locale} />
            {upgrading ? (
              <UpgradePage locale={locale} />
            ) : (
              <InfoPage locale={locale} />
            )}
          </div>
          {upgrading && <UpgradeFoot locale={locale} />}
        </div>
      </Window.Content>
    </Window>
  );
};
