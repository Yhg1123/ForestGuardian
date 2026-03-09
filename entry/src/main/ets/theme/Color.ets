// 全局色板与基础视觉样式（政务应急 + 科技感）

export interface AppColorsType {
  PrimaryBlue: string;
  DeepBlue: string;
  AccentOrange: string;
  SuccessGreen: string;
  WarningOrange: string;
  LightGrayBg: string;
  CardBg: string;
  TextPrimary: string;
  TextSecondary: string;
  TextMuted: string;
  Divider: string;
}

export const AppColors: AppColorsType = {
  PrimaryBlue: '#1E3A8A',
  DeepBlue: '#1E2A78',
  AccentOrange: '#F97316',
  SuccessGreen: '#22C55E',
  WarningOrange: '#F59E0B',
  LightGrayBg: '#F3F4F6',
  CardBg: '#FFFFFF',
  TextPrimary: '#111827',
  TextSecondary: '#4B5563',
  TextMuted: '#6B7280',
  Divider: '#E5E7EB'
};

export interface CardShadowType {
  radius: number;
  color: string;
  offsetX: number;
  offsetY: number;
}

export interface AppThemeType {
  Heading1: number;
  Heading2: number;
  Body: number;
  ButtonRadius: number;
  CardRadius: number;
  CardPadding: number;
  CardShadow: CardShadowType;
}

const cardShadow: CardShadowType = {
  radius: 8,
  color: '#1E2A7833',
  offsetX: 0,
  offsetY: 4
};

export const AppTheme: AppThemeType = {
  Heading1: 22,
  Heading2: 18,
  Body: 15,
  ButtonRadius: 20,
  CardRadius: 16,
  CardPadding: 16,
  CardShadow: cardShadow
};
