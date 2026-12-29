import { createFileRoute } from '@tanstack/react-router';
import { Home } from '@/features/home/Home';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/')({
  head: () => ({ meta: [{ title: tx('shell.090') }, { name: 'description', content: tx('shell.091') }, { property: 'og:title', content: tx('shell.090') }, { property: 'og:description', content: tx('shell.092') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }),
  component: Home,
});
