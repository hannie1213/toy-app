export interface AppTheme {
  readonly id: string;
  readonly name: string;
  readonly dark: boolean;
  readonly bg: string;
  readonly card: string;
  readonly soft: string;
  readonly primary: string;
  readonly onPrimary: string;
  readonly accent: string;
  readonly ok: string;
  readonly danger: string;
  readonly text: string;
  readonly sub: string;
  readonly line: string;
}

// 背景、主色、强调色取自产品原型；文字、卡片和分隔线原型未给出，由这里补充。
export const THEMES: AppTheme[] = [
  {
    id: 'sun', name: '福气暖阳', dark: false, bg: '#FFF3E4', card: '#FFFFFF', soft: '#FDE7D0',
    primary: '#C8322B', onPrimary: '#FFFFFF', accent: '#F1B43C', ok: '#1E6B54', danger: '#C8322B',
    text: '#3A241C', sub: '#80675A', line: '#F2DFCB'
  },
  {
    id: 'mint', name: '清新薄荷', dark: false, bg: '#EAF7F0', card: '#FFFFFF', soft: '#D5EEE1',
    primary: '#1C6B54', onPrimary: '#FFFFFF', accent: '#F1B43C', ok: '#1C6B54', danger: '#C8322B',
    text: '#17352B', sub: '#587469', line: '#D6E9DF'
  },
  {
    id: 'night', name: '星夜童话', dark: true, bg: '#19153B', card: '#272250', soft: '#383167',
    primary: '#FFC94D', onPrimary: '#2A2150', accent: '#FFC94D', ok: '#7FDDB8', danger: '#FF8A80',
    text: '#F7F3FF', sub: '#B9B1DC', line: '#3B346B'
  }
];

export function findTheme(id: string): AppTheme {
  return THEMES.find((t: AppTheme) => t.id === id) ?? THEMES[0];
}
