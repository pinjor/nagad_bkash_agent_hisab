import { createFileRoute } from '@tanstack/react-router';
import { People as PeoplePage } from '@/features/people/People';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/people')({ head: () => ({ meta: [{ title: tx('shell.095') }, { name: 'description', content: tx('shell.096') }, { property: 'og:title', content: tx('shell.095') }, { property: 'og:description', content: tx('shell.097') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }), component: People });
function People() { return <PeoplePage />; }
