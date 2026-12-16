import { useEffect, useRef } from 'react';
import {
  Box,
  Button,
  ByondUi,
  Icon,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../../backend';
import { UI_INTERACTIVE } from '../../../constants';
import { Chip, Tier } from '../parts';
import { getPurposeIcon, getPurposeLabel } from '../purposes';
import type {
  Data,
  FloorInfo,
  Locale,
  PageProps,
  PickedRoom,
  RoomInfo,
} from '../types';

const LEGEND_WIDTH = '19em';
const HOVER_DELAY = 250;
const HOVER_BUDGET = 40;
const HOVER_BUDGET_WINDOW = 60000;
const ICON_PIXELS = 32;
const FIT_DELAY = 250;
const FIT_EPSILON = 0.001;

const useHoverSender = (send: (id: number) => void) => {
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const wantedId = useRef(0);
  const sentId = useRef(0);
  const budget = useRef({ since: 0, used: 0 });

  useEffect(() => () => clearTimeout(timer.current), []);

  return (id: number) => {
    if (wantedId.current === id) {
      return;
    }
    wantedId.current = id;
    clearTimeout(timer.current);
    timer.current = setTimeout(() => {
      if (sentId.current === id) {
        return;
      }
      if (id) {
        const now = Date.now();
        if (now - budget.current.since > HOVER_BUDGET_WINDOW) {
          budget.current = { since: now, used: 0 };
        }
        if (budget.current.used >= HOVER_BUDGET) {
          return;
        }
        budget.current.used += 1;
      }
      sentId.current = id;
      send(id);
    }, HOVER_DELAY);
  };
};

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

type LegendEntry = {
  room: RoomInfo;
  grouped: boolean;
  beds: number;
  damaged: number;
};

const getLegendEntries = (
  rooms: RoomInfo[],
  damaged: Record<string, number>,
  isShown: (room: RoomInfo) => boolean,
) => {
  const teams: Record<number, RoomInfo[]> = {};
  for (const room of rooms) {
    teams[room.group] = teams[room.group] || [];
    teams[room.group].push(room);
  }
  const shown: Record<number, boolean> = {};
  const entries: LegendEntry[] = [];
  for (const room of rooms) {
    if (!isShown(room) || shown[room.group]) {
      continue;
    }
    shown[room.group] = true;
    const team = teams[room.group];
    entries.push({
      room,
      grouped: team.length > 1,
      beds: team.reduce((sum, member) => sum + member.beds, 0),
      damaged: team.reduce((sum, member) => sum + (damaged[member.id] || 0), 0),
    });
  }
  return entries;
};

type LegendRowProps = {
  locale: Locale;
  enterprise: string;
  entry: LegendEntry;
  occupant: string | undefined;
  picked: boolean;
  onHover: (id: number) => void;
  onPick: (id: number) => void;
};

const LegendRow = (props: LegendRowProps) => {
  const { locale, enterprise, entry, occupant, picked, onHover, onPick } =
    props;
  const { room, grouped, damaged } = entry;
  const purpose = getPurposeLabel(locale, enterprise, room.purpose);

  return (
    <Button
      className={classes([
        'RmhTavern__roomRow',
        !!damaged && 'RmhTavern__roomRow--damaged',
        picked && 'RmhTavern__roomRow--picked',
      ])}
      color="transparent"
      onMouseOver={() => onHover(room.id)}
      onMouseLeave={() => onHover(0)}
      onClick={() => onPick(room.id)}
    >
      <Stack align="center">
        <Stack.Item width="1.75em" textAlign="center">
          <Icon name={getPurposeIcon(room.purpose)} color="label" />
        </Stack.Item>
        <Stack.Item grow>
          <div className="RmhTavern__roomName">
            {grouped ? purpose : room.name}
          </div>
          <div className="RmhTavern__roomMeta">
            <Tier level={room.level}>
              {locale.levelNames[room.level] || room.level}
            </Tier>
            {!!occupant && <Chip tone="info">{occupant}</Chip>}
            {!!damaged && (
              <Chip tone="bad" icon="house-crack">
                {locale.formatDamaged(damaged)}
              </Chip>
            )}
          </div>
        </Stack.Item>
      </Stack>
    </Button>
  );
};

const RoomCard = (props: {
  locale: Locale;
  enterprise: string;
  entry: LegendEntry;
  picked: PickedRoom;
  occupant: string | undefined;
}) => {
  const { locale, enterprise, entry, picked, occupant } = props;
  const { act } = useBackend<Data>();
  const { room, grouped, beds, damaged } = entry;
  const purpose = getPurposeLabel(locale, enterprise, room.purpose);
  const finished = room.level >= picked.max_level;

  return (
    <div className="RmhTavern__roomCard">
      <div className="RmhTavern__roomCardHead">
        <span className="RmhTavern__sigil">
          <Icon name={getPurposeIcon(room.purpose)} />
        </span>
        <div>
          <h2>{grouped ? purpose : room.name}</h2>
          {!grouped && <div className="RmhTavern__hint">{purpose}</div>}
        </div>
      </div>
      <div className="RmhTavern__roomMeta">
        <Tier level={room.level}>
          {locale.levelNames[room.level] || room.level}
        </Tier>
        {!!beds && <Chip icon="bed">{beds}</Chip>}
        {!!occupant && <Chip tone="info">{occupant}</Chip>}
        {!!damaged && (
          <Chip tone="bad" icon="house-crack">
            {locale.formatDamaged(damaged)}
          </Chip>
        )}
      </div>
      <Button
        fluid
        className="RmhTavern__roomAction"
        icon="arrow-up"
        disabled={finished}
        onClick={() => act('open_room', { room: room.id, page: 'upgrade' })}
      >
        {finished
          ? locale.labels.roomFinished
          : picked.upgrade_cost
            ? locale.formatUpgrade(picked.upgrade_cost)
            : locale.room.upgrade}
      </Button>
      {!!picked.repair_cost && (
        <Button
          fluid
          className="RmhTavern__roomAction RmhTavern__roomAction--bad"
          icon="hammer"
          onClick={() => act('repair_room', { room: room.id })}
        >
          {locale.formatRepair(picked.repair_cost)}
        </Button>
      )}
      <Button
        fluid
        className="RmhTavern__roomAction"
        icon="circle-info"
        onClick={() => act('open_room', { room: room.id })}
      >
        {locale.room.info}
      </Button>
    </div>
  );
};

const Legend = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<Data>();
  const rooms = data.rooms || [];
  const occupants = data.occupants || {};
  const damaged = data.damaged || {};
  const picked = data.picked;
  const entries = getLegendEntries(
    rooms,
    damaged,
    (room) => room.z === data.viewed_z,
  );
  const [pickedEntry] = picked
    ? getLegendEntries(rooms, damaged, (room) => room.id === picked.id)
    : [];
  const hover = useHoverSender((id) => act('hover_room', { room: id }));
  const pick = (id: number) => act('pick_room', { room: id });

  return (
    <Stack vertical fill>
      <Stack.Item data-guide="card">
        {picked && pickedEntry ? (
          <RoomCard
            locale={locale}
            enterprise={data.name}
            entry={pickedEntry}
            picked={picked}
            occupant={occupants[picked.id]}
          />
        ) : (
          <div className="RmhTavern__roomCard RmhTavern__roomCard--empty">
            {locale.labels.legendHint}
          </div>
        )}
      </Stack.Item>
      <Stack.Item grow>
        <Section
          fill
          scrollable
          title={locale.labels.legend}
          data-guide="legend"
        >
          {!entries.length && (
            <Box color="label">{locale.labels.legendEmpty}</Box>
          )}
          {entries.map((entry) => (
            <LegendRow
              key={entry.room.id}
              locale={locale}
              enterprise={data.name}
              entry={entry}
              occupant={occupants[entry.room.id]}
              picked={entry.room.group === picked?.id}
              onHover={hover}
              onPick={pick}
            />
          ))}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

type MapViewProps = {
  mapId: string;
  frame: number[] | null;
  onFit: (fit: number) => void;
};

const MapView = (props: MapViewProps) => {
  const { mapId, frame, onFit } = props;
  const box = useRef<HTMLDivElement>(null);
  const frameWidth = frame?.[0] || 0;
  const frameHeight = frame?.[1] || 0;

  useEffect(() => {
    let sent = 0;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const report = () => {
      const rect = box.current?.getBoundingClientRect();
      if (!rect || !frameWidth || !frameHeight) {
        return;
      }
      const ratio = window.devicePixelRatio || 1;
      const fit = Math.min(
        (rect.width * ratio) / (frameWidth * ICON_PIXELS),
        (rect.height * ratio) / (frameHeight * ICON_PIXELS),
      );
      if (fit > 0 && Math.abs(fit - sent) > FIT_EPSILON) {
        sent = fit;
        onFit(fit);
      }
    };
    const onResize = () => {
      clearTimeout(timer);
      timer = setTimeout(report, FIT_DELAY);
    };
    report();
    window.addEventListener('resize', onResize);
    return () => {
      clearTimeout(timer);
      window.removeEventListener('resize', onResize);
    };
  }, [mapId, frameWidth, frameHeight]);

  return (
    <div ref={box} className="RmhTavern__mapBox">
      <ByondUi
        width="100%"
        height="100%"
        phonehome={false}
        params={{
          id: mapId,
          type: 'map',
          'background-color': '#000000',
        }}
      />
    </div>
  );
};

export const PremisesPage = (props: PageProps) => {
  const { locale, guided } = props;
  const { act, data, config } = useBackend<Data>();
  const floors = data.floors || [];
  const labels = getFloorLabels(locale, floors);
  const interactive = config.status >= UI_INTERACTIVE;
  const wasInteractive = useRef(interactive);

  useEffect(() => {
    act('open_premises');
    return () => act('hide_floors');
  }, []);

  useEffect(() => {
    if (interactive && !wasInteractive.current) {
      act('open_premises');
    }
    wasInteractive.current = interactive;
  }, [interactive]);

  if (!floors.length) {
    return (
      <Box width="100%">
        <NoticeBox>{locale.labels.premisesMissing}</NoticeBox>
      </Box>
    );
  }

  return (
    <Stack fill width="100%">
      <Stack.Item grow basis={0}>
        <Section
          fill
          title={locale.labels.premises}
          data-guide="map"
          buttons={
            <>
              <Button icon="expand" onClick={() => act('reset_view')}>
                {locale.labels.resetView}
              </Button>
              <Button icon="rotate" onClick={() => act('survey_again')}>
                {locale.labels.surveyAgain}
              </Button>
            </>
          }
        >
          <Stack vertical fill>
            <Stack.Item>
              <Tabs>
                {floors.map((entry, index) => (
                  <Tabs.Tab
                    key={entry.z}
                    selected={entry.z === data.viewed_z}
                    onClick={() => act('view_floor', { z: entry.z })}
                  >
                    {labels[index]}
                  </Tabs.Tab>
                ))}
              </Tabs>
            </Stack.Item>
            <Stack.Item grow>
              {!!data.map && interactive && !guided && (
                <MapView
                  key={data.map}
                  mapId={data.map}
                  frame={data.frame}
                  onFit={(fit) => act('map_fit', { fit })}
                />
              )}
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item width={LEGEND_WIDTH}>
        <Legend locale={locale} />
      </Stack.Item>
    </Stack>
  );
};
