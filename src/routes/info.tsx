import { createFileRoute } from '@tanstack/react-router';
import { Entry } from '@/features/entry/Entry';
import { tx } from '@/i18n/current';
// তথ্য + (ADR-0013): the নতুন হিসাব form with the তথ্য section already open.
export const Route = createFileRoute('/info')({ head: () => ({ meta: [{ title: tx('shell.093') }, { name: 'description', content: tx('shell.094') }] }), component: InfoPage });
function InfoPage() { return <Entry infoOpen />; }
