import { createFileRoute } from '@tanstack/react-router';
import { ReportTabs as ReportsPage } from '@/features/reports/ReportTabs';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/reports')({
  validateSearch: (search: Record<string, unknown>) => ({
    pocket: typeof search.pocket === 'string' ? search.pocket : '',
    kind: typeof search.kind === 'string' ? search.kind : '',
    range: search.range === 'today' || search.range === '7' || search.range === '30' || search.range === 'all' ? search.range : '',
  }),
  head: () => ({ meta: [{ title: tx('shell.098') }, { name: 'description', content: tx('shell.099') }, { property: 'og:title', content: tx('shell.098') }, { property: 'og:description', content: tx('shell.100') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }),
  component: Reports,
});
function Reports() {
  const search = Route.useSearch();
  return <ReportsPage initial={search} />;
}
