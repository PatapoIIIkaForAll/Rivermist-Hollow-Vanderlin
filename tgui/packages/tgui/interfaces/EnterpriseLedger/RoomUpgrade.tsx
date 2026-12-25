import {
  Box,
  Button,
  DmIcon,
  Icon,
  NoticeBox,
  Section,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { IconInfo, Locale, RoomData, UpgradeLine } from './types';

const ICON_SIZE = '64px';

type UpgradeProps = {
  locale: Locale;
};

export const EffectLines = (props: {
  locale: Locale;
  lines: string[] | null;
}) => {
  const { locale, lines } = props;
  if (!lines?.length) {
    return <div>{locale.room.effectNone}</div>;
  }
  return (
    <>
      {lines.map((line) => (
        <div key={line}>{line}</div>
      ))}
    </>
  );
};

const Look = (props: { look: IconInfo | null }) => {
  const { look } = props;
  const fallback = <Icon name="cube" size={2} color="label" />;

  return (
    <div className="RmhTavern__look">
      <span className="RmhTavern__icon64">
        {!!look?.icon && (
          <DmIcon
            icon={look.icon}
            icon_state={look.icon_state || ''}
            width={ICON_SIZE}
            height={ICON_SIZE}
            fallback={fallback}
          />
        )}
      </span>
      <span className="RmhTavern__lineText">{look?.name || '—'}</span>
    </div>
  );
};

const ChangeRow = (props: { line: UpgradeLine }) => {
  const { line } = props;

  return (
    <div className="RmhTavern__change">
      <Look look={line.from} />
      <Icon name="arrow-right" color="good" />
      <Look look={line.to} />
      <span className="RmhTavern__changeCount">×{line.count}</span>
    </div>
  );
};

export const UpgradePage = (props: UpgradeProps) => {
  const { locale } = props;
  const { data } = useBackend<RoomData>();
  const upgrades = data.upgrades || [];
  const canGoUp = !!data.upgrade_cost;

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__compare">
        <div className="RmhTavern__effect">
          <div className="RmhTavern__overline">
            {locale.room.effectNow} · {locale.gradeNames[data.level]}
          </div>
          <EffectLines locale={locale} lines={data.effect} />
        </div>
        {canGoUp && (
          <div className="RmhTavern__effect RmhTavern__effect--next">
            <div className="RmhTavern__overline">
              {locale.room.effectNext} · {locale.gradeNames[data.level + 1]}
            </div>
            <EffectLines locale={locale} lines={data.next_effect} />
          </div>
        )}
      </div>
      {canGoUp ? (
        <Section title={locale.room.upgradeItems}>
          {upgrades.length ? (
            <div className="RmhTavern__change RmhTavern__change--head">
              <span className="RmhTavern__overline">{locale.room.before}</span>
              <span />
              <span className="RmhTavern__overline">{locale.room.after}</span>
              <span />
            </div>
          ) : (
            <Box color="label">{locale.room.upgradeItemsNone}</Box>
          )}
          {upgrades.map((line) => (
            <ChangeRow key={line.id} line={line} />
          ))}
        </Section>
      ) : (
        <Box color="label">{locale.room.upgradeMaxLevel}</Box>
      )}
    </div>
  );
};

export const UpgradeFoot = (props: UpgradeProps) => {
  const { locale } = props;
  const { act, data } = useBackend<RoomData>();
  const blocked = !!(data.repair_cost || data.stains || data.bodies);

  if (!data.upgrade_cost) {
    return null;
  }

  return (
    <div className="RmhTavern__windowFoot">
      {blocked && <NoticeBox danger>{locale.room.upgradeBlocked}</NoticeBox>}
      <Button
        className="RmhTavern__cta"
        fluid
        icon="arrow-up"
        textAlign="center"
        disabled={blocked || data.funds < data.upgrade_cost}
        onClick={() => act('upgrade')}
      >
        {locale.formatUpgrade(data.upgrade_cost)}
      </Button>
      {!!data.can_grade && (
        <Button
          fluid
          icon="crown"
          textAlign="center"
          disabled={blocked}
          onClick={() => act('prestige_grade')}
        >
          {locale.room.prestigeGrade}
        </Button>
      )}
      <Box color="label">
        {locale.room.upgradeFunds}: {data.funds}
      </Box>
    </div>
  );
};
