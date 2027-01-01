import { Box, Button, LabeledList, Section } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { NumberField } from './NumberField';
import { formatMinutes } from './time';
import type { Data, NumberSetting, Settings } from './types';

export const SettingsPage = () => {
  const { act, data } = useBackend<Data>();
  const { can_server, is_saved, has_saved } = data;

  return (
    <Section
      title="Settings"
      buttons={
        <>
          <Button
            icon="save"
            disabled={!can_server || !!is_saved}
            tooltip="Use the current settings in later rounds too, instead of the ones from the config."
            onClick={() => act('save_settings')}
          >
            Keep for later rounds
          </Button>
          <Button.Confirm
            icon="undo"
            disabled={!can_server || (!!is_saved && !has_saved)}
            confirmContent="Back to the config?"
            tooltip="Return to the settings from the server's config and forget the kept ones."
            onClick={() => act('reset_settings')}
          >
            Reset
          </Button.Confirm>
        </>
      }
    >
      <LabeledList>
        <Switch
          setting="auto_vote"
          label="Automatic round end votes"
          about="Staff can still start votes by hand when this is off."
        />
        <Amount setting="first_vote" label="First vote after" step={5} />
        <Amount setting="vote_interval" label="Time between votes" step={5} />
        <Amount setting="vote_length" label="A vote stays open for" />
        <Amount
          setting="countdown"
          label="Time to finish scenes"
          about="From the decision to end the round until it ends."
        />
        <Amount
          setting="max_continues"
          label="Votes that can continue the round"
          unit="votes"
          about="After this many the round ends without another vote. 0 is no limit."
        />
        <Switch
          setting="map_vote"
          label="Map vote when the round ends"
          about="Held during the countdown. Does nothing if there is only one map to choose from."
        />
        <Switch
          setting="weighted"
          label="Some votes count for more"
          about="Everyone has 1 vote. Living characters get 3 more, town hall roles 5, each antagonist role 3 and staff 5."
        />
      </LabeledList>
      <Box mt={2} color="label">
        {is_saved
          ? has_saved
            ? 'These settings are kept for later rounds.'
            : 'These are the settings from the config.'
          : 'These settings last until the end of this round, unless you keep them.'}
      </Box>
    </Section>
  );
};

type RowProps<Setting> = {
  setting: Setting;
  label: string;
  about?: string;
};

const Switch = (props: RowProps<keyof Settings>) => {
  const { act, data } = useBackend<Data>();
  const { setting, label, about } = props;
  const enabled = !!data.settings[setting];

  return (
    <LabeledList.Item label={label}>
      <Button.Checkbox
        checked={enabled}
        disabled={!data.can_server}
        onClick={() => act('set_setting', { setting, value: enabled ? 0 : 1 })}
      >
        {enabled ? 'On' : 'Off'}
      </Button.Checkbox>
      {!!about && <Box color="label">{about}</Box>}
    </LabeledList.Item>
  );
};

const Amount = (
  props: RowProps<NumberSetting> & { step?: number; unit?: string },
) => {
  const { act, data } = useBackend<Data>();
  const { setting, label, about, step = 1, unit = 'min' } = props;
  const value = data.settings[setting];
  const [minValue, maxValue] = data.limits[setting];

  return (
    <LabeledList.Item label={label}>
      <NumberField
        width="7rem"
        value={value}
        minValue={minValue}
        maxValue={maxValue}
        step={step}
        unit={unit}
        disabled={!data.can_server}
        onChange={(newValue) =>
          act('set_setting', { setting, value: newValue })
        }
      />
      {unit === 'min' && value >= 60 && (
        <Box inline ml={1}>
          {formatMinutes(value)}
        </Box>
      )}
      {!!about && <Box color="label">{about}</Box>}
    </LabeledList.Item>
  );
};
