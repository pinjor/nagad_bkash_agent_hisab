import { createFileRoute } from '@tanstack/react-router';
import { Entry } from '@/features/entry/Entry';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/entry')({ head: () => ({ meta: [{ title: tx('shell.087') }, { name: 'description', content: tx('shell.088') }, { property: 'og:title', content: tx('shell.087') }, { property: 'og:description', content: tx('shell.089') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }), component: EntryPage });
function EntryPage() { return <Entry />; }
