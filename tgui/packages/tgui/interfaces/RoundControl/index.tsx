/**
 * Round Control: the staff window for round end votes, custom votes and the countdown to the end of the round.
 */
import { useState } from 'react';
import { Stack, Tabs } from 'tgui-core/components';

import { Window } from '../../layouts';
import { CustomVotePage, newVote } from './CustomVotePage';
import { SettingsPage } from './SettingsPage';
import { StatusPage } from './StatusPage';

const PAGES = [
  ['status', 'Round', 'hourglass-half'],
  ['vote', 'Custom vote', 'vote-yea'],
  ['settings', 'Settings', 'cog'],
] as const;

export const RoundControl = () => {
  const [page, setPage] = useState<(typeof PAGES)[number][0]>('status');
  // Kept here so that a half-written vote survives a look at another page.
  const [draft, setDraft] = useState(newVote);

  return (
    <Window title="Round Control" width={640} height={600} theme="vanderlin">
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Tabs fluid>
              {PAGES.map(([id, label, icon]) => (
                <Tabs.Tab
                  key={id}
                  icon={icon}
                  selected={page === id}
                  onClick={() => setPage(id)}
                >
                  {label}
                </Tabs.Tab>
              ))}
            </Tabs>
          </Stack.Item>
          <Stack.Item grow overflowY="auto">
            {page === 'status' && <StatusPage />}
            {page === 'vote' && (
              <CustomVotePage draft={draft} setDraft={setDraft} />
            )}
            {page === 'settings' && <SettingsPage />}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
