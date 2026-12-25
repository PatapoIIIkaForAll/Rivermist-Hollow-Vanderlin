import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Icon,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { UI_INTERACTIVE } from '../../../constants';
import { FloorPlan, type PlanMark } from '../FloorPlan';
import { Chip, Empty, Tier } from '../parts';
import { getPurposeIcon, getPurposeLabel } from '../purposes';
import { getRoomGroups, isSpoiled, type RoomGroup } from '../tasks';
import type {
  Data,
  FloorInfo,
  FloorPlanData,
  Locale,
  PageProps,
} from '../types';

const LEGEND_WIDTH = '17em';

const knownPlans = new Map<number, FloorPlanData>();

const getFloorLabels = (locale: Locale, floors: FloorInfo[]) => {
  let number = 0;
  return floors.map((floor) => {
    if (floor.basement) {
      return locale.labels.basement;
    }
    number += 1;
    return locale.formatFloor(number);
  });
};

const RoomState = (props: {
  locale: Locale;
  group: RoomGroup;
  occupant: string | undefined;
}) => {
  const { locale, group, occupant } = props;
  return (
    <div className="RmhTavern__roomMeta">
      <Tier level={group.level}>
        {locale.levelNames[group.level] || group.level}
      </Tier>
      {!!group.beds && <Chip icon="bed">{group.beds}</Chip>}
      {!!occupant && <Chip tone="info">{occupant}</Chip>}
      {!!group.damaged && (
        <Chip tone="bad" icon="house-crack">
          {locale.formatDamaged(group.damaged)}
        </Chip>
      )}
      {!!group.stains && (
        <Chip tone="bad" icon="droplet">
          {locale.formatStains(group.stains)}
        </Chip>
      )}
      {!!group.bodies && (
        <Chip tone="bad" icon="skull">
          {locale.formatBodies(group.bodies)}
        </Chip>
      )}
    </div>
  );
};

const UpgradeButton = (props: { locale: Locale; group: RoomGroup }) => {
  const { locale, group } = props;
  const { act, data } = useBackend<Data>();
  const saved = !!data.prestige?.grades.some(
    (grade) => grade.id === group.level + 1 && !!grade.saved && !grade.spent,
  );

  if (!group.cost) {
    return null;
  }

  return (
    <Button
      fluid
      className="RmhTavern__cta"
      icon="arrow-up"
      onClick={() => act('open_room', { room: group.id, page: 'upgrade' })}
    >
      {locale.room.upgrade}
      <span className="RmhTavern__planMenuCost">
        {saved && <Icon name="crown" />}
        <Icon name="coins" />
        {group.cost}
      </span>
    </Button>
  );
};

const RoomMenu = (props: {
  locale: Locale;
  enterprise: string;
  group: RoomGroup;
  occupant: string | undefined;
  onClose: () => void;
}) => {
  const { locale, enterprise, group, occupant, onClose } = props;
  const { act, data } = useBackend<Data>();
  const [room] = group.rooms;
  const purpose = getPurposeLabel(locale, enterprise, room.purpose);
  const second = group.label === purpose ? room.name : purpose;
  const repairCost = data.picked?.id === group.id ? data.picked.repair_cost : 0;

  return (
    <>
      <div className="RmhTavern__planMenuHead">
        <span className="RmhTavern__sigil">
          <Icon name={getPurposeIcon(room.purpose)} />
        </span>
        <div>
          <h2>{group.label}</h2>
          {group.rooms.length === 1 && (
            <div className="RmhTavern__hint">{second}</div>
          )}
        </div>
        <Button icon="xmark" color="transparent" onClick={onClose} />
      </div>
      <RoomState locale={locale} group={group} occupant={occupant} />
      <div className="RmhTavern__planMenuActs">
        <UpgradeButton locale={locale} group={group} />
        <Button
          fluid
          icon="circle-info"
          onClick={() => act('open_room', { room: group.id })}
        >
          {locale.room.info}
        </Button>
        {(!!group.damaged || !!repairCost) && (
          <Button
            fluid
            icon="hammer"
            color="bad"
            onClick={() => act('repair_room', { room: group.id })}
          >
            {locale.room.repair}
            <span className="RmhTavern__planMenuCost">
              <Icon name="coins" />
              {repairCost || '…'}
            </span>
          </Button>
        )}
      </div>
    </>
  );
};

type LegendProps = {
  locale: Locale;
  groups: RoomGroup[];
  occupants: Record<number, string | undefined>;
  hovered: number | null;
  picked: number | null;
  onHover: (group: number | null) => void;
  onPick: (group: number | null) => void;
};

const Legend = (props: LegendProps) => {
  const { locale, groups, occupants, hovered, picked, onHover, onPick } = props;
  return (
    <Section fill scrollable title={locale.labels.legend} data-guide="legend">
      {!groups.length && <Box color="label">{locale.labels.legendEmpty}</Box>}
      {groups.map((group) => (
        <Button
          key={group.id}
          className={classes([
            'RmhTavern__roomRow',
            isSpoiled(group) && 'RmhTavern__roomRow--damaged',
            group.id === hovered && 'RmhTavern__roomRow--hovered',
            group.id === picked && 'RmhTavern__roomRow--picked',
          ])}
          color="transparent"
          onMouseOver={() => onHover(group.id)}
          onMouseLeave={() => onHover(null)}
          onClick={() => onPick(group.id)}
        >
          <Stack align="center">
            <Stack.Item width="1.75em" textAlign="center">
              <Icon
                name={getPurposeIcon(group.rooms[0].purpose)}
                color="label"
              />
            </Stack.Item>
            <Stack.Item grow>
              <div className="RmhTavern__roomName">{group.label}</div>
              <RoomState
                locale={locale}
                group={group}
                occupant={occupants[group.id]}
              />
            </Stack.Item>
          </Stack>
        </Button>
      ))}
    </Section>
  );
};

export const PremisesPage = (props: PageProps) => {
  const { locale } = props;
  const { act, data, config } = useBackend<Data>();
  const floors = data.floors || [];
  const [chosenFloor, setChosenFloor] = useState<number | null>(null);
  const [hovered, setHovered] = useState<number | null>(null);
  const [picked, setPicked] = useState<number | null>(null);
  const interactive = config.status >= UI_INTERACTIVE;
  const wasInteractive = useRef(interactive);
  const first = floors.find((floor) => !floor.basement) || floors[0];
  const floorId = chosenFloor ?? first?.id ?? 0;

  if (data.plan) {
    knownPlans.set(data.plan.floor, data.plan);
  }
  const plan = knownPlans.get(floorId);

  const open = (id: number) =>
    act('open_floor', { floor: id, seen: knownPlans.get(id)?.version });

  const pick = (group: number | null) => {
    setPicked(group);
    act('pick_room', { room: group || 0 });
  };

  const choose = (id: number) => {
    setChosenFloor(id);
    setHovered(null);
    pick(null);
    open(id);
  };

  useEffect(() => {
    open(floorId);
    return () => act('close_floor');
  }, []);

  useEffect(() => {
    if (interactive && !wasInteractive.current) {
      open(floorId);
    }
    wasInteractive.current = interactive;
  }, [interactive]);

  const rooms = useMemo(
    () => (data.rooms || []).filter((room) => room.z === floorId),
    [data.rooms, floorId],
  );

  if (!first) {
    return (
      <Box width="100%">
        <NoticeBox>{locale.labels.premisesMissing}</NoticeBox>
      </Box>
    );
  }

  const here = new Set(rooms.map((room) => room.group));
  const groups = getRoomGroups(locale, data).filter((group) =>
    here.has(group.id),
  );
  const occupants: Record<number, string | undefined> = {};
  for (const group of groups) {
    occupants[group.id] = group.rooms
      .map((room) => data.occupants?.[room.id])
      .filter(Boolean)
      .join(', ');
  }
  const marks: PlanMark[] = groups.map((group) => ({
    group: group.id,
    text: group.label,
    bad: isSpoiled(group),
    taken: !!occupants[group.id],
  }));
  const pickedGroup = groups.find((group) => group.id === picked);
  const labels = getFloorLabels(locale, floors);

  return (
    <Stack fill width="100%">
      <Stack.Item grow basis={0}>
        <Section
          fill
          title={locale.labels.premises}
          data-guide="map"
          buttons={
            <Button icon="rotate" onClick={() => act('survey_again')}>
              {locale.labels.surveyAgain}
            </Button>
          }
        >
          <Stack vertical fill>
            <Stack.Item>
              <Tabs>
                {floors.map((entry, index) => (
                  <Tabs.Tab
                    key={entry.id}
                    selected={entry.id === floorId}
                    onClick={() => choose(entry.id)}
                  >
                    {labels[index]}
                  </Tabs.Tab>
                ))}
              </Tabs>
            </Stack.Item>
            <Stack.Item grow>
              {plan ? (
                <FloorPlan
                  key={plan.floor}
                  plan={plan}
                  rooms={rooms}
                  marks={marks}
                  hovered={hovered}
                  picked={picked}
                  fitLabel={locale.labels.resetView}
                  onHover={setHovered}
                  onPick={pick}
                >
                  {!!pickedGroup && (
                    <RoomMenu
                      locale={locale}
                      enterprise={data.name}
                      group={pickedGroup}
                      occupant={occupants[pickedGroup.id]}
                      onClose={() => pick(null)}
                    />
                  )}
                </FloorPlan>
              ) : (
                <Empty icon="hourglass-half">{locale.labels.planWaiting}</Empty>
              )}
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item width={LEGEND_WIDTH}>
        <Legend
          locale={locale}
          groups={groups}
          occupants={occupants}
          hovered={hovered}
          picked={picked}
          onHover={setHovered}
          onPick={pick}
        />
      </Stack.Item>
    </Stack>
  );
};
