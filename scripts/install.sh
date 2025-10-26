#!/usr/bin/env bash
set -euo pipefail

########################################
# 0. Подготовка окружения
########################################
if [[ ! -t 0 || ! -t 1 ]]; then
  echo "❌ Этот скрипт нужно запускать из интерактивного терминала (TTY)" >&2
  exit 1
fi

unset CI
export FORCE_COLOR=1
exec </dev/tty

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

########################################
# 1. Создание Expo-приложения
########################################
echo -e "${BLUE}=== Шаг 1. Создаём Expo-приложение ===${NC}"
echo "Запускается create-expo-app. Выбери blank TypeScript template"
echo

npx create-expo-app@latest --template tabs || {
  echo -e "${RED}Ошибка при создании приложения${NC}" >&2
  exit 1
}

echo
read -rp "Введи имя созданной папки проекта (например, social-app): " APP_DIR

if [[ ! -d "$APP_DIR" ]]; then
  echo -e "${RED}Папка '$APP_DIR' не найдена${NC}" >&2
  exit 1
fi

cd "$APP_DIR"
echo -e "${GREEN}✓ Перешли в папку проекта${NC}"

########################################
# 1.5 Настройка npm для peer dependencies
########################################
echo
echo -e "${BLUE}=== Настраиваем npm для совместимости ===${NC}"

# Для решения проблем с peer dependencies используем legacy-peer-deps
npm config set legacy-peer-deps true

########################################
# 2. Установка основных зависимостей
########################################
echo
echo -e "${BLUE}=== Шаг 2. Установка основных зависимостей ===${NC}"

# Базовые пакеты Expo
echo -e "${YELLOW}Устанавливаем базовые пакеты Expo...${NC}"
npx expo install \
  expo-router \
  expo-constants \
  expo-linking \
  expo-status-bar \
  expo-splash-screen \
  expo-web-browser \
  expo-secure-store \
  expo-localization \
  expo-font \
  expo-updates \
  expo-auth-session \
  expo-av \
  expo-image \
  expo-linear-gradient \
  expo-notifications \
  @expo/vector-icons

# React Navigation и связанные
echo -e "${YELLOW}Устанавливаем React Navigation...${NC}"
npx expo install \
  @react-navigation/native \
  react-native-screens \
  react-native-safe-area-context \
  react-native-gesture-handler \
  react-native-reanimated

# NativeWind (Tailwind для RN)
echo -e "${YELLOW}Устанавливаем NativeWind и совместимый Tailwind...${NC}"

# Устанавливаем NativeWind и позволяем npm разрешить зависимости
npm install --legacy-peer-deps nativewind

# Проверяем, установился ли Tailwind автоматически
if ! npm list tailwindcss --depth=0 &>/dev/null; then
  # Если нет, устанавливаем версию <4.0.0
  echo "Доустанавливаем Tailwind v3 (совместимый с NativeWind)..."
  npm install --legacy-peer-deps "tailwindcss@3"
fi

# Проверяем установленные версии
echo -e "${GREEN}Установлены:${NC}"
npm list nativewind tailwindcss --depth=0 2>/dev/null | grep -E "nativewind|tailwindcss"

# State management и data fetching
echo -e "${YELLOW}Устанавливаем Zustand и React Query...${NC}"
npm install --legacy-peer-deps \
  zustand \
  @tanstack/react-query \
  @tanstack/query-async-storage-persister

# AsyncStorage устанавливаем через expo для правильной версии
npx expo install @react-native-async-storage/async-storage

# UI библиотеки
echo -e "${YELLOW}Устанавливаем UI библиотеки...${NC}"
npx expo install \
  @shopify/flash-list \
  @shopify/react-native-skia

npm install --legacy-peer-deps \
  moti \
  react-native-worklets

# Авторизация
echo -e "${YELLOW}Устанавливаем Clerk...${NC}"
npm install --legacy-peer-deps @clerk/clerk-expo

# Локализация
echo -e "${YELLOW}Устанавливаем i18next...${NC}"
npm install --legacy-peer-deps \
  i18next \
  react-i18next

# Утилиты
echo -e "${YELLOW}Устанавливаем утилиты...${NC}"
npm install --legacy-peer-deps zod

# Sentry
echo -e "${YELLOW}Устанавливаем Sentry...${NC}"
npx expo install @sentry/react-native

# Dev зависимости
echo -e "${YELLOW}Устанавливаем dev-зависимости...${NC}"
npm install -D \
  @types/react \
  typescript \
  patch-package \
  react-test-renderer

########################################
# 3. Настройка Sentry
########################################
echo
echo -e "${BLUE}=== Шаг 3. Настройка Sentry ===${NC}"
echo "Запускается мастер Sentry. Выбери React Native/Expo"
echo

npx @sentry/wizard@latest -i expo || {
  echo -e "${YELLOW}⚠ Sentry wizard пропущен${NC}"
}

########################################
# 4. Настройка EAS
########################################
echo
echo -e "${BLUE}=== Шаг 4. Настройка EAS ===${NC}"
echo "Запускается EAS CLI для конфигурации сборок"
echo

npx eas-cli@latest build:configure || {
  echo -e "${YELLOW}⚠ EAS configure пропущен${NC}"
}

########################################
# 5. Создание конфигов
########################################
echo
echo -e "${BLUE}=== Шаг 5. Создание конфигурационных файлов ===${NC}"

# tailwind.config.js
cat > tailwind.config.js << 'EOF'
/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./app/**/*.{js,jsx,ts,tsx}",
    "./components/**/*.{js,jsx,ts,tsx}"
  ],
  presets: [require("nativewind/preset")],
  theme: {
    extend: {
      colors: {
        bg: { 
          top: "#EEFDF6", 
          mid: "#EAF3FF", 
          bottom: "#FFEAF5" 
        },
        surface: { 
          DEFAULT: "#FFFFFF", 
          mut: "#FAFBFF" 
        },
        border: "#E6EEF6",
        fg: { 
          primary: "#0F172A", 
          secondary: "#475569", 
          tertiary: "#64748B" 
        },
        brand: { 
          blue: "#0A84FF", 
          purple: "#8B5CF6", 
          mint: "#34D399", 
          lime: "#A3E635", 
          pink: "#F472B6" 
        },
      },
    },
  },
  plugins: [],
};
EOF

# global.css
cat > global.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;
EOF

# nativewind-env.d.ts
cat > nativewind-env.d.ts << 'EOF'
/// <reference types="nativewind/types" />
EOF

# metro.config.js  
cat > metro.config.js << 'EOF'
const { withNativeWind } = require("nativewind/metro");
const { getSentryExpoConfig } = require("@sentry/react-native/metro");

const sentryConfig = getSentryExpoConfig(__dirname, {
  isCSSEnabled: true,
});

module.exports = withNativeWind(sentryConfig, {
  input: "./global.css",
  inlineRem: false,
});
EOF

# babel.config.js
cat > babel.config.js << 'EOF'
module.exports = function (api) {
  api.cache(true);
  return {
    presets: [
      ["babel-preset-expo", { jsxImportSource: "nativewind" }],
      "nativewind/babel",
    ],
    plugins: [
      "react-native-reanimated/plugin",
    ],
  };
};
EOF

# Обновляем tsconfig.json
cat > tsconfig.json << 'EOF'
{
  "extends": "expo/tsconfig.base",
  "compilerOptions": {
    "strict": true,
    "paths": {
      "@/*": ["./*"]
    }
  },
  "include": [
    "**/*.ts",
    "**/*.tsx",
    ".expo/types/**/*.ts",
    "expo-env.d.ts",
    "nativewind-env.d.ts"
  ]
}
EOF

# Обновляем .gitignore
cat >> .gitignore << 'EOF'

# Custom
.env.local
/ios
/android
.kotlin/
EOF

# VS Code настройки
mkdir -p .vscode
cat > .vscode/settings.json << 'EOF'
{
  "editor.codeActionsOnSave": {
    "source.fixAll": "explicit",
    "source.organizeImports": "explicit",
    "source.sortMembers": "explicit"
  }
}
EOF

cat > .vscode/extensions.json << 'EOF'
{ "recommendations": ["expo.vscode-expo-tools"] }
EOF

########################################
# 6. Создание структуры папок
########################################
echo
echo -e "${BLUE}=== Шаг 6. Создание структуры проекта ===${NC}"

# Создаём папки
mkdir -p app
mkdir -p "app/(tabs)"
mkdir -p components
mkdir -p components/ui
mkdir -p components/__tests__
mkdir -p assets/fonts
mkdir -p assets/images

# app/_layout.tsx
cat > app/_layout.tsx << 'EOF'
import FontAwesome from '@expo/vector-icons/FontAwesome';
import { DarkTheme, ThemeProvider } from '@react-navigation/native';
import * as Sentry from '@sentry/react-native';
import { useFonts } from 'expo-font';
import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { useEffect } from 'react';
import 'react-native-reanimated';
import '../global.css';

Sentry.init({
  dsn: process.env.EXPO_PUBLIC_SENTRY_DSN,
  sendDefaultPii: true,
  enableLogs: __DEV__,
});

export { ErrorBoundary } from 'expo-router';

export const unstable_settings = {
  initialRouteName: '(tabs)',
};

SplashScreen.preventAutoHideAsync();

export default Sentry.wrap(function RootLayout() {
  const [loaded, error] = useFonts({
    ...FontAwesome.font,
  });

  useEffect(() => {
    if (error) throw error;
  }, [error]);

  useEffect(() => {
    if (loaded) {
      SplashScreen.hideAsync();
    }
  }, [loaded]);

  if (!loaded) {
    return null;
  }

  return <RootLayoutNav />;
});

function RootLayoutNav() {
  return (
    <ThemeProvider value={DarkTheme}>
      <Stack>
        <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
        <Stack.Screen name="modal" options={{ presentation: 'modal' }} />
      </Stack>
    </ThemeProvider>
  );
}
EOF

# app/(tabs)/_layout.tsx
cat > "app/(tabs)/_layout.tsx" << 'EOF'
import FontAwesome from '@expo/vector-icons/FontAwesome';
import { Tabs } from 'expo-router';
import React from 'react';

function TabBarIcon(props: {
  name: React.ComponentProps<typeof FontAwesome>['name'];
  color: string;
}) {
  return <FontAwesome size={28} style={{ marginBottom: -3 }} {...props} />;
}

export default function TabLayout() {
  return (
    <Tabs
      screenOptions={{
        tabBarActiveTintColor: '#0A84FF',
        tabBarInactiveTintColor: '#64748B',
        tabBarStyle: {
          backgroundColor: '#FFFFFF',
          borderTopColor: '#E6EEF6',
          borderTopWidth: 1,
        },
        headerStyle: {
          backgroundColor: '#FFFFFF',
        },
        headerTintColor: '#0F172A',
      }}>
      <Tabs.Screen
        name="index"
        options={{
          title: 'Feed',
          tabBarIcon: ({ color }) => <TabBarIcon name="home" color={color} />,
        }}
      />
      <Tabs.Screen
        name="profile"
        options={{
          title: 'Profile',
          tabBarIcon: ({ color }) => <TabBarIcon name="user" color={color} />,
        }}
      />
    </Tabs>
  );
}
EOF

# app/(tabs)/index.tsx
cat > "app/(tabs)/index.tsx" << 'EOF'
import { LinearGradient } from 'expo-linear-gradient';
import { ScrollView, Text, View } from 'react-native';

export default function FeedScreen() {
  return (
    <LinearGradient
      colors={['#EEFDF6', '#EAF3FF', '#FFEAF5']}
      locations={[0, 0.5, 1]}
      style={{ flex: 1 }}
    >
      <ScrollView className="flex-1">
        <View className="p-4">
          <Text className="text-4xl font-bold text-green-500 text-center">
            Your Feed
          </Text>
          
          <View className="mt-4 rounded-2xl bg-white p-4 shadow-card">
            <Text className="text-base text-fg-secondary">
              Контент карточки
            </Text>
          </View>
        </View>
      </ScrollView>
    </LinearGradient>
  );
}
EOF

# app/(tabs)/profile.tsx
cat > "app/(tabs)/profile.tsx" << 'EOF'
import { LinearGradient } from 'expo-linear-gradient';
import { Text, View } from 'react-native';

export default function ProfileScreen() {
  return (
    <LinearGradient
      colors={['#EEFDF6', '#EAF3FF', '#FFEAF5']}
      locations={[0, 0.5, 1]}
      style={{ flex: 1 }}
    >
      <View className="flex-1 items-center justify-center p-4">
        <View className="h-24 w-24 rounded-full bg-brand-purple" />
        <Text className="mt-4 text-2xl font-bold text-fg-primary">
          Profile
        </Text>
        <Text className="mt-2 text-fg-secondary">
          @username
        </Text>
      </View>
    </LinearGradient>
  );
}
EOF

# app/+not-found.tsx
cat > "app/+not-found.tsx" << 'EOF'
import { Link, Stack } from 'expo-router';
import { Text, View } from 'react-native';

export default function NotFoundScreen() {
  return (
    <>
      <Stack.Screen options={{ title: 'Oops!' }} />
      <View className="flex-1 items-center justify-center p-5">
        <Text className="text-xl font-bold text-fg-primary">
          This screen doesn't exist.
        </Text>
        <Link href="/" asChild>
          <Text className="mt-4 text-base text-brand-blue">
            Go to home screen!
          </Text>
        </Link>
      </View>
    </>
  );
}
EOF

# app/modal.tsx
cat > "app/modal.tsx" << 'EOF'
import { StatusBar } from 'expo-status-bar';
import { Platform, Text, View } from 'react-native';

export default function ModalScreen() {
  return (
    <View className="flex-1 items-center justify-center bg-white">
      <Text className="text-xl font-bold text-fg-primary">Modal</Text>
      <View className="my-8 h-px w-4/5 bg-border" />
      <Text className="text-fg-secondary">
        This is a modal screen
      </Text>
      <StatusBar style={Platform.OS === 'ios' ? 'light' : 'auto'} />
    </View>
  );
}
EOF

########################################
# 7. Обновление package.json scripts
########################################
echo
echo -e "${BLUE}=== Шаг 7. Обновление package.json скриптов ===${NC}"

# Используем node для обновления package.json
node << 'EOF'
const fs = require('fs');
const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));

pkg.scripts = {
  "start": "expo start --dev-client",
  "ios": "expo run:ios",
  "android": "expo run:android",
  "web": "expo start --web",
  "prebuild": "expo prebuild",
  "build:ios": "eas build -p ios --profile production",
  "build:android": "eas build -p android --profile production",
  "submit:ios": "eas submit -p ios --latest",
  "submit:android": "eas submit -p android --latest",
  "update:staging": "eas update --branch staging --message \"OTA update\"",
  "update:prod": "eas update --branch production --message \"OTA update\"",
  "typecheck": "tsc --noEmit",
  "lint": "eslint . --ext .ts,.tsx",
  "reset": "expo start -c",
  "postinstall": "patch-package"
};

fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2));
EOF

########################################
# 8. Создание .env.local
########################################
echo
echo -e "${BLUE}=== Шаг 8. Создание .env.local ===${NC}"

cat > .env.local << 'EOF'
# Clerk
EXPO_PUBLIC_CLERK_PUBLISHABLE_KEY=your_clerk_key_here

# Sentry DSN
EXPO_PUBLIC_SENTRY_DSN=your_sentry_dsn_here
EOF

echo -e "${YELLOW}⚠ Не забудь добавить свои ключи в .env.local${NC}"

########################################
# 9. Первый запуск prebuild
########################################
echo
echo -e "${BLUE}=== Шаг 9. Генерация нативных папок ===${NC}"
read -p "Хочешь сгенерировать нативные папки (ios/android) сейчас? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
  npx expo prebuild --clean || {
    echo -e "${YELLOW}⚠ Prebuild пропущен${NC}"
  }
fi

########################################
# Финал
########################################
echo
echo -e "${GREEN}✅ Установка завершена!${NC}"
echo
echo -e "Проект создан в: ${BLUE}$APP_DIR${NC}"
echo
echo -e "${YELLOW}Что дальше:${NC}"
echo "1. Добавь свои ключи в .env.local"
echo "2. Если нужен dev-client: npm run ios/android"
echo "3. Для разработки: npm start"
echo
echo -e "${YELLOW}Полезные команды:${NC}"
echo "• npm start - запуск Metro для dev-client"
echo "• npm run ios/android - сборка и установка dev-client"
echo "• npm run build:ios/android - облачная сборка через EAS"
echo "• npm run typecheck - проверка типов"
echo "• npm run reset - очистка кэша Metro"