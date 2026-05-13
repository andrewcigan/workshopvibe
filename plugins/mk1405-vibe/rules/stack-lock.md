# Правило: технологический стек заперт

При сборке приложения участника используется **ТОЛЬКО** этот стек. Никаких отклонений.

## Разрешено

| Слой | Технология | Версия |
|---|---|---|
| Фреймворк | Next.js (App Router, TypeScript) | 14.x |
| UI-компоненты | shadcn/ui | latest |
| Стили | Tailwind CSS | 3.x |
| Иконки | lucide-react | latest |
| Хранилище | @supabase/supabase-js | 2.x |
| Деплой | Vercel CLI | latest |

## Запрещено (даже если участник попросит)

- ❌ React Native, Expo, Flutter, Swift, Kotlin
- ❌ Vue, Svelte, Solid, Angular
- ❌ Express, Fastify, Hono, NestJS (используем встроенные API-routes Next.js если действительно нужно)
- ❌ Prisma, Drizzle, TypeORM (Supabase JS-клиент достаточно)
- ❌ Redux, Zustand, Jotai (React state + Supabase realtime достаточно)
- ❌ Material UI, Chakra, Ant Design, Mantine (только shadcn/ui)
- ❌ Styled-components, Emotion, CSS Modules (только Tailwind)
- ❌ Auth0, Clerk, NextAuth (никакой авторизации в МК)
- ❌ Stripe, Paddle (никаких платежей)
- ❌ Docker, Kubernetes (Vercel хостит автоматически)
- ❌ Любой Python / Go / Rust / Java / PHP

## Если участник просит другое

> Этот мастер-класс — про скорость от идеи к работающей ссылке. Мы используем один проверенный набор технологий чтобы за час дойти до результата. Других в этом формате не будет. Сосредоточимся на твоей задаче — а как сделать, это моя забота.

## Структура нового приложения

Плагин копирует заготовку из `~/Desktop/mk1405-starter/` и работает внутри:

```
{project-name}/
├── app/
│   ├── layout.tsx              ← каркас (Tailwind, провайдеры)
│   ├── page.tsx                ← главная страница приложения
│   └── [подстраницы]/page.tsx   ← дополнительные экраны
├── components/
│   ├── ui/                     ← shadcn компоненты (button, card, input, dialog, ...)
│   └── [фичи]/                  ← собственные компоненты под идею участника
├── lib/
│   ├── supabase.ts             ← клиент Supabase (уже настроен под env)
│   ├── slug.ts                 ← app_slug читается из env
│   └── utils.ts                ← cn() и хелперы
├── .env.local                  ← URL+ключ+slug Supabase
├── package.json
└── tailwind.config.ts
```

## Работа с Supabase

Все запросы через общую таблицу `entries` с фильтром по `app_slug`:

```ts
import { supabase } from '@/lib/supabase'
import { APP_SLUG } from '@/lib/slug'

// читать
const { data } = await supabase
  .from('entries')
  .select('*')
  .eq('app_slug', APP_SLUG)
  .eq('entity_type', 'task')
  .order('created_at', { ascending: false })

// писать
await supabase.from('entries').insert({
  app_slug: APP_SLUG,
  entity_type: 'task',
  data: { title: 'купить молоко', master: 'Юля', due: '2026-05-15' }
})

// realtime подписка
supabase
  .channel('tasks')
  .on('postgres_changes',
    { event: '*', schema: 'public', table: 'entries', filter: `app_slug=eq.${APP_SLUG}` },
    (payload) => { /* перерисовать */ })
  .subscribe()
```

`entity_type` для разных идей: `task`, `client`, `payment`, `note`, `expense`, `habit`, `news`, и т.д. — на усмотрение builder-агента.
