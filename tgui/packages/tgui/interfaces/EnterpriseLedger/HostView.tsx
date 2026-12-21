import '../../styles/interfaces/RmhTavern.scss';

import { useState } from 'react';
import {
  Button,
  Input,
  LabeledList,
  NoticeBox,
  RestrictedInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import type {
  HostData,
  HostHouse,
  HostHouseInfo,
  HostPlayer,
  Locale,
} from './types';

type Send = (action: string, params?: Record<string, number>) => void;

type PlayerRowProps = {
  player: HostPlayer;
  picked: boolean;
  offline: string;
  onPick: (ckey: string) => void;
};

const PlayerRow = (props: PlayerRowProps) => {
  const { player, picked, offline, onPick } = props;
  return (
    <Stack align="center" mb={0.25}>
      <Stack.Item grow basis={0}>
        <Button
          fluid
          ellipsis
          selected={picked}
          icon="circle"
          iconColor={player.online ? 'good' : 'grey'}
          tooltip={player.online ? undefined : offline}
          onClick={() => onPick(player.ckey)}
        >
          {player.name ? `${player.key} · ${player.name}` : player.key}
        </Button>
      </Stack.Item>
      <Stack.Item bold>
        {player.houses.map((house) => house.level).join(' / ')}
      </Stack.Item>
    </Stack>
  );
};

type EarnedEditorProps = {
  earned: number;
  max: number;
  saveText: string;
  onSave: (value: number) => void;
};

const EarnedEditor = (props: EarnedEditorProps) => {
  const { earned, max, saveText, onSave } = props;
  const [draft, setDraft] = useState(earned);
  return (
    <Stack align="center">
      <Stack.Item>
        <RestrictedInput
          width="9em"
          minValue={0}
          maxValue={max}
          value={earned}
          onChange={setDraft}
          onEnter={onSave}
        />
      </Stack.Item>
      <Stack.Item>
        <Button
          icon="check"
          tooltip={saveText}
          disabled={draft === earned}
          onClick={() => onSave(draft)}
        />
      </Stack.Item>
    </Stack>
  );
};

type HouseCardProps = {
  locale: Locale;
  house: HostHouse;
  info: HostHouseInfo;
  grades: number[];
  earnedMax: number;
  send: Send;
};

const HouseCard = (props: HouseCardProps) => {
  const { locale, house, info, grades, earnedMax, send } = props;
  const text = locale.host;
  return (
    <Section title={locale.enterpriseNames[house.id] || house.id}>
      <LabeledList>
        <LabeledList.Item label={text.level}>
          {info.thresholds.map((threshold, level) => (
            <Button
              key={level}
              selected={level === house.level}
              tooltip={threshold}
              onClick={() => send('set_level', { level })}
            >
              {level}
            </Button>
          ))}
        </LabeledList.Item>
        <LabeledList.Item label={text.earned}>
          <EarnedEditor
            key={house.earned}
            earned={house.earned}
            max={earnedMax}
            saveText={text.save}
            onSave={(value) => send('set_earned', { value })}
          />
        </LabeledList.Item>
        {!!house.owner && (
          <LabeledList.Item label={text.round}>{house.round}</LabeledList.Item>
        )}
        <LabeledList.Item label={text.grades}>
          {grades.map((grade) => (
            <Button.Checkbox
              key={grade}
              checked={house.grades.includes(grade)}
              onClick={() => send('toggle_grade', { grade })}
            >
              {locale.levelNames[grade] || grade}
            </Button.Checkbox>
          ))}
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

type PlayerCardProps = {
  locale: Locale;
  player: HostPlayer;
  data: HostData;
};

const PlayerCard = (props: PlayerCardProps) => {
  const { locale, player, data } = props;
  const { act } = useBackend<HostData>();
  return (
    <Section
      fill
      scrollable
      title={player.name ? `${player.key} · ${player.name}` : player.key}
    >
      {player.houses.map((house) => {
        const info = data.houses.find((entry) => entry.id === house.id);
        if (!info) {
          return null;
        }
        return (
          <HouseCard
            key={house.id}
            locale={locale}
            house={house}
            info={info}
            grades={data.grades}
            earnedMax={data.earned_max}
            send={(action, params) =>
              act(action, { ckey: player.ckey, house: house.id, ...params })
            }
          />
        );
      })}
    </Section>
  );
};

export const EnterpriseHostView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<HostData>();
  const text = locale.host;
  const [query, setQuery] = useState('');
  const [picked, setPicked] = useState('');
  const players = data.players || [];
  const search = query.trim().toLowerCase();
  const shown = search
    ? players.filter(
        (player) =>
          player.ckey.includes(search) ||
          player.key.toLowerCase().includes(search) ||
          player.name.toLowerCase().includes(search),
      )
    : players;
  const player = players.find((entry) => entry.ckey === picked);
  return (
    <Window title={text.title} width={700} height={540} theme="rmh-tavern">
      <Window.Content>
        <div className="RmhTavern RmhTavern--window">
          <Stack vertical fill>
            <Stack.Item>
              <NoticeBox danger>{text.warning}</NoticeBox>
            </Stack.Item>
            <Stack.Item grow>
              <Stack fill>
                <Stack.Item basis="42%">
                  <Section
                    fill
                    scrollable
                    className="RmhTavern__hostList"
                    title={text.players}
                    buttons={
                      <Button
                        icon="sync"
                        tooltip={text.refresh}
                        onClick={() => act('refresh')}
                      />
                    }
                  >
                    <Input
                      fluid
                      mb={0.5}
                      placeholder={text.search}
                      value={query}
                      onChange={setQuery}
                    />
                    {shown.map((entry) => (
                      <PlayerRow
                        key={entry.ckey}
                        player={entry}
                        picked={entry.ckey === picked}
                        offline={text.offline}
                        onPick={setPicked}
                      />
                    ))}
                  </Section>
                </Stack.Item>
                <Stack.Item grow basis={0}>
                  {player && (
                    <PlayerCard
                      key={player.ckey}
                      locale={locale}
                      player={player}
                      data={data}
                    />
                  )}
                </Stack.Item>
              </Stack>
            </Stack.Item>
          </Stack>
        </div>
      </Window.Content>
    </Window>
  );
};
