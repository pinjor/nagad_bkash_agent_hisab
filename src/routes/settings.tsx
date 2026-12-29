import { createFileRoute } from '@tanstack/react-router';
import { SettingsPage } from '@/features/settings/Settings';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/settings')({ head: () => ({ meta: [{ title: tx('shell.101') }, { name: 'description', content: tx('shell.102') }, { property: 'og:title', content: tx('shell.101') }, { property: 'og:description', content: tx('shell.103') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }), component: SettingsPage });
