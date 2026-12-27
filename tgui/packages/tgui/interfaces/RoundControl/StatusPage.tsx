import { useState } from 'react';
import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { NumberField } from './NumberField';
import { formatMinutes, formatSeconds } from './time';
import type { Data } from './types';

export const StatusPage = () => (
  <>
    <RoundSection />
    <CountdownSection />
    <VoteSection />
    <ScheduledSection />
  </>
);

const RoundSection = () => {
  const { act, data } = useBackend<Data>();
  const { settings, next_vote, countdown, in_progress } = data;
  const [minutes, setMinutes] = useState(60);

  let nextVote = 'Automatic votes are off';
  if (!in_progress) {
    nextVote = 'The round is not in progress';
  } else if (countdown) {
    nextVote = 'None, the round is ending';
  } else if (next_vote !== null) {
    nextVote = `In ${formatSeconds(next_vote)}`;
  }

  return (
    <Section title="Round">
      <LabeledList>
        <LabeledList.Item label="Running for">
          {in_progress ? formatSeconds(data.round_time) : '-'}
        </LabeledList.Item>
        <LabeledList.Item label="Continued by votes">
          {data.continues}
          {settings.max_continues > 0 && ` of ${settings.max_continues}`}
        </LabeledList.Item>
        <LabeledList.Item label="Next automatic vote">
          {nextVote}
        </LabeledList.Item>
        <LabeledList.Item label="Move it to">
          <NumberField
            width="6rem"
            value={minutes}
            minValue={1}
            maxValue={data.max_minutes}
            step={5}
            unit="min"
            onChange={setMinutes}
          />
          <Button
            ml={1}
            icon="clock"
            disabled={!data.can_server || next_vote === null}
            onClick={() => act('set_next_vote', { minutes })}
          >
            {formatMinutes(minutes)} from now
          </Button>
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const CountdownSection = () => {
  const { act, data } = useBackend<Data>();
  const { countdown, settings, can_server, in_progress } = data;
  const [minutes, setMinutes] = useState(settings.countdown);

  return (
    <Section
      title="End of the round"
      buttons={
        <Button.Confirm
          icon="flag-checkered"
          color="bad"
          disabled={!can_server || !in_progress}
          confirmContent="End it at once?"
          tooltip="Ends the round without a countdown. Everyone is frozen at once and the server restarts a few minutes later."
          onClick={() => act('end_now')}
        >
          End now
        </Button.Confirm>
      }
    >
      {countdown ? (
        <>
          <NoticeBox danger={!countdown.paused}>
            {countdown.paused ? 'Paused with ' : 'The round ends in '}
            <b>{formatSeconds(countdown.left)}</b>
            {!!countdown.paused && ' left'}. {countdown.reason}
          </NoticeBox>
          <Stack wrap>
            {[-5, -1, 1, 5, 15].map((change) => (
              <Stack.Item key={change}>
                <Button
                  disabled={!can_server}
                  onClick={() => act('adjust_countdown', { minutes: change })}
                >
                  {change > 0 ? `+${change}` : change} min
                </Button>
              </Stack.Item>
            ))}
            <Stack.Item>
              <Button
                icon={countdown.paused ? 'play' : 'pause'}
                disabled={!can_server}
                onClick={() =>
                  act(countdown.paused ? 'resume_countdown' : 'pause_countdown')
                }
              >
                {countdown.paused ? 'Resume' : 'Pause'}
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button.Confirm
                icon="times"
                disabled={!can_server}
                confirmContent="Keep the round going?"
                onClick={() => act('cancel_countdown')}
              >
                Cancel the ending
              </Button.Confirm>
            </Stack.Item>
          </Stack>
        </>
      ) : (
        <>
          <NumberField
            width="6rem"
            value={minutes}
            minValue={1}
            maxValue={data.max_minutes}
            step={1}
            unit="min"
            onChange={setMinutes}
          />
          <Button.Confirm
            ml={1}
            icon="hourglass-half"
            disabled={!can_server || !in_progress}
            confirmContent="Start the countdown?"
            tooltip="Tells everyone that the round is ending. Play goes on until the time is up."
            onClick={() => act('start_countdown', { minutes })}
          >
            End the round in {formatMinutes(minutes)}
          </Button.Confirm>
        </>
      )}
    </Section>
  );
};

const VoteSection = () => {
  const { act, data } = useBackend<Data>();
  const { vote, can_vote, in_progress, countdown } = data;

  if (!vote) {
    return (
      <Section title="Votes">
        <Button
          icon="vote-yea"
          disabled={!can_vote || !in_progress || !!countdown}
          onClick={() => act('start_round_end_vote')}
        >
          Start a round end vote
        </Button>
        <Button
          icon="map"
          disabled={!can_vote}
          onClick={() => act('start_map_vote')}
        >
          Start a map vote
        </Button>
      </Section>
    );
  }

  return (
    <Section
      title={vote.question}
      buttons={
        <Button.Confirm
          icon="times"
          disabled={!can_vote}
          confirmContent="Cancel it?"
          onClick={() => act('cancel_vote')}
        >
          Cancel the vote
        </Button.Confirm>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Closes in">
          {formatSeconds(vote.left)}
        </LabeledList.Item>
        <LabeledList.Item label="People who voted">
          {vote.voters}
        </LabeledList.Item>
        {vote.options.map((option) => (
          <LabeledList.Item key={option.text} label={option.text}>
            {option.votes}
          </LabeledList.Item>
        ))}
      </LabeledList>
    </Section>
  );
};

const ScheduledSection = () => {
  const { act, data } = useBackend<Data>();
  const { scheduled } = data;

  if (!scheduled.length) {
    return null;
  }
  return (
    <Section title="Scheduled votes">
      <Stack vertical>
        {scheduled.map((vote) => (
          <Stack.Item key={vote.ref}>
            <Stack align="center">
              <Stack.Item grow>{vote.question}</Stack.Item>
              <Stack.Item>
                <Box color="label">
                  {vote.starts_in > 0
                    ? `in ${formatSeconds(vote.starts_in)}`
                    : 'after the current vote'}
                </Box>
              </Stack.Item>
              <Stack.Item>
                <Button.Confirm
                  icon="trash"
                  disabled={!data.can_vote}
                  confirmContent="Remove?"
                  onClick={() => act('cancel_scheduled', { ref: vote.ref })}
                />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        ))}
      </Stack>
    </Section>
  );
};
