// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Shared types for the SVG icon helper. xd
export type IconName = 'alert' | 'info' | 'mail' | 'id-card' | 'lock' | 'eye' | 'eye-off' | 'warning' | 'check' | 'chevron-down' | 'plus' | 'minus' | 'search' | 'check-circle' | 'clock' | 'ban' | 'file-text' | 'calendar' | 'alarm-clock' | 'map-pin' | 'edit' | 'user' | 'spinner' | 'credit-card' | 'users'
  | 'spec-general-medicine' | 'spec-cardiology' | 'spec-dermatology' | 'spec-gynecology' | 'spec-nephrology' | 'spec-nutrition' | 'spec-ophthalmology' | 'spec-oncology' | 'spec-orthopedics' | 'spec-pediatrics';

export type IconTag = 'circle' | 'path' | 'rect';

export interface IconDef {
  vb: number;
  sw: string;
  join: boolean;
  shapes: [IconTag, Record<string, string>][];
}
