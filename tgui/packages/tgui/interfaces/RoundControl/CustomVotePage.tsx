import {
  Button,
  Dropdown,
  Input,
  LabeledList,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { NumberField } from './NumberField';
import { formatMinutes } from './time';
import type { Data, OptionDraft, VoteDraft, VoteResult } from './types';

const RESULTS: { value: VoteResult; displayText: string }[] = [
  { value: 'announce', displayText: 'Announce it' },
  { value: 'end_round', displayText: 'End the round' },
  { value: 'continue', displayText: 'Continue the round' },
  { value: 'map', displayText: 'Set the next map' },
  { value: 'event', displayText: 'Run an event' },
  { value: 'staff', displayText: 'Ask staff to do it' },
];

const hasMinutes = (result: VoteResult) =>
  result === 'end_round' || result === 'continue';

const newOption = (id: number): OptionDraft => ({
  id,
  text: '',
  result: 'announce',
  minutes: 10,
  value: '',
});

export const newVote = (): VoteDraft => ({
  question: '',
  length: 2,
  delay: 0,
  weighted: false,
  living_only: false,
  hide_tally: false,
  options: [newOption(1), newOption(2)],
});

/** What still has to be filled in before the vote can start, or null. */
const findProblem = (draft: VoteDraft) => {
  if (!draft.question.trim()) {
    return 'Write a question first.';
  }
  const texts = draft.options.map((option) => option.text.trim().toLowerCase());
  if (texts.some((text) => !text)) {
    return 'Every option needs a text.';
  }
  if (new Set(texts).size !== texts.length) {
    return 'Two options have the same text.';
  }
  if (
    draft.options.some(
      (option) =>
        (option.result === 'map' || option.result === 'event') && !option.value,
    )
  ) {
    return 'Pick the map or the event for every option that needs one.';
  }
  return null;
};

type PageProps = {
  draft: VoteDraft;
  setDraft: (draft: VoteDraft) => void;
};

export const CustomVotePage = (props: PageProps) => {
  const { act, data } = useBackend<Data>();
  const { draft, setDraft } = props;
  const { options } = draft;
  const change = (changes: Partial<VoteDraft>) =>
    setDraft({ ...draft, ...changes });
  const blocked = !draft.delay && data.vote ? 'Another vote is running.' : null;
  const problem = findProblem(draft) || blocked;

  return (
    <>
      <Section title="The vote">
        <LabeledList>
          <LabeledList.Item label="Question">
            <Input
              fluid
              maxLength={data.max_question_length}
              value={draft.question}
              onChange={(question) => change({ question })}
            />
          </LabeledList.Item>
          <LabeledList.Item label="Stays open for">
            <NumberField
              width="6rem"
              value={draft.length}
              minValue={1}
              maxValue={60}
              step={1}
              unit="min"
              onChange={(length) => change({ length })}
            />
          </LabeledList.Item>
          <LabeledList.Item label="Starts in">
            <NumberField
              width="6rem"
              value={draft.delay}
              minValue={0}
              maxValue={data.max_minutes}
              step={1}
              unit="min"
              onChange={(delay) => change({ delay })}
            />{' '}
            {draft.delay ? formatMinutes(draft.delay) : 'at once'}
          </LabeledList.Item>
          <LabeledList.Item label="Rules">
            <Button.Checkbox
              checked={draft.living_only}
              onClick={() => change({ living_only: !draft.living_only })}
            >
              Living characters only
            </Button.Checkbox>
            <Button.Checkbox
              checked={draft.hide_tally}
              tooltip="Players see the votes for each option only after the vote."
              onClick={() => change({ hide_tally: !draft.hide_tally })}
            >
              Hide the count
            </Button.Checkbox>
            <Button.Checkbox
              checked={draft.weighted}
              tooltip="Living characters, town hall roles, antagonists and staff get more than one vote."
              onClick={() => change({ weighted: !draft.weighted })}
            >
              Some votes count for more
            </Button.Checkbox>
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section
        title="Options"
        buttons={
          <Button
            icon="plus"
            disabled={options.length >= data.max_options}
            onClick={() =>
              change({
                options: [
                  ...options,
                  newOption(Math.max(...options.map(({ id }) => id)) + 1),
                ],
              })
            }
          >
            Add
          </Button>
        }
      >
        <Stack vertical>
          {options.map((option) => (
            <Stack.Item key={option.id}>
              <OptionRow
                option={option}
                onChange={(changes) =>
                  change({
                    options: options.map((other) =>
                      other.id === option.id ? { ...other, ...changes } : other,
                    ),
                  })
                }
                onRemove={
                  options.length > data.min_options
                    ? () =>
                        change({
                          options: options.filter(({ id }) => id !== option.id),
                        })
                    : undefined
                }
              />
            </Stack.Item>
          ))}
        </Stack>
      </Section>
      <Section>
        <Stack align="center">
          <Stack.Item>
            <Button.Confirm
              icon="vote-yea"
              color="good"
              disabled={!data.can_vote || !!problem}
              confirmContent="Are you sure?"
              onClick={() =>
                act('start_custom_vote', {
                  ...draft,
                  options: options.map((option) => ({
                    text: option.text,
                    result: option.result,
                    value: hasMinutes(option.result)
                      ? option.minutes
                      : option.value,
                  })),
                })
              }
            >
              {draft.delay ? 'Schedule the vote' : 'Start the vote'}
            </Button.Confirm>
          </Stack.Item>
          <Stack.Item grow color="label">
            {problem || 'If the vote is tied or nobody votes, nothing happens.'}
          </Stack.Item>
          <Stack.Item>
            <Button.Confirm
              icon="trash"
              confirmContent="Clear it?"
              onClick={() => setDraft(newVote())}
            >
              Clear
            </Button.Confirm>
          </Stack.Item>
        </Stack>
      </Section>
    </>
  );
};

type OptionRowProps = {
  option: OptionDraft;
  onChange: (changes: Partial<OptionDraft>) => void;
  onRemove?: () => void;
};

const OptionRow = (props: OptionRowProps) => {
  const { data } = useBackend<Data>();
  const { option, onChange, onRemove } = props;

  return (
    <Stack align="center">
      <Stack.Item grow basis={0}>
        <Input
          fluid
          placeholder="Text of the option"
          maxLength={data.max_option_length}
          value={option.text}
          onChange={(text) => onChange({ text })}
        />
      </Stack.Item>
      <Stack.Item width="13rem">
        <Dropdown
          fluid
          options={RESULTS}
          selected={option.result}
          displayText={
            RESULTS.find(({ value }) => value === option.result)?.displayText
          }
          onSelected={(result) => onChange({ result, value: '' })}
        />
      </Stack.Item>
      <Stack.Item grow basis={0}>
        <OptionValue option={option} onChange={onChange} />
      </Stack.Item>
      <Stack.Item>
        <Button icon="trash" disabled={!onRemove} onClick={onRemove} />
      </Stack.Item>
    </Stack>
  );
};

const OptionValue = (props: Omit<OptionRowProps, 'onRemove'>) => {
  const { data } = useBackend<Data>();
  const { option, onChange } = props;

  if (hasMinutes(option.result)) {
    return (
      <>
        <NumberField
          width="6rem"
          value={option.minutes}
          minValue={1}
          maxValue={data.max_minutes}
          step={1}
          unit="min"
          onChange={(minutes) => onChange({ minutes })}
        />{' '}
        {option.result === 'end_round' ? 'after the vote' : 'without a vote'}
      </>
    );
  }
  if (option.result === 'map') {
    return (
      <Dropdown
        fluid
        placeholder="Pick a map"
        options={data.maps}
        selected={option.value || null}
        onSelected={(value) => onChange({ value })}
      />
    );
  }
  if (option.result === 'event') {
    return (
      <Dropdown
        fluid
        placeholder="Pick an event"
        options={data.events.map(({ name, type }) => ({
          displayText: name,
          value: type,
        }))}
        selected={option.value || null}
        displayText={
          data.events.find(({ type }) => type === option.value)?.name
        }
        onSelected={(value) => onChange({ value })}
      />
    );
  }
  return (
    <Input
      fluid
      placeholder={
        option.result === 'staff'
          ? 'Note for staff (optional)'
          : 'Message to everyone (optional)'
      }
      maxLength={data.max_message_length}
      value={option.value}
      onChange={(value) => onChange({ value })}
    />
  );
};
