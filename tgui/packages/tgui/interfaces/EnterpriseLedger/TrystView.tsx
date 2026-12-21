import '../../styles/interfaces/RmhTavern.scss';

import { useEffect, useState } from 'react';
import { Box, Button, ProgressBar, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import type { Locale, TrystData } from './types';

const Countdown = (props: { start: number; locale: Locale }) => {
  const { start, locale } = props;
  const [shown, setShown] = useState(start);
  useEffect(() => {
    const timer = setInterval(
      () => setShown((value) => Math.max(0, value - 1)),
      1000,
    );
    return () => clearInterval(timer);
  }, []);
  return <Box color="label">{locale.tryst.left(shown)}</Box>;
};

const Ecstasy = (props: { name: string; value: number }) => (
  <Stack.Item>
    <Box mb={0.5}>{props.name}</Box>
    <ProgressBar value={props.value} maxValue={100} color="pink" />
  </Stack.Item>
);

export const EnterpriseTrystView = (props: { locale: Locale }) => {
  const { locale } = props;
  const { act, data } = useBackend<TrystData>();
  const text = locale.tryst;
  const mutual = !!data.mutual;
  return (
    <Window
      title={text.title}
      width={380}
      height={mutual ? 260 : 210}
      theme="rmh-tavern"
    >
      <Window.Content>
        <div className="RmhTavern RmhTavern--window">
          <Stack vertical>
            <Ecstasy name={data.partner} value={data.partner_pct} />
            {mutual && <Ecstasy name={text.you} value={data.own_pct} />}
            <Stack.Item>
              <Countdown key={data.left} start={data.left} locale={locale} />
            </Stack.Item>
            <Stack.Item>
              {(data.steps || []).map((step) => (
                <Button
                  key={step}
                  selected={data.last === step}
                  onClick={() => act('step', { id: step })}
                >
                  {text.steps[step]}
                </Button>
              ))}
            </Stack.Item>
            <Stack.Item>
              <Button icon="door-open" onClick={() => act('leave')}>
                {text.leave}
              </Button>
            </Stack.Item>
          </Stack>
        </div>
      </Window.Content>
    </Window>
  );
};
