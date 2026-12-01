import { Button, Section } from 'tgui-core/components';

import { useBackend } from '../../../backend';
import { Chronicle } from '../chronicle';
import { Countdown, Empty, Kpi, Meter, Task } from '../parts';
import { getRoomGroups, getTasks, isWaiting, type TaskItem } from '../tasks';
import type { Data, Locale, PageProps } from '../types';
import { GuestRow } from './GuestsPage';

const HALL_ROWS = 6;

type TaskRowProps = {
  locale: Locale;
  task: TaskItem;
  onNavigate: (pageId: string) => void;
};

const TaskRow = (props: TaskRowProps) => {
  const { locale, task, onNavigate } = props;
  const { act } = useBackend<Data>();
  let action;
  if (task.call) {
    action = (
      <Button
        className="RmhTavern__cta"
        icon="bell"
        onClick={() => act('call_guest')}
      >
        {locale.tasks.call}
      </Button>
    );
  } else if (task.room !== undefined) {
    action = (
      <Button
        icon="arrow-right"
        tooltip={locale.tasks.open}
        onClick={() =>
          act('open_room', { room: task.room, page: task.roomPage })
        }
      />
    );
  } else if (task.page) {
    const page = task.page;
    action = (
      <Button
        icon="arrow-right"
        tooltip={locale.tasks.open}
        onClick={() => onNavigate(page)}
      />
    );
  }
  const detail =
    task.left !== undefined && task.left !== null ? (
      <>
        {task.detail ? `${task.detail} · ` : ''}
        <Countdown left={task.left} format={locale.formatLeft} />
      </>
    ) : (
      task.detail
    );
  return (
    <Task
      tone={task.tone}
      icon={task.icon}
      title={task.title}
      detail={detail}
      action={action}
    />
  );
};

export const OverviewPage = (props: PageProps) => {
  const { locale, onNavigate } = props;
  const { data } = useBackend<Data>();
  const tasks = getTasks(locale, data);
  const present = data.guests?.present || [];
  const waiting = present.filter(isWaiting).length;
  const damaged = getRoomGroups(locale, data).filter(
    (group) => group.damaged,
  ).length;
  const prestige = data.prestige;

  return (
    <div className="RmhTavern__stack">
      <div className="RmhTavern__kpis">
        <Kpi
          icon="coins"
          label={locale.kpi.book}
          value={data.book_balance}
          sub={locale.formatToday(data.earned_today)}
          tone="gold"
        />
        <Kpi
          icon="users"
          label={locale.kpi.guests}
          value={present.length}
          sub={locale.formatWaiting(waiting)}
          tone={waiting ? 'warn' : undefined}
        />
        <Kpi
          icon={damaged ? 'house-crack' : 'house'}
          label={locale.kpi.premises}
          value={damaged ? damaged : locale.kpi.intact}
          sub={damaged ? locale.kpi.damaged : undefined}
          tone={damaged ? 'bad' : 'good'}
        />
        {!!prestige && (
          <Kpi
            icon="crown"
            label={locale.kpi.owner}
            value={locale.roman[prestige.level] || prestige.level}
            sub={
              prestige.next
                ? locale.formatToNext(
                    Math.max(prestige.next - prestige.earned, 0),
                  )
                : locale.kpi.maxed
            }
          >
            {!!prestige.next && (
              <Meter value={prestige.earned} max={prestige.next} tone="gold" />
            )}
          </Kpi>
        )}
      </div>
      <div className="RmhTavern__cols">
        <Section title={locale.tasks.title}>
          {tasks.length ? (
            tasks.map((task) => (
              <TaskRow
                key={task.id}
                locale={locale}
                task={task}
                onNavigate={onNavigate}
              />
            ))
          ) : (
            <Empty icon="mug-hot">{locale.tasks.quiet}</Empty>
          )}
        </Section>
        <Section title={locale.chronicle.title}>
          <Chronicle
            locale={locale}
            enterprise={data.name}
            entries={data.chronicle || []}
            rooms={data.rooms || []}
          />
        </Section>
      </div>
      <Section
        title={locale.hall.title}
        buttons={
          <Button
            color="transparent"
            icon="arrow-right"
            onClick={() => onNavigate('guests')}
          >
            {locale.hall.all}
          </Button>
        }
      >
        {present.length ? (
          present
            .slice(0, HALL_ROWS)
            .map((guest) => (
              <GuestRow key={guest.id} locale={locale} guest={guest} />
            ))
        ) : (
          <Empty icon="chair">{locale.hall.none}</Empty>
        )}
      </Section>
    </div>
  );
};
