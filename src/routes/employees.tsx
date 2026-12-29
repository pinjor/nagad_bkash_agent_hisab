import { createFileRoute } from '@tanstack/react-router';
import { EmployeesPage } from '@/features/employees/Employees';
import { tx } from '@/i18n/current';
export const Route = createFileRoute('/employees')({ head: () => ({ meta: [{ title: tx('shell.084') }, { name: 'description', content: tx('shell.085') }, { property: 'og:title', content: tx('shell.084') }, { property: 'og:description', content: tx('shell.086') }, { property: 'og:type', content: 'website' }, { name: 'twitter:card', content: 'summary_large_image' }] }), component: EmployeesPage });
