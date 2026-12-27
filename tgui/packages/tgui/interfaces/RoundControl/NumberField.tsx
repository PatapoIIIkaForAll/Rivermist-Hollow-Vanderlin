import type { ComponentProps } from 'react';
import { NumberInput } from 'tgui-core/components';

/** A number input that stays readable in this window. */
export const NumberField = (props: ComponentProps<typeof NumberInput>) => (
  <NumberInput className="RoundControl__number" {...props} />
);
