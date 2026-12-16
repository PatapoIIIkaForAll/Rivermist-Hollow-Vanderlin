import { Tooltip } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { capitalize } from './names';

type Text = string | null | undefined;

export const useTranslation = () => {
  const { data } = useBackend<{ translate?: BooleanLike }>();
  return (name: Text, translated: Text) =>
    data.translate && translated && translated !== name
      ? capitalize(translated)
      : undefined;
};

export const ItemName = (props: { name: Text; translated: Text }) => {
  const { name, translated } = props;
  const translation = useTranslation()(name, translated);
  const text = capitalize(name || '');
  if (!translation) {
    return <>{text}</>;
  }
  return (
    <Tooltip content={translation}>
      <span className="RmhTavern__translated">{text}</span>
    </Tooltip>
  );
};
