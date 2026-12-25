import { createFileRoute } from '@tanstack/react-router';
import { Entry } from '@/features/entry/Entry';
// তথ্য + (ADR-0013): the নতুন হিসাব form with the তথ্য section already open.
export const Route = createFileRoute('/info')({ head: () => ({ meta: [{ title: 'তথ্য + — আমার হিসাব' }, { name: 'description', content: 'গ্রাহকের নাম, ঠিকানা ও ছবিসহ নতুন হিসাব।' }] }), component: InfoPage });
function InfoPage() { return <Entry infoOpen />; }
