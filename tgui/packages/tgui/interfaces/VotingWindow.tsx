/**
 * The voting window every player gets when a vote starts. Also opened with the Vote verb.
 */
import {
  Box,
  Button,
  Icon,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { Countdown } from './RoundControl/time';

type Vote = {
  ref: string;
  question: string;
  initiator: string;
  left: number;
  /** Votes are null while the count is hidden. */
  options: { text: string; about: string | null; votes: number | null }[];
  voters: number;
  /** Number of the chosen option, counted from 1. */
  choice: number | null;
  power: number;
  can_vote: BooleanLike;
};

type Data = {
  vote: Vote | null;
  next_vote: number | null;
  countdown: number | null;
  can_start_map_vote: BooleanLike;
};

export const VotingWindow = () => {
  const { data } = useBackend<Data>();

  return (
    <Window title="Vote" width={420} height={340} theme="vanderlin">
      <Window.Content scrollable>
        {data.vote ? <OpenVote vote={data.vote} /> : <NoVote />}
      </Window.Content>
    </Window>
  );
};

const OpenVote = (props: { vote: Vote }) => {
  const { act } = useBackend<Data>();
  const { vote } = props;

  return (
    <Section title={vote.question} buttons={<Countdown left={vote.left} />}>
      <Box color="label" mb={1}>
        Started by {vote.initiator}. {vote.voters}{' '}
        {vote.voters === 1 ? 'person has' : 'people have'} voted.
        {vote.power > 1 && ` Your vote counts as ${vote.power}.`}
      </Box>
      {!vote.can_vote && (
        <NoticeBox>
          Only living characters can take part in this vote.
        </NoticeBox>
      )}
      <Stack vertical>
        {vote.options.map((option, index) => (
          <Stack.Item key={option.text}>
            <Button
              fluid
              selected={vote.choice === index + 1}
              disabled={!vote.can_vote}
              onClick={() => act('vote', { ref: vote.ref, option: index + 1 })}
            >
              <Stack align="center">
                <Stack.Item>
                  <Icon
                    name={vote.choice === index + 1 ? 'check-circle' : 'circle'}
                  />
                </Stack.Item>
                <Stack.Item grow style={{ whiteSpace: 'normal' }}>
                  {option.text}
                </Stack.Item>
                {option.votes !== null && (
                  <Stack.Item>{option.votes}</Stack.Item>
                )}
              </Stack>
            </Button>
            {!!option.about && (
              <Box color="label" ml={1} mb={1}>
                {option.about}
              </Box>
            )}
          </Stack.Item>
        ))}
      </Stack>
      {!!vote.can_vote && (
        <Box color="label" mt={1}>
          You can change your vote until the time is up.
        </Box>
      )}
    </Section>
  );
};

const NoVote = () => {
  const { act, data } = useBackend<Data>();
  const { next_vote, countdown, can_start_map_vote } = data;

  return (
    <Section title="There is no vote right now">
      {countdown !== null && (
        <Box>
          The round ends in <Countdown left={countdown} />.
        </Box>
      )}
      {next_vote !== null && (
        <Box>
          The next vote on ending the round is in <Countdown left={next_vote} />
          .
        </Box>
      )}
      {!!can_start_map_vote && (
        <Button mt={1} icon="map" onClick={() => act('start_map_vote')}>
          Start a vote on the next map
        </Button>
      )}
    </Section>
  );
};
