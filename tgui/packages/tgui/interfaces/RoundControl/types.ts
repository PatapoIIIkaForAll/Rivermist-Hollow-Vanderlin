import type { BooleanLike } from 'tgui-core/react';

export type Settings = {
  auto_vote: BooleanLike;
  first_vote: number;
  vote_interval: number;
  vote_length: number;
  countdown: number;
  max_continues: number;
  map_vote: BooleanLike;
  weighted: BooleanLike;
};

export type NumberSetting = {
  [K in keyof Settings]: Settings[K] extends number ? K : never;
}[keyof Settings];

export type Data = {
  // static
  limits: Record<string, [number, number]>;
  max_minutes: number;
  min_options: number;
  max_options: number;
  max_question_length: number;
  max_option_length: number;
  max_message_length: number;
  maps: string[];
  events: { name: string; type: string }[];
  // dynamic
  can_server: BooleanLike;
  can_vote: BooleanLike;
  in_progress: BooleanLike;
  round_time: number;
  settings: Settings;
  has_saved: BooleanLike;
  is_saved: BooleanLike;
  continues: number;
  next_vote: number | null;
  countdown: { left: number; paused: BooleanLike; reason: string } | null;
  vote: {
    question: string;
    left: number;
    voters: number;
    options: { text: string; votes: number }[];
  } | null;
  scheduled: { ref: string; question: string; starts_in: number }[];
};

export type VoteResult =
  | 'announce'
  | 'end_round'
  | 'continue'
  | 'map'
  | 'event'
  | 'staff';

export type OptionDraft = {
  id: number;
  text: string;
  result: VoteResult;
  minutes: number;
  /** A message, a map name or an event type, depending on the result. */
  value: string;
};

export type VoteDraft = {
  question: string;
  length: number;
  delay: number;
  weighted: boolean;
  living_only: boolean;
  hide_tally: boolean;
  options: OptionDraft[];
};
