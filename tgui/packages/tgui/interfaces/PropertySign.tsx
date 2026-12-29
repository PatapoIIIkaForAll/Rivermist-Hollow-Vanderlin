import { Button, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  slot: number;
};

export const PropertySign = () => {
  const { act, data } = useBackend<Data>();

  return (
    <Window title="Property Management" width={345} height={150}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item grow>
            Save the current state to design slot {data.slot}?
          </Stack.Item>
          <Stack.Item>
            <Stack>
              <Stack.Item grow>
                <Button fluid textAlign="center" onClick={() => act('save')}>
                  Yes
                </Button>
              </Stack.Item>
              <Stack.Item grow>
                <Button fluid textAlign="center" onClick={() => act('cancel')}>
                  No
                </Button>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Button
              fluid
              icon="key"
              textAlign="center"
              onClick={() => act('clone_key')}
            >
              Clone key
            </Button>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
